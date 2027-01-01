import 'dart:io';
import 'package:archive/archive.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/backup/backup_lock.dart';
import 'package:code_lock/app/data/services/security/vault_key_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

/// Writes the vault to `backup.zip`, locked with [password].
Future<void> createZipFile({required String password}) async {
  final appDir = await getApplicationDocumentsDirectory();
  final folder1Path = '${appDir.path}/app_data';
  final zipFilePath = '${appDir.path}/backup.zip';

  final archive = Archive();
  final dir = Directory(folder1Path);
  if (await dir.exists()) {
    await addFilesToArchive(archive, folder1Path);
  }

  final zipFile = File(zipFilePath);
  final zipFileBytes = ZipEncoder().encode(archive);

  await zipFile.writeAsBytes(await BackupLock.lock(zipFileBytes!, password));
}

Future<void> addFilesToArchive(Archive archive, String sourceDir) async {
  final directory = Directory(sourceDir);
  final files = directory.listSync(recursive: true);

  for (var file in files) {
    if (file is File) {
      final filePath = file.path;
      final name = filePath.split(RegExp(r'[/\\]')).last;
      // SQLite's own working files belong to this phone's copy only.
      if (name.startsWith('Pocket.sqlite-')) continue;
      final fileContent = name == 'Pocket.sqlite'
          ? await _portableDatabase()
          : await file.readAsBytes();
      final zipFileName = filePath.substring(sourceDir.length + 1);

      archive.addFile(ArchiveFile(zipFileName, fileContent.length, fileContent));
    }
  }
}

/// The vault as it goes into a backup: a copy whose values do not need this
/// phone's key. The vault itself is not touched.
Future<List<int>> _portableDatabase() async {
  final folder = await (await getTemporaryDirectory()).createTemp('backup');
  try {
    final copy = File('${folder.path}/copy.sqlite');
    await copyDatabase(await DataBaseHelper().dataBase, copy.path);
    final database = await openDatabase(copy.path, singleInstance: false);
    try {
      await VaultKeyService.makePortable(database);
      await intoOneFile(database);
      await database.execute('VACUUM');
    } finally {
      await database.close();
    }
    return await copy.readAsBytes();
  } finally {
    await folder.delete(recursive: true);
  }
}

/// Copies an open database, with the newest records. On some phones SQLite
/// keeps those in a second file, "-wal", until it has time to move them.
Future<void> copyDatabase(Database database, String target) async {
  // The lock keeps Autofill from saving while the files are copied.
  await database.transaction((_) async {
    await File(database.path).copy(target);
    final newest = File('${database.path}-wal');
    if (await newest.exists()) await newest.copy('$target-wal');
  }, exclusive: true);
}

/// Moves everything from SQLite's working files into the database file.
Future<void> intoOneFile(Database database) async {
  await database.rawQuery('PRAGMA wal_checkpoint(TRUNCATE)');
  await database.rawQuery('PRAGMA journal_mode = DELETE');
}

Future<void> addFileToArchive(Archive archive, String filePath, String zipFileName) async {
  final file = File(filePath);
  final fileContent = await file.readAsBytes();

  archive.addFile(ArchiveFile(zipFileName, fileContent.length, fileContent));
}
