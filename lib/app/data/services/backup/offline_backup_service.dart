import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:code_lock/app/data/services/backup/backup_password.dart';
import 'package:code_lock/app/data/services/backup/backup_zip.dart';
import 'package:code_lock/app/data/services/backup/clear_appdirectory.dart';
import 'package:code_lock/app/data/services/backup/extract_zip.dart';
import 'package:code_lock/app/data/services/backup/restore_check.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/widgets/code_lock_alertdialogbox.dart';
import 'package:code_lock/app/core/widgets/progress_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

class OfflineBackupService {
  OfflineBackupService._internal();
  static final OfflineBackupService instance = OfflineBackupService._internal();

  /// Validates that [bytes] is a valid zip archive containing `Pocket.sqlite`.
  static bool isValidBackupArchive(List<int> bytes) {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      return archive.any(
        (entry) =>
            entry.isFile &&
            (entry.name == 'Pocket.sqlite' ||
                entry.name.endsWith('/Pocket.sqlite')),
      );
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  Future<void> Function(BuildContext context)? exportOverrideForTesting;

  Future<void> exportBackup(BuildContext context) async {
    if (exportOverrideForTesting != null) {
      await exportOverrideForTesting!(context);
      return;
    }
    final password = await BackupPassword.forNewBackup(context);
    if (password == null || !context.mounted) return;
    final progress =
        ProgressDialog.show(Navigator.of(context), "Creating backup...");
    try {
      // Create backup zip
      await createZipFile(password: password);

      final appDir = await getApplicationDocumentsDirectory();
      final sourceZip = File('${appDir.path}/backup.zip');

      if (!sourceZip.existsSync()) {
        progress.close();
        if (context.mounted) {
          _showErrorSnackBar(context, "Failed to create backup file.");
        }
        return;
      }

      final dateStr = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final bytes = await sourceZip.readAsBytes();
      progress.close();

      // The phone's own save window. It offers folders on this phone, and
      // Google Drive when that is installed. The share window has no "save".
      final savedAs = await FilePicker.platform.saveFile(
        fileName: 'CodeLock_Backup_$dateStr.cdlk',
        bytes: bytes,
      );
      // Coming back from the save window locks the vault. The message waits.
      await Future.delayed(const Duration(milliseconds: 400));
      await MasterPassword.waitUntilUnlocked();
      if (savedAs == null) {
        if (context.mounted) {
          _showErrorSnackBar(context, "Export cancelled. No backup was saved.");
        }
        return;
      }
      await ModuleAccess.use(AppModule.backup);
      await LocalData.setLastBackupTimestamp(
        DateTime.now().millisecondsSinceEpoch,
      );
      if (Get.isRegistered<HomeScreenController>()) {
        Get.find<HomeScreenController>().refreshVaultInsights();
      }
      if (context.mounted) {
        _showMessage(context, "Backup saved. Keep a copy outside this phone too.");
      }
    } catch (e) {
      progress.close();
      if (context.mounted) _showErrorSnackBar(context, "Backup export failed: $e");
    } finally {
      // The user has the saved file. No copy stays in the app's folder.
      await deleteFiles();
    }
  }

  Future<void> importBackup(BuildContext context) async {
    ProgressDialog? progress;
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (result == null || result.files.isEmpty || result.files.single.path == null) {
        return; // User canceled
      }

      // Coming back from the file window locks the vault. Questions and errors
      // must wait for the passcode, not open on top of or under the lock.
      await Future.delayed(const Duration(milliseconds: 400));
      await MasterPassword.waitUntilUnlocked();

      final pickedFilePath = result.files.single.path!;
      final pickedFile = File(pickedFilePath);
      if (!context.mounted) return;
      final picked = await pickedFile.readAsBytes();
      if (!context.mounted) return;
      final bytes =
          await BackupPassword.open(context, picked, showProgress: true);
      if (bytes == null) return; // User cancelled
      await MasterPassword.waitUntilUnlocked();
      if (!isValidBackupArchive(bytes)) {
        if (context.mounted) {
          _showErrorSnackBar(
            context,
            "Selected file is not a valid CodeLock (.cdlk / .zip) backup.",
          );
        }
        return;
      }

      if (!context.mounted) return;
      bool confirmed = false;
      await CodeLockAlertDialogbox(
        context,
        titletext: "Restore Local Backup?",
        text:
            "Restoring from this backup will replace your current local vault entries. Continue?",
        first: "Cancel",
        second: "Restore",
        NoOnPressed: () {
          Navigator.of(context).pop();
        },
        YesOnPressed: () {
          confirmed = true;
          Navigator.of(context).pop();
        },
      );
      if (!confirmed || !context.mounted) return;

      progress = ProgressDialog.show(
          Navigator.of(context), "Restoring your vault...");

      final appDir = await getApplicationDocumentsDirectory();
      final restoreTarget = File('${appDir.path}/restore.zip');

      await restoreTarget.writeAsBytes(bytes);

      // Extract zip
      final message = await extractZipFile(
        confirm: (change) =>
            confirmRestoreLoss(context.mounted ? context : null, change),
      );

      if (Get.isRegistered<HomeScreenController>()) {
        final homeCtrl = Get.find<HomeScreenController>();
        await homeCtrl.getCatMainData();
        await homeCtrl.getTitleData();
      }

      progress.close();

      if (context.mounted) {
        _showMessage(context, message);
      }
    } catch (e) {
      progress?.close();
      if (context.mounted) {
        _showErrorSnackBar(
            context, e is RestoreCancelled ? '$e' : "Restore failed: $e");
      }
    } finally {
      await clearSharedCopies();
    }
  }

  void _showMessage(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: CodeLockColor.accentGradientEnd,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        duration: const Duration(seconds: 6),
        content: Text(
          msg,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  void _showErrorSnackBar(BuildContext context, String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.redAccent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Text(msg, style: const TextStyle(color: Colors.white)),
      ),
    );
  }
}
