import 'dart:async';

import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/widget/progress_dialog.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/backup/google_drive_back_up.dart';
import 'package:code_lock/custom/timer_method.dart';
import 'package:get/get.dart';
import 'package:logger/logger.dart';
import 'package:googleapis/drive/v3.dart';

class SettingScreenController extends GetxController {
  RxDouble timer = 0.0.obs;
  SingletonTimer time = SingletonTimer();
  double value = 0;

  StreamController<List<File>> streamFiles = StreamController<List<File>>();

  final DriveBackUP drive = DriveBackUP();

  ProgressDialog? _progress;

  void _showLoadingDialog(String message) {
    final navigator = Get.key.currentState;
    if (navigator != null) _progress = ProgressDialog.show(navigator, message);
  }

  void _closeLoadingDialog() {
    _progress?.close();
    _progress = null;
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
        _closeLoadingDialog();
        Get.snackbar("Backup", "Success",
            colorText: Colors.white,
            backgroundColor: CodeLockColor.green.withValues(alpha: 0.8));
        getAllBackUp();
      },
      error: (err) {
        Logger().e("================ BACKUP FAILED: $err ================");
        _closeLoadingDialog();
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
      done: (message) async {
        Logger().i("================ RESTORE SUCCESSFUL ================");
        if (Get.isRegistered<HomeScreenController>()) {
          final homeCtrl = Get.find<HomeScreenController>();
          await homeCtrl.getCatMainData();
          await homeCtrl.getTitleData();
        }
        _closeLoadingDialog();
        Get.snackbar("Restore", message,
            colorText: Colors.white,
            duration: const Duration(seconds: 6),
            backgroundColor: CodeLockColor.green.withValues(alpha: 0.8));
        // The lock screen may be on top by now, and must stay there.
        if (!MasterPassword.isLockVisible) {
          Get.until((route) => route.settings.name == AppRoutes.HomeScreen);
        }
      },
      error: (err) {
        Logger().e("================ RESTORE FAILED: $err ================");
        _closeLoadingDialog();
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
      _closeLoadingDialog();
      Get.snackbar("Backup Deleted", "Success",
          colorText: Colors.white,
          backgroundColor: CodeLockColor.green.withOpacity(0.8));
    } catch (err) {
      _closeLoadingDialog();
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
