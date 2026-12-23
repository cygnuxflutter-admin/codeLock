import 'dart:io';
import 'package:archive/archive.dart';
import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:code_lock/backup/backup_zip.dart';
import 'package:code_lock/backup/extract_zip.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/widget/code_lock_alertdialogbox.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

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
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: CodeLockColor.cardGradientStart,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CodeLockColor.glassBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: CodeLockColor.accentVibrant),
                const SizedBox(height: 16),
                Text(
                  "Creating encrypted backup...",
                  style: TextStyle(color: CodeLockColor.white, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      );

      // Create backup zip
      await createZipFile();

      final appDir = await getApplicationDocumentsDirectory();
      final sourceZip = File('${appDir.path}/backup.zip');

      if (!sourceZip.existsSync()) {
        if (context.mounted) Navigator.pop(context);
        if (context.mounted) {
          _showErrorSnackBar(context, "Failed to create backup file.");
        }
        return;
      }

      final dateStr = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final exportPath = '${appDir.path}/CodeLock_Backup_$dateStr.cdlk';
      final exportFile = await sourceZip.copy(exportPath);

      await LocalData.setLastBackupTimestamp(
        DateTime.now().millisecondsSinceEpoch,
      );
      if (Get.isRegistered<HomeScreenController>()) {
        Get.find<HomeScreenController>().refreshVaultInsights();
      }

      if (context.mounted) Navigator.pop(context);

      // Share or save via share sheet
      await Share.shareXFiles(
        [XFile(exportFile.path)],
        subject: 'CodeLock Encrypted Backup ($dateStr)',
        text: 'Encrypted backup of CodeLock vault created on $dateStr.',
      );
    } catch (e) {
      if (context.mounted && Navigator.canPop(context)) Navigator.pop(context);
      if (context.mounted) _showErrorSnackBar(context, "Backup export failed: $e");
    }
  }

  Future<void> importBackup(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.any,
      );

      if (result == null || result.files.isEmpty || result.files.single.path == null) {
        return; // User canceled
      }

      final pickedFilePath = result.files.single.path!;
      final pickedFile = File(pickedFilePath);
      final bytes = await pickedFile.readAsBytes();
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

      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: CodeLockColor.cardGradientStart,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CodeLockColor.glassBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: CodeLockColor.accentVibrant),
                const SizedBox(height: 16),
                Text(
                  "Restoring encrypted vault...",
                  style: TextStyle(color: CodeLockColor.white, fontSize: 14),
                ),
              ],
            ),
          ),
        ),
      );

      final appDir = await getApplicationDocumentsDirectory();
      final restoreTarget = File('${appDir.path}/restore.zip');

      // Copy selected file to restore.zip
      await pickedFile.copy(restoreTarget.path);

      // Extract zip
      await extractZipFile();

      // Refresh database
      DataBaseHelper().close();
      await DataBaseHelper().dataBase;

      if (Get.isRegistered<HomeScreenController>()) {
        final homeCtrl = Get.find<HomeScreenController>();
        await homeCtrl.getCatMainData();
        await homeCtrl.getTitleData();
      }

      if (context.mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: CodeLockColor.accentGradientEnd,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: const Text(
              "Backup Restored Successfully!",
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted && Navigator.canPop(context)) Navigator.pop(context);
      if (context.mounted) _showErrorSnackBar(context, "Restore failed: $e");
    }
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
