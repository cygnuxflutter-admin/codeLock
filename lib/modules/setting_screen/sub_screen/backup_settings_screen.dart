import 'package:code_lock/widget/code_lock_nav_bar.dart';
import 'dart:async';

import 'package:code_lock/premium/module_access.dart';
import 'package:code_lock/premium/module_gate.dart';
import 'package:code_lock/premium/premium_service.dart';
import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/backup/backup_password.dart';
import 'package:code_lock/backup/clear_appdirectory.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/custom/image/code_lock_image.dart';
import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/modules/setting_screen/setting_screen_controller.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/offline_backup_service.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:code_lock/widget/code_lock_alertdialogbox.dart';
import 'package:code_lock/widget/code_lock_settingbutton.dart';
import 'package:code_lock/widget/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Backup, restore and reset. Security-sensitive, so it never shows ads.
class BackupSettingsScreen extends StatefulWidget {
  BackupSettingsScreen({Key? key}) : super(key: key);

  final SettingScreenController settingScreenController =
      Get.put(SettingScreenController());

  /// "No backup yet", "Last backup today" or "Last backup 3d ago".
  static String lastBackupLabel() {
    final timestamp = LocalData.getLastBackupTimestamp;
    if (timestamp <= 0) return 'No backup yet';
    final days = DateTime.now()
        .difference(DateTime.fromMillisecondsSinceEpoch(timestamp))
        .inDays;
    return days <= 0 ? 'Last backup today' : 'Last backup ${days}d ago';
  }

  @override
  State<BackupSettingsScreen> createState() => _BackupSettingsScreenState();
}

class _BackupSettingsScreenState extends State<BackupSettingsScreen> {
  void _confirm({
    required String title,
    required String text,
    required String confirmLabel,
    required VoidCallback onConfirm,
  }) {
    detectOnTap();
    CodeLockAlertDialogbox(
      context,
      titletext: title,
      text: text,
      first: allLanguages!.notNow,
      second: confirmLabel,
      NoOnPressed: () {
        detectOnTap();
        Get.back();
      },
      YesOnPressed: onConfirm,
    );
  }

  void _openBackup(VoidCallback start) {
    detectOnTap();
    openModule(context, AppModule.backup, onAllowed: start);
  }

  void _backUpToDrive() {
    _confirm(
      title: "Back Up Your Data",
      text:
          "Save a copy of your vault in your own Google Drive.\n\nYou can restore it anytime on your other devices.",
      confirmLabel: allLanguages!.ok,
      onConfirm: () {
        detectOnTap();
        Get.back();
        widget.settingScreenController.backUp();
      },
    );
  }

  void _exportBackup() {
    Future<void> runExport() async {
      await OfflineBackupService.instance.exportBackup(context);
      if (mounted) setState(() {});
    }

    _confirm(
      title: "Export Backup File",
      text: "Save a copy of your vault as a .cdlk file.\n\nIt opens only with your backup password, so keep that password safe.",
      confirmLabel: "Export",
      onConfirm: () {
        detectOnTap();
        Get.back();
        runExport();
      },
    );
  }

  Future<void> _changeBackupPassword() async {
    detectOnTap();
    if (!await MasterPassword.ask() || !mounted) return;
    final password = await BackupPassword.create(context);
    if (password == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Saved. Backups you already made keep their old '
            'password.')));
  }

  Future<void> _resetAllData() async {
    detectOnTap();
    if (!await MasterPassword.ask() || !mounted) return;
    _confirm(
      title: "Reset All Data",
      text:
          "Are you sure you want to reset all data?\n\nThis will permanently delete all your records. This action cannot be undone.",
      confirmLabel: allLanguages!.ok,
      onConfirm: () async {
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
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      ThemeController.instance.themeVersion.value;
      return SettingsScaffold(
        title: "Backup & Data",
        tab: HomeTab.backup,
        onBack: () {
          detectOnTap();
          Get.back();
        },
        children: [
          SettingsGroup(
            title: "Google Drive",
            children: [
              SettingButton(
                key: const Key('drive_backup_setting'),
                onTap: () => _openBackup(_backUpToDrive),
                icons: const AssetImage(CodeLockImages.backup),
                text: allLanguages!.backUp,
                subtitle: BackupSettingsScreen.lastBackupLabel(),
                iconcolor: CodeLockColor.accentBlue,
              ),
              SettingButton(
                key: const Key('drive_restore_setting'),
                onTap: () {
                  detectOnTap();
                  Get.toNamed(AppRoutes.restoreScreen);
                },
                icons: const AssetImage(CodeLockImages.restore),
                text: allLanguages!.restore,
                subtitle: "Restore previously backed up files",
                iconcolor: CodeLockColor.accentPurple,
              ),
            ],
          ),
          SettingsGroup(
            title: "On this device",
            children: [
              SettingButton(
                key: const Key('export_encrypted_backup_setting'),
                onTap: () => _openBackup(_exportBackup),
                iconData: Icons.file_upload_outlined,
                text: "Export Backup File",
                subtitle: "Save a .cdlk file, locked with your backup password",
                iconcolor: CodeLockColor.accentAmber,
              ),
              SettingButton(
                key: const Key('import_backup_setting'),
                onTap: () {
                  detectOnTap();
                  openModule(context, AppModule.restore,
                      onAllowed: () => OfflineBackupService.instance
                          .importBackup(context));
                },
                iconData: Icons.file_download_outlined,
                text: "Restore from Local File",
                subtitle: "Use a .cdlk or .zip backup file",
                iconcolor: CodeLockColor.accentCyan,
              ),
            ],
          ),
          SettingsGroup(
            title: "Backup password",
            children: [
              SettingButton(
                key: const Key('backup_password_setting'),
                onTap: _changeBackupPassword,
                iconData: Icons.password_rounded,
                text: "Backup Password",
                subtitle: "Choose or change the password for new backups",
                iconcolor: CodeLockColor.accentTeal,
              ),
            ],
          ),
          SettingsGroup(
            title: "Danger zone",
            children: [
              SettingButton(
                key: const Key('reset_data_setting'),
                onTap: _resetAllData,
                icons: const AssetImage(CodeLockImages.reset_data),
                text: allLanguages!.resetData,
                subtitle: "Delete everything. Asks for your passcode first.",
                iconcolor: CodeLockColor.accentRose,
              ),
            ],
          ),
        ],
      );
    });
  }
}
