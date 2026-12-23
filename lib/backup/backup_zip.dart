import 'dart:io';
import 'package:archive/archive.dart';
import 'package:code_lock/services/vault_key_service.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

Future<void> createZipFile() async {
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

  await zipFile.writeAsBytes(zipFileBytes!);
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
          ? await _portableDatabase(file)
          : await file.readAsBytes();
      final zipFileName = filePath.substring(sourceDir.length + 1);

      archive.addFile(ArchiveFile(zipFileName, fileContent.length, fileContent));
    }
  }
}

/// The vault as it goes into a backup: a copy whose values do not need this
/// phone's key. The vault itself is not touched.
Future<List<int>> _portableDatabase(File source) async {
  final folder = await (await getTemporaryDirectory()).createTemp('backup');
  try {
    final copy = await source.copy('${folder.path}/copy.sqlite');
    final database = await openDatabase(copy.path, singleInstance: false);
    try {
      await VaultKeyService.makePortable(database);
      await database.execute('VACUUM');
    } finally {
      await database.close();
    }
    return await copy.readAsBytes();
  } finally {
    await folder.delete(recursive: true);
  }
}

Future<void> addFileToArchive(Archive archive, String filePath, String zipFileName) async {
  final file = File(filePath);
  final fileContent = await file.readAsBytes();

  archive.addFile(ArchiveFile(zipFileName, fileContent.length, fileContent));
}

void main() async {
  await createZipFile();
}
