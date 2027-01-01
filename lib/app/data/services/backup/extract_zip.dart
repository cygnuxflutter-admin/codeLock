import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/backup/backup_zip.dart';
import 'package:code_lock/app/data/services/backup/restore_check.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/data/services/security/vault_key_service.dart';
import 'package:flutter/foundation.dart';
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

class RestoreCancelled extends RestoreProblem {
  const RestoreCancelled()
      : super('Restore was cancelled. Your vault was not changed.');
}

/// Replaces the vault with the backup in `restore.zip`.
///
/// The backup is unpacked and checked next to the vault first. The vault is
/// swapped only when the backup opens, and comes back if the swap fails.
/// With [confirm], a backup that the vault already matches changes nothing, and
/// [confirm] is asked before the swap. Returns what to tell the user.
Future<String> extractZipFile(
    {Future<bool> Function(RestoreChange change)? confirm}) async {
  final appDir = await getApplicationDocumentsDirectory();
  final source = File('${appDir.path}/restore.zip');
  final ready = Directory('${appDir.path}/restore_new');
  try {
    if (!await source.exists()) {
      throw const RestoreProblem('The backup file was not found.');
    }
    if (await ready.exists()) await ready.delete(recursive: true);
    await unpackBackup(await source.readAsBytes(), ready);
    final isComplete =
        await _checkDatabase(File('${ready.path}/$_databaseName'));

    final change = confirm == null ? null : await _compare(appDir, ready);
    if (change != null) {
      if (isComplete && change.isSame) {
        return 'Your vault already has everything in this backup. Nothing was '
            'changed.';
      }
      if (!await confirm!(change)) throw const RestoreCancelled();
    }

    final hadRecords = await ModuleAccess.vaultHasRecords();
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
    if (hadRecords) await ModuleAccess.use(AppModule.restore);
    return isComplete
        ? 'Backup restored.'
        : 'Backup restored, but its newest records could not be read and may '
            'be missing. Check your records and keep the backup file.';
  } finally {
    if (await ready.exists()) await ready.delete(recursive: true);
    if (await source.exists()) await source.delete();
  }
}

/// Null when the vault cannot be read: a restore is then the way to repair it.
Future<RestoreChange?> _compare(Directory appDir, Directory ready) async {
  Database? backup;
  try {
    backup = await openDatabase('${ready.path}/$_databaseName',
        singleInstance: false);
    return await compareWithVault(
      vault: await DataBaseHelper().dataBase,
      vaultFolder: Directory('${appDir.path}/app_data'),
      backup: backup,
      backupFolder: ready,
    );
  } catch (_) {
    return null;
  } finally {
    await backup?.close();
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
/// False when the file with the newest records had to be left out.
Future<bool> _checkDatabase(File file) async {
  final newest = File('${file.path}-wal');
  if (!await newest.exists()) {
    await _openAndCheck(file);
    return true;
  }
  // SQLite skips the damaged part of this file without an error.
  final isWhole = isWholeLog(await newest.readAsBytes());
  final original = await file.copy('${file.path}.original');
  try {
    await _openAndCheck(file);
    return isWhole;
  } on _NoRoomToCheck {
    rethrow;
  } on RestoreProblem {
    // The two files do not fit together. The database alone may still open.
    if (await newest.exists()) await newest.delete();
    await original.copy(file.path);
    await _openAndCheck(file);
    return false;
  } finally {
    await original.delete();
  }
}

/// The phone failed, not the backup, so nothing may be left out.
class _NoRoomToCheck extends RestoreProblem {
  const _NoRoomToCheck()
      : super('Your phone could not write the backup. Free some storage and '
            'try again. Your vault was not changed.');
}

bool _isStorageError(Object error) {
  if (error is FileSystemException) return true;
  if (error is! DatabaseException) return false;
  const full = 13, readOrWrite = 10;
  final code = (error.getResultCode() ?? 0) & 0xff;
  final text = '$error'.toLowerCase();
  return code == full ||
      code == readOrWrite ||
      text.contains('disk is full') ||
      text.contains('disk i/o error');
}

/// Whether every record change in a SQLite write-ahead log can be read.
/// Format: https://www.sqlite.org/fileformat2.html#the_write_ahead_log
@visibleForTesting
bool isWholeLog(Uint8List log) {
  const headerSize = 32, frameHeaderSize = 24;
  if (log.isEmpty) return true;
  if (log.length < headerSize) return false;
  final data = ByteData.sublistView(log);
  final magic = data.getUint32(0);
  if (magic & 0xfffffffe != 0x377f0682) return false;
  final endian = magic & 1 == 1 ? Endian.big : Endian.little;

  var first = 0, second = 0;
  void add(int from, int to) {
    for (var at = from; at < to; at += 8) {
      first = (first + data.getUint32(at, endian) + second) & 0xffffffff;
      second = (second + data.getUint32(at + 4, endian) + first) & 0xffffffff;
    }
  }

  bool matches(int at) =>
      data.getUint32(at) == first && data.getUint32(at + 4) == second;

  add(0, 24);
  if (!matches(24)) return false;
  final pageSize = data.getUint32(8);
  if (pageSize < 512 || pageSize % 8 != 0) return false;
  final frameSize = frameHeaderSize + pageSize;
  for (var at = headerSize; at < log.length; at += frameSize) {
    if (at + frameHeaderSize > log.length) return false;
    // Frames left from before the last checkpoint carry another salt.
    if (data.getUint32(at + 8) != data.getUint32(16) ||
        data.getUint32(at + 12) != data.getUint32(20)) {
      return true;
    }
    if (at + frameSize > log.length) return false;
    add(at, at + 8);
    add(at + frameHeaderSize, at + frameSize);
    if (!matches(at + 16)) return false;
  }
  return true;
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
  } catch (error) {
    if (_isStorageError(error)) throw const _NoRoomToCheck();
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
