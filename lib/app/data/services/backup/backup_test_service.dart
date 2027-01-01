import 'dart:io';

import 'package:archive/archive.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Rows of a backup's database.
class BackupRows {
  final List<Map<String, dynamic>> titles;
  final List<Map<String, dynamic>> values;

  const BackupRows({required this.titles, required this.values});
}

class BackupTestResult {
  /// False when the file cannot be opened as a CodeLock backup.
  final bool opens;
  final int records;

  /// Records in the vault that the backup does not have.
  final int missingRecords;

  /// Records in the backup that are no longer in the vault.
  final int extraRecords;
  final int damagedValues;
  final int photos;
  final int missingPhotos;

  const BackupTestResult({
    required this.opens,
    this.records = 0,
    this.missingRecords = 0,
    this.extraRecords = 0,
    this.damagedValues = 0,
    this.photos = 0,
    this.missingPhotos = 0,
  });

  static const BackupTestResult broken = BackupTestResult(opens: false);

  bool get isDamaged => !opens || damagedValues > 0 || missingPhotos > 0;
}

/// Opens a backup in a temporary folder and counts what is in it.
///
/// It never writes to the vault, and removes the temporary copy afterwards.
class BackupTestService {
  BackupTestService({this.readRows = _readDatabase, this.temporaryFolder});

  final Future<BackupRows> Function(String databasePath) readRows;
  final Directory? temporaryFolder;

  Future<BackupTestResult> test(
    List<int> bytes, {
    required Set<String> vaultTitleIds,
  }) async {
    Directory? folder;
    try {
      final archive = ZipDecoder().decodeBytes(bytes, verify: true);
      final files = {
        for (final file in archive)
          if (file.isFile) path.posix.basename(file.name): file,
      };
      final database = files['Pocket.sqlite'];
      if (database == null) return BackupTestResult.broken;

      folder = await (temporaryFolder ?? await getTemporaryDirectory())
          .createTemp('backup_test');
      final copy = File(path.join(folder.path, 'test.sqlite'));
      await copy.writeAsBytes(database.content as List<int>, flush: true);
      final newest = files['Pocket.sqlite-wal'];
      if (newest != null) {
        await File('${copy.path}-wal')
            .writeAsBytes(newest.content as List<int>, flush: true);
      }
      final rows = await readRows(copy.path);

      final backupIds = {
        for (final row in rows.titles) row['TITLE_ID'].toString(),
      };
      int damaged = 0, photos = 0, missingPhotos = 0;
      for (final row in rows.values) {
        final stored = row['VALUE']?.toString() ?? '';
        final value = EncryptionHelper.decryptText(stored) ?? '';
        // A value locked to one phone would not open on another.
        if (EncryptionHelper.isDamaged(stored) ||
            EncryptionHelper.isPhoneLocked(stored)) {
          damaged++;
          continue;
        }
        final isPhoto = row['SUB_FIELD_TYPE']?.toString() == '5' &&
            value.trim().isNotEmpty &&
            value != 'null' &&
            backupIds.contains(row['TITLE_ID'].toString());
        if (!isPhoto) continue;
        photos++;
        if (!files.containsKey(path.posix.basename(value))) missingPhotos++;
      }
      return BackupTestResult(
        opens: true,
        records: backupIds.length,
        missingRecords: vaultTitleIds.difference(backupIds).length,
        extraRecords: backupIds.difference(vaultTitleIds).length,
        damagedValues: damaged,
        photos: photos,
        missingPhotos: missingPhotos,
      );
    } catch (e) {
      debugPrint('[BackupTest] The backup could not be read: ${e.runtimeType}');
      return BackupTestResult.broken;
    } finally {
      try {
        await folder?.delete(recursive: true);
      } catch (_) {}
    }
  }

  static Future<BackupRows> _readDatabase(String databasePath) async {
    final database =
        await openDatabase(databasePath, singleInstance: false);
    try {
      final check = await database.rawQuery('PRAGMA quick_check(1)');
      if (check.isEmpty || check.first.values.first != 'ok') {
        throw const FormatException('Damaged database');
      }
      return BackupRows(
        titles: await database.query('TITLES', columns: ['TITLE_ID']),
        values: await database.query('DESCRIPTIONS',
            columns: ['TITLE_ID', 'SUB_FIELD_TYPE', 'VALUE']),
      );
    } finally {
      await database.close();
    }
  }

  static Future<void> remember({required bool passed}) => LocalData.setText(
      SharedKey.lastBackupTest,
      '${DateTime.now().millisecondsSinceEpoch}|${passed ? 'ok' : 'failed'}');

  /// "Last tested: never", "Last tested today" or "Last test failed".
  static String lastTestLabel() {
    final parts = LocalData.getText(SharedKey.lastBackupTest).split('|');
    final millis = int.tryParse(parts.first);
    if (millis == null) return 'Last tested: never';
    if (parts.last != 'ok') return 'Last test failed';
    final days = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(millis))
        .inDays;
    if (days <= 0) return 'Last tested today';
    return 'Last tested $days ${days == 1 ? 'day' : 'days'} ago';
  }
}
