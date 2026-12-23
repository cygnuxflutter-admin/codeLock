import 'dart:async';
import 'dart:io';

import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/backup/google_drive_back_up.dart';
import 'package:code_lock/custom/timer_method.dart';
import 'package:get/get.dart';
import 'package:logger/logger.dart';
import 'package:googleapis/drive/v3.dart';
import 'package:path_provider/path_provider.dart';

class SettingScreenController extends GetxController {
  RxDouble timer = 0.0.obs;
  SingletonTimer time = SingletonTimer();
  double value = 0;

  StreamController<List<File>> streamFiles = StreamController<List<File>>();

  final DriveBackUP drive = DriveBackUP();

  void _showLoadingDialog(String message) {
    Get.dialog(
      barrierDismissible: false,
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: CodeLockColor.glassBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: CodeLockColor.accentVibrant),
                const SizedBox(height: 20),
                Text(
                  message,
                  style: TextStyle(
                      color: CodeLockColor.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w500),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void backUp() {
    _showLoadingDialog("Backing up your data...\nPlease wait.");
    drive.backup(
      done: () async {
        Logger().i("================ BACKUP SUCCESSFUL ================");
        await LocalData.setLastBackupTimestamp(
          DateTime.now().millisecondsSinceEpoch,
        );
        if (Get.isRegistered<HomeScreenController>()) {
          Get.find<HomeScreenController>().refreshVaultInsights();
        }
        Get.back(); // close loading dialog
        Get.snackbar("Backup", "Success",
            colorText: Colors.white,
            backgroundColor: CodeLockColor.green.withValues(alpha: 0.8));
        getAllBackUp();
      },
      error: (err) {
        Logger().e("================ BACKUP FAILED: $err ================");
        Get.back(); // close loading dialog
        String message = "$err";
        if (message.contains("ApiException: 10")) {
          message =
              "Google Sign-In Error: Please ensure Keystore/CodeLock.jks is used or add your Debug SHA-1 to Firebase.";
        }
        Get.snackbar("Backup Failed", message,
            colorText: Colors.white,
            backgroundColor: Colors.redAccent.withValues(alpha: 0.9),
            duration: const Duration(seconds: 4));
      },
    );
  }

  void restore(String id) async {
    _showLoadingDialog("Restoring your data...\nPlease wait.");
    drive.restore(
      id: id,
      done: () async {
        Logger().i("================ RESTORE SUCCESSFUL ================");
        DataBaseHelper().close();
        await DataBaseHelper().dataBase;
        if (Get.isRegistered<HomeScreenController>()) {
          final homeCtrl = Get.find<HomeScreenController>();
          await homeCtrl.getCatMainData();
          await homeCtrl.getTitleData();
        }
        Get.back(); // close loading dialog
        Get.snackbar("Restore", "Vault restored successfully",
            colorText: Colors.white,
            backgroundColor: CodeLockColor.green.withValues(alpha: 0.8));
        Get.until((route) => route.settings.name == AppRoutes.HomeScreen);
      },
      error: (err) {
        Logger().e("================ RESTORE FAILED: $err ================");
        Get.back();
        Get.snackbar("Restore Failed", "$err",
            colorText: Colors.white,
            backgroundColor: Colors.redAccent.withValues(alpha: 0.9));
      },
    );
  }

  Future<void> getAllBackUp() async {
    if (streamFiles.isClosed) {
      streamFiles = StreamController<List<File>>();
    }
    final data = await drive.getAll();
    streamFiles.sink.add(data);
  }

  void deleteBackUp(String id) async {
    _showLoadingDialog("Deleting backup...\nPlease wait.");
    try {
      await drive.deleteFile(id);
      await getAllBackUp();
      Get.back(); // close loading dialog
      Get.snackbar("Backup Deleted", "Success",
          colorText: Colors.white,
          backgroundColor: CodeLockColor.green.withOpacity(0.8));
    } catch (err) {
      Get.back(); // close loading dialog
      Get.snackbar("Delete Failed", "$err",
          colorText: Colors.white,
          backgroundColor: Colors.redAccent.withOpacity(0.8));
    }
  }

  @override
  void dispose() {
    streamFiles.close();
    super.dispose();
  }

  void close() {
    streamFiles.close();
  }
}

// Future<void> clearImageFolder() async {
//   final Directory appDir = await getApplicationDocumentsDirectory();
//   final String folderPath = '${appDir.path}/app_data';
//   final Directory folder = Directory(folderPath);
//   if (await folder.exists()) {
//     List<FileSystemEntity> files = folder.listSync(recursive: false);
//     for (FileSystemEntity file in files) {
//       if (file is File) {
//         await file.delete();
//       }
//     }
//   }
// }

Future<void> clearImageFolder() async {
  final Directory appDir = await getApplicationDocumentsDirectory();
  final String folderPath = '${appDir.path}/app_data';
  final Directory folder = Directory(folderPath);
  print("*****************************************************");
  if (await folder.exists()) {
    List<FileSystemEntity> files = folder.listSync(recursive: false);
    for (FileSystemEntity file in files) {
      if (file is File ||
          (file.path.endsWith('.jpg') ||
              file.path.endsWith('.png') ||
              file.path.endsWith('.jpeg') ||
              file.path.endsWith('.svg'))) {
        print("images deleted");
        // Add additional image file extensions if needed (e.g., '.png', '.jpeg')
        await file.delete();
      }
    }
  } else {
    print("folder doesn't exist");
  }
}
