import 'dart:io';

import 'package:archive/archive.dart';
import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:code_lock/backup/backup_zip.dart';
import 'package:code_lock/custom/encryption_helper.dart';
import 'package:code_lock/services/vault_key_service.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

const String _databaseName = 'Pocket.sqlite';

/// A restore that stopped before it changed the vault.
class RestoreProblem implements Exception {
  final String message;

  const RestoreProblem(this.message);

  @override
  String toString() => message;
}

/// Replaces the vault with the backup in `restore.zip`.
///
/// The backup is unpacked and checked next to the vault first. The vault is
/// swapped only when the backup opens, and comes back if the swap fails.
Future<void> extractZipFile() async {
  final appDir = await getApplicationDocumentsDirectory();
  final source = File('${appDir.path}/restore.zip');
  final ready = Directory('${appDir.path}/restore_new');
  try {
    if (!await source.exists()) {
      throw const RestoreProblem('The backup file was not found.');
    }
    if (await ready.exists()) await ready.delete(recursive: true);
    await unpackBackup(await source.readAsBytes(), ready);
    await _checkDatabase(File('${ready.path}/$_databaseName'));

    await DataBaseHelper().close();
    swapInVault(appDir);
    try {
      await (await DataBaseHelper().dataBase).query(Tables.titles, limit: 1);
    } catch (_) {
      await DataBaseHelper().close();
      undoVaultSwap(appDir);
      rethrow;
    }
    final old = Directory('${appDir.path}/app_data_old');
    if (await old.exists()) await old.delete(recursive: true);
  } finally {
    if (await ready.exists()) await ready.delete(recursive: true);
    if (await source.exists()) await source.delete();
  }
}

/// Writes the files of a backup to [target]. Names that point outside the
/// vault folder are left out. Backups of older versions can hold their newest
/// records in "Pocket.sqlite-wal", so that file is kept.
Future<void> unpackBackup(List<int> bytes, Directory target) async {
  const damaged =
      RestoreProblem('This backup is damaged. Your vault was not changed.');
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes, verify: true);
  } catch (_) {
    throw damaged;
  }
  final databases = [
    for (final file in archive)
      if (file.isFile && path.posix.basename(_slashes(file)) == _databaseName)
        _slashes(file),
  ]..sort((a, b) => a.length.compareTo(b.length));
  if (databases.isEmpty) {
    throw const RestoreProblem(
        'This is not a CodeLock backup. Your vault was not changed.');
  }

  // Some backups keep everything inside one folder.
  final folder = path.posix.dirname(databases.first);
  for (final file in archive) {
    if (!file.isFile) continue;
    var name = _slashes(file);
    if (folder != '.') {
      if (!name.startsWith('$folder/')) continue;
      name = name.substring(folder.length + 1);
    }
    if (!isSafeBackupName(name)) continue;
    final output = File('${target.path}/${path.posix.normalize(name)}');
    final List<int> content;
    try {
      content = file.content as List<int>;
    } catch (_) {
      throw damaged;
    }
    await output.parent.create(recursive: true);
    await output.writeAsBytes(content, flush: true);
  }
  if (!await File('${target.path}/$_databaseName').exists()) throw damaged;
}

String _slashes(ArchiveFile file) => file.name.replaceAll(r'\', '/');

bool isSafeBackupName(String name) {
  final clean = path.posix.normalize(name);
  return name.isNotEmpty &&
      clean != '.' &&
      !path.posix.isAbsolute(clean) &&
      !clean.contains(':') &&
      !clean.contains('\u0000') &&
      !clean.split('/').contains('..') &&
      (clean == '$_databaseName-wal' ||
          !path.posix.basename(clean).startsWith('$_databaseName-'));
}

/// Opens the unpacked database, checks it, and gives it this phone's key.
Future<void> _checkDatabase(File file) async {
  final newest = File('${file.path}-wal');
  if (!await newest.exists()) return _openAndCheck(file);
  final original = await file.copy('${file.path}.original');
  try {
    await _openAndCheck(file);
  } on RestoreProblem {
    // The two files do not fit together. The database alone may still open.
    if (await newest.exists()) await newest.delete();
    await original.copy(file.path);
    await _openAndCheck(file);
  } finally {
    await original.delete();
  }
}

Future<void> _openAndCheck(File file) async {
  Database? database;
  try {
    database = await openDatabase(file.path, singleInstance: false);
    final check = await database.rawQuery('PRAGMA quick_check(1)');
    if (check.isEmpty || check.first.values.first != 'ok') {
      throw const FormatException('Damaged database');
    }
    for (final table in [
      Tables.titles,
      Tables.descriptions,
      Tables.catMain,
      Tables.subCat,
    ]) {
      await database.query(table, limit: 1);
    }
    if (EncryptionHelper.hasVaultKey) {
      await VaultKeyService.upgradeVault(database);
    }
    await intoOneFile(database);
  } catch (_) {
    throw const RestoreProblem(
        'This backup is damaged. Your vault was not changed.');
  } finally {
    await database?.close();
  }
}

/// Puts `restore_new` in place of the vault and keeps the vault as
/// `app_data_old`. Done in one go, so nothing can open the vault in between.
void swapInVault(Directory appDir) {
  final vault = Directory('${appDir.path}/app_data');
  final old = Directory('${appDir.path}/app_data_old');
  if (old.existsSync()) old.deleteSync(recursive: true);
  if (vault.existsSync()) vault.renameSync(old.path);
  try {
    Directory('${appDir.path}/restore_new').renameSync(vault.path);
  } catch (_) {
    if (old.existsSync()) old.renameSync(vault.path);
    rethrow;
  }
}

void undoVaultSwap(Directory appDir) {
  final vault = Directory('${appDir.path}/app_data');
  final old = Directory('${appDir.path}/app_data_old');
  if (!old.existsSync()) return;
  if (vault.existsSync()) vault.deleteSync(recursive: true);
  old.renameSync(vault.path);
}

/// Finishes or undoes a restore that the phone stopped half way. Must run
/// before anything opens the vault.
Future<void> recoverInterruptedRestore() async {
  try {
    recoverVaultIn(await getApplicationDocumentsDirectory());
  } catch (_) {}
}

void recoverVaultIn(Directory appDir) {
  final old = Directory('${appDir.path}/app_data_old');
  if (old.existsSync()) {
    if (File('${appDir.path}/app_data/$_databaseName').existsSync()) {
      old.deleteSync(recursive: true);
    } else {
      undoVaultSwap(appDir);
    }
  }
  final ready = Directory('${appDir.path}/restore_new');
  if (ready.existsSync()) ready.deleteSync(recursive: true);
}
