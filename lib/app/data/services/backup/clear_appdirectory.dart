import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

/// Deletes the copies of the vault that a backup or restore leaves in the
/// app's own folder. Files the user saved elsewhere are not touched.
Future<void> deleteFiles() async {
  if (kIsWeb) return;
  try {
    await deleteBackupCopiesIn(await getApplicationDocumentsDirectory());
  } catch (_) {}
}

@visibleForTesting
Future<void> deleteBackupCopiesIn(Directory appDir) async {
  await for (final entry in appDir.list()) {
    if (entry is! File) continue;
    final name = entry.path.split(RegExp(r'[/\\]')).last;
    if (name == 'backup.zip' ||
        name == 'restore.zip' ||
        (name.startsWith('CodeLock_Backup_') && name.endsWith('.cdlk'))) {
      await entry.delete();
    }
  }
}

/// Deletes every photo in the vault folder, but never the database.
Future<void> clearImageFolder() async =>
    clearPhotosIn(await getApplicationDocumentsDirectory());

@visibleForTesting
Future<void> clearPhotosIn(Directory appDir) async {
  final folder = Directory('${appDir.path}/app_data');
  if (!await folder.exists()) return;
  await for (final entry in folder.list()) {
    final name = entry.path.split(RegExp(r'[/\\]')).last;
    if (name.startsWith('Pocket.sqlite')) continue;
    await entry.delete(recursive: true);
  }
}

/// The photo window leaves a readable copy of each chosen photo in the cache.
/// The vault keeps its own, so these can go.
Future<void> clearPickedPhotos() async {
  try {
    await clearPickedPhotosIn(await getTemporaryDirectory());
  } catch (_) {}
}

@visibleForTesting
Future<void> clearPickedPhotosIn(Directory cache) async {
  // image_picker puts the original in a folder with a random UUID name and the
  // smaller version next to it.
  final uuid = RegExp(r'^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$');
  final photo =
      RegExp(r'\.(jpe?g|png|webp|gif|heic|heif|bmp)$', caseSensitive: false);
  await for (final entry in cache.list()) {
    final name = entry.path.split(RegExp(r'[/\\]')).last;
    if (entry is Directory ? uuid.hasMatch(name) : photo.hasMatch(name)) {
      await entry.delete(recursive: true);
    }
  }
}

/// Copies that Android's share and file windows needed for a moment.
Future<void> clearSharedCopies() async {
  try {
    final cache = await getTemporaryDirectory();
    for (final name in ['share_plus', 'file_picker']) {
      final folder = Directory('${cache.path}/$name');
      if (await folder.exists()) await folder.delete(recursive: true);
    }
  } catch (_) {}
}
