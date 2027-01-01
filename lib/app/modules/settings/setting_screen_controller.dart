import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/services/backup/clear_appdirectory.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'dart:async';

import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/core/widgets/progress_dialog.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/app/data/services/backup/backup_password.dart';
import 'package:code_lock/app/data/services/backup/google_drive_back_up.dart';
import 'package:code_lock/app/data/services/backup/restore_check.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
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

  Future<void> backUp() async {
    final context = Get.key.currentContext;
    if (context == null) return;
    final password = await BackupPassword.forNewBackup(context);
    if (password == null) return;
    _showLoadingDialog("Backing up your data...\nPlease wait.");
    drive.backup(
      password: password,
      done: () async {
        Logger().i("================ BACKUP SUCCESSFUL ================");
        await ModuleAccess.use(AppModule.backup);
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
        Get.snackbar("Backup Failed", DriveProblem.textFor(err),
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
      open: (bytes) async {
        final context = Get.key.currentContext;
        return context == null ? null : BackupPassword.open(context, bytes);
      },
      confirm: (change) => confirmRestoreLoss(Get.key.currentContext, change),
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
        Get.snackbar("Restore Failed", DriveProblem.textFor(err),
            colorText: Colors.white,
            backgroundColor: Colors.redAccent.withValues(alpha: 0.9));
      },
    );
  }

  Future<void> getAllBackUp() async {
    if (streamFiles.isClosed) {
      streamFiles = StreamController<List<File>>();
    }
    try {
      final data = await drive.getAll();
      if (!streamFiles.isClosed) streamFiles.sink.add(data);
    } catch (err) {
      if (!streamFiles.isClosed) {
        streamFiles.sink.addError(DriveProblem.textFor(err));
      }
    }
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
      Get.snackbar("Delete Failed", DriveProblem.textFor(err),
          colorText: Colors.white,
          backgroundColor: Colors.redAccent.withOpacity(0.8));
    }
  }

  Future<void> resetAllData() async {
    SingletonTimer().stopTimer();
    // Records go first and the passcode last, so a stopped reset never
    // leaves records without a lock.
    await AppDataBase().resetDataBase();
    await clearImageFolder();
    await deleteFiles();
    await clearSharedCopies();
    await clearPickedPhotos();
    await LocalData.clear();
    unawaited(PremiumService.instance.start());
    await ThemeController.instance.resetToDefault();
    Get.offAllNamed(AppRoutes.SplashScreen);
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
