import 'dart:io';
import 'dart:typed_data';

import 'package:code_lock/app/data/services/backup/google_drive_back_up.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/data/services/backup/backup_test_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

/// Gets the chosen backup and tests it. Nothing is restored.
class BackupTestController extends GetxController {
  bool isDrive = true;
  bool isTesting = false;

  /// What the last test found. Null when there was no backup, or when the user
  /// did not enter its password.
  BackupTestResult? result;
  String? problem;
  String source = '';

  void choose({required bool isDrive}) {
    this.isDrive = isDrive;
    update();
  }

  /// [open] asks for the backup password and gives back the opened backup.
  Future<void> run(Future<Uint8List?> Function(Uint8List bytes) open) async {
    isTesting = true;
    source = '';
    problem = null;
    result = null;
    update();
    try {
      final vault = Get.find<HomeScreenController>();
      await vault.getTitleData();
      final ids = vault.titles.map((t) => t.titleId ?? '').toSet()..remove('');
      Future<BackupTestResult?> test(Uint8List bytes) async {
        await _backInVault();
        final opened = await open(bytes);
        return opened == null
            ? null
            : BackupTestService().test(opened, vaultTitleIds: ids);
      }

      isDrive ? await _testDrive(test) : await _testFile(test);
    } catch (_) {
      problem = isDrive
          ? 'Could not reach Google Drive. Check the internet and try again.'
          : 'Could not read that file. Try again.';
    }
    await _backInVault();
    final found = result;
    if (found != null)
      await BackupTestService.remember(passed: !found.isDamaged);
    isTesting = false;
    update();
  }

  /// Coming back from the file window or the Google sign-in locks the vault. The
  /// password question and the result wait for the passcode: opened at once, they
  /// would leave a second lock behind.
  Future<void> _backInVault() async {
    await Future.delayed(const Duration(milliseconds: 400));
    await MasterPassword.waitUntilUnlocked();
  }

  Future<void> _testDrive(
      Future<BackupTestResult?> Function(Uint8List) test) async {
    final folder = await getTemporaryDirectory();
    final copy = File('${folder.path}/drive_backup_test.zip');
    try {
      final file = await DriveBackUP().downloadLatestTo(copy.path);
      if (file == null) {
        problem = 'No backup was opened. Make a Google Drive backup '
            'first, or sign in to the account that has it.';
        return;
      }
      final date = file.modifiedTime?.toLocal();
      source = date == null
          ? 'Newest backup in Google Drive'
          : 'Drive backup from ${DateFormat('d MMM yyyy').format(date)}';
      result = await test(await copy.readAsBytes());
    } finally {
      if (copy.existsSync()) copy.deleteSync();
    }
  }

  Future<void> _testFile(
      Future<BackupTestResult?> Function(Uint8List) test) async {
    final picked = await FilePicker.platform.pickFiles(type: FileType.any);
    final file = picked?.files.single;
    if (file?.path == null) return;
    source = file!.name;
    result = await test(await File(file.path!).readAsBytes());
    // Removes the copy the file picker made, not the user's file.
    await FilePicker.platform.clearTemporaryFiles();
  }
}
