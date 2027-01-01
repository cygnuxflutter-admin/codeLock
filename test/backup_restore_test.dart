import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/backup/backup_lock.dart';
import 'package:code_lock/app/data/services/backup/backup_zip.dart';
import 'package:code_lock/app/data/services/backup/extract_zip.dart';
import 'package:code_lock/app/data/services/backup/restore_check.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/data/services/backup/backup_test_service.dart';
import 'package:code_lock/app/data/services/security/vault_key_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Runs the key move, a backup and a restore on a real SQLite database.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final phoneA = Uint8List.fromList(List.filled(32, 7));
  final phoneB = Uint8List.fromList(List.filled(32, 8));
  late Directory folder;

  File file(String name) => File('${folder.path}/$name');

  setUp(() async {
    folder = await Directory.systemTemp.createTemp('vault');
    await Directory('${folder.path}/app_data').create();
    await Directory('${folder.path}/cache').create();
    await File('assets/Pocket.sqlite').copy(file('app_data/Pocket.sqlite').path);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => call.method == 'getTemporaryDirectory'
          ? '${folder.path}/cache'
          : folder.path,
    );
  });

  tearDown(() async {
    await DataBaseHelper().close();
    EncryptionHelper.useVaultKey(null);
    await folder.delete(recursive: true);
  });

  Future<Database> vault() => DataBaseHelper().dataBase;

  Future<void> add(Database database, String id, String secret) async {
    await database.insert(Tables.titles, {
      'CAT_ID': 'c',
      'TITLE_ID': id,
      'TITLE_NAME': 'Record $id',
      'OPENED_COUNT': '0',
    });
    await database.insert(Tables.descriptions, {
      'CAT_ID': 'c',
      'SUB_ID': 's',
      'SUB_NAME': 'Password',
      'SUB_FIELD_TYPE': '2',
      'TITLE_ID': id,
      'TITLE_NAME': 'Record $id',
      'VALUE_ID': 'v$id',
      'VALUE': EncryptionHelper.encryptText(secret),
    });
  }

  Future<Map<String, String?>> secrets(Database database) async => {
        for (final row in await database.query(Tables.descriptions))
          row['TITLE_ID'].toString():
              EncryptionHelper.decryptText(row['VALUE'].toString()),
      };

  Future<void> useWal(Database database) async {
    final mode = await database.rawQuery('PRAGMA journal_mode = WAL');
    expect(mode.first.values.first, 'wal');
    await database.rawQuery('PRAGMA wal_autocheckpoint = 0');
  }

  test('moves old values to the phone key', () async {
    final database = await vault();
    await add(database, '1', 'Old ₹ value');
    EncryptionHelper.useVaultKey(phoneA);
    await VaultKeyService.upgradeVault(database);
    final stored = await database.query(Tables.descriptions);
    expect(stored.every((row) => '${row['VALUE']}'.startsWith('cdlk_v2:')),
        isTrue);
    expect(await secrets(database), {'1': 'Old ₹ value'});
  });

  for (final isWal in [false, true]) {
    test(
        'a backup opens on another phone with every record '
        '(${isWal ? 'write-ahead log' : 'rollback journal'})', () async {
      EncryptionHelper.useVaultKey(phoneA);
      final database = await vault();
      if (isWal) await useWal(database);
      await add(database, '1', 'first');
      await add(database, '2', 'newest');
      if (isWal) {
        expect(file('app_data/Pocket.sqlite-wal').lengthSync(), greaterThan(0));
      }
      await file('app_data/photo.jpg').writeAsString('photo');

      await createZipFile(password: 'my backup');
      expect(await secrets(database), {'1': 'first', '2': 'newest'},
          reason: 'the vault is not changed');
      final locked = await file('backup.zip').readAsBytes();
      expect(BackupLock.isLocked(locked), isTrue);
      expect(await BackupLock.unlock(locked, 'my Backup'), isNull);
      final bytes = (await BackupLock.unlock(locked, 'my backup'))!;
      expect(ZipDecoder().decodeBytes(bytes).map((entry) => entry.name).toSet(),
          {'Pocket.sqlite', 'photo.jpg'});

      final result = await BackupTestService(temporaryFolder: folder)
          .test(bytes, vaultTitleIds: {'1', '2'});
      expect(result.opens, isTrue);
      expect(result.records, 2);
      expect(result.missingRecords, 0);
      expect(result.damagedValues, 0);

      // Another phone, with its own key and other records.
      await database.delete(Tables.titles);
      await database.delete(Tables.descriptions);
      EncryptionHelper.useVaultKey(phoneB);
      await add(database, '9', 'other');
      await file('restore.zip').writeAsBytes(bytes);
      await extractZipFile();
      expect(await secrets(await vault()), {'1': 'first', '2': 'newest'});
      expect(file('app_data/photo.jpg').readAsStringSync(), 'photo');
      expect(
          Directory('${folder.path}/app_data')
              .listSync()
              .map((entry) => entry.uri.pathSegments.last)
              .toSet(),
          {'Pocket.sqlite', 'photo.jpg'});
      expect(file('restore.zip').existsSync(), isFalse);
      expect(Directory('${folder.path}/app_data_old').existsSync(), isFalse);
    });
  }

  /// A backup as older versions made it: every file of the vault as it was.
  Future<List<int>> oldBackup(
      {bool breakLog = false, bool cutLog = false}) async {
    final database = await vault();
    await add(database, '1', 'first');
    await useWal(database);
    await database.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
    await add(database, '2', 'newest');
    final archive = Archive();
    for (final name in ['Pocket.sqlite', 'Pocket.sqlite-wal']) {
      var bytes = await file('app_data/$name').readAsBytes();
      if (breakLog && name.endsWith('-wal')) {
        bytes = Uint8List.fromList(List.filled(bytes.length, 65));
      }
      if (cutLog && name.endsWith('-wal')) {
        bytes = bytes.sublist(0, bytes.length - 100);
      }
      archive.addFile(ArchiveFile(name, bytes.length, bytes));
    }
    return ZipEncoder().encode(archive)!;
  }

  test('an old backup keeps the records from its write-ahead log', () async {
    final bytes = await oldBackup();
    final result = await BackupTestService(temporaryFolder: folder)
        .test(bytes, vaultTitleIds: {'1', '2'});
    expect(result.records, 2);
    EncryptionHelper.useVaultKey(phoneA);
    await file('restore.zip').writeAsBytes(bytes);
    expect(await extractZipFile(), 'Backup restored.');
    expect(await secrets(await vault()), {'1': 'first', '2': 'newest'});
  });

  /// Makes a backup, restores it, and returns the message.
  Future<List<int>> backupNow() async {
    await createZipFile(password: 'my backup');
    return (await BackupLock.unlock(
        await file('backup.zip').readAsBytes(), 'my backup'))!;
  }

  Future<String> restore(List<int> bytes, List<RestoreChange> asked,
      {bool answer = true}) async {
    await file('restore.zip').writeAsBytes(bytes);
    return extractZipFile(confirm: (change) async {
      asked.add(change);
      return answer;
    });
  }

  test('restoring the same backup from both places changes nothing', () async {
    EncryptionHelper.useVaultKey(phoneA);
    await add(await vault(), '1', 'first');
    await file('app_data/photo.jpg').writeAsString('photo');
    final fromFile = await backupNow(), fromDrive = await backupNow();
    await (await vault()).update(Tables.titles, {'OPENED_COUNT': '5'});
    final asked = <RestoreChange>[];
    for (final bytes in [fromFile, fromDrive, fromFile]) {
      expect(await restore(bytes, asked), contains('Nothing was changed'));
    }
    expect(asked, isEmpty);
    expect(await secrets(await vault()), {'1': 'first'});
    expect(await (await vault()).query(Tables.titles), hasLength(1));

    // A photo that the vault lost still comes back.
    await file('app_data/photo.jpg').delete();
    expect(await restore(fromFile, asked), 'Backup restored.');
    expect(asked.single.losesSomething, isFalse);
    expect(file('app_data/photo.jpg').readAsStringSync(), 'photo');
  });

  test('an older backup asks before it deletes or changes records', () async {
    EncryptionHelper.useVaultKey(phoneA);
    await add(await vault(), '1', 'first');
    await add(await vault(), '2', 'second');
    final older = await backupNow();
    await (await vault()).update(
        Tables.descriptions, {'VALUE': EncryptionHelper.encryptText('edited')},
        where: 'TITLE_ID = ?', whereArgs: ['2']);
    await add(await vault(), '3', 'new');
    await (await vault()).insert(Tables.catMain, {
      'CAT_ID': 'own', 'CAT_IMG': 'i', 'CAT_NAME': 'Own', 'OPENED_COUNT': '0',
    });
    final newer = await backupNow();
    const everything = {'1': 'first', '2': 'edited', '3': 'new'};

    final asked = <RestoreChange>[];
    await expectLater(restore(older, asked, answer: false),
        throwsA(isA<RestoreCancelled>()));
    expect(asked.single.removedRecords, 1);
    expect(asked.single.changedRecords, 1);
    expect(asked.single.removedCategories, 1);
    expect(await secrets(await vault()), everything);
    expect(Directory('${folder.path}/restore_new').existsSync(), isFalse);

    // The other way round, the newer one brings everything back.
    expect(await restore(older, asked), 'Backup restored.');
    expect(await secrets(await vault()), {'1': 'first', '2': 'second'});
    asked.clear();
    expect(await restore(newer, asked), 'Backup restored.');
    expect(asked.single.removedRecords, 0);
    expect(await secrets(await vault()), everything);
  });

  test('a cut write-ahead log is reported', () async {
    final bytes = await oldBackup(cutLog: true);
    await file('restore.zip').writeAsBytes(bytes);
    expect(await extractZipFile(), contains('may be missing'));
    expect((await secrets(await vault()))['1'], 'first');
  });

  test('an unreadable write-ahead log does not stop a restore', () async {
    final bytes = await oldBackup(breakLog: true);
    await file('restore.zip').writeAsBytes(bytes);
    expect(await extractZipFile(), contains('may be missing'));
    expect(await secrets(await vault()), {'1': 'first'});
  });

  test('a database that does not open leaves the vault alone', () async {
    await add(await vault(), '1', 'mine');
    final archive = Archive()
      ..addFile(ArchiveFile('Pocket.sqlite', 4000, List.filled(4000, 65)));
    await file('restore.zip').writeAsBytes(ZipEncoder().encode(archive)!);
    await expectLater(extractZipFile(), throwsA(isA<RestoreProblem>()));
    expect(await secrets(await vault()), {'1': 'mine'});
  });
}
