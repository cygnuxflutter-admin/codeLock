import 'package:code_lock/app/core/utils/owns_controller.dart';
import 'package:code_lock/app/modules/safety/backup_test_controller.dart';

import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/data/services/backup/backup_password.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/modules/settings/backup_settings_screen.dart';
import 'package:code_lock/app/data/services/backup/backup_test_service.dart';
import 'package:code_lock/app/core/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Opens a backup and counts its records. Nothing is restored.
class BackupTestScreen extends StatefulWidget {
  const BackupTestScreen({Key? key}) : super(key: key);

  @override
  State<BackupTestScreen> createState() => _BackupTestScreenState();
}

class _BackupTestScreenState extends State<BackupTestScreen>
    with OwnsController<BackupTestScreen, BackupTestController> {
  @override
  BackupTestController createController() => BackupTestController();

  Future<void> _run() async {
    detectOnTap();
    await controller.run(
        (bytes) async => mounted ? BackupPassword.open(context, bytes) : null);
    if (!mounted) return;
    final problem = controller.problem, result = controller.result;
    if (problem != null) showSafetyMessage(context, problem);
    if (result == null) return;
    await Get.to(() =>
        BackupTestResultScreen(result: result, source: controller.source));
    controller.update();
  }

  Widget _source(bool isDrive, IconData icon, String title, String subtitle) =>
      SafetyRow(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: Icon(
          controller.isDrive == isDrive
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_off_rounded,
          semanticLabel: controller.isDrive == isDrive ? 'Selected' : null,
          color: controller.isDrive == isDrive
              ? CodeLockColor.accentVibrant
              : CodeLockColor.infoText,
        ),
        onTap: () {
          detectOnTap();
          controller.choose(isDrive: isDrive);
        },
      );

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: 'Backup test',
      onBack: safetyBack,
      children: [
        SafetyHeading(
          BackupTestService.lastTestLabel(),
          text: '${BackupSettingsScreen.lastBackupLabel()}. A backup only '
              'helps if it opens. This test opens it and counts the records.',
        ),
        SettingsGroup(
          title: 'Choose a backup',
          children: [
            _source(true, Icons.cloud_outlined, 'Google Drive',
                'Your newest CodeLock backup. Needs internet.'),
            _source(false, Icons.insert_drive_file_outlined,
                'File on this phone', 'Pick a CodeLock backup file'),
          ],
        ),
        const SafetyNativeAd('backup_test_screen'),
        const SettingsGroup(
          title: 'What the test does',
          children: [
            SafetyRow(
                icon: Icons.folder_open_rounded,
                title: 'Opens the backup file'),
            SafetyRow(
                icon: Icons.fact_check_outlined,
                title: 'Reads every record and photo in it'),
            SafetyRow(
                icon: Icons.compare_arrows_rounded,
                title: 'Compares the count with your vault'),
          ],
        ),
        const SafetyNote('Your vault is not changed. Nothing is restored.'),
        SafetyButton(
          controller.isTesting ? 'Testing your backup...' : 'Test my backup',
          key: const Key('backup_test_run'),
          onPressed: controller.isTesting ? null : _run,
        ),
      ],
    );
  }
}

class BackupTestResultScreen extends StatelessWidget {
  const BackupTestResultScreen({
    Key? key,
    required this.result,
    required this.source,
  }) : super(key: key);

  final BackupTestResult result;
  final String source;

  static String _count(int count, String noun) =>
      '$count $noun${count == 1 ? '' : 's'}';

  void _openBackup() {
    detectOnTap();
    Get.back();
    Get.toNamed(AppRoutes.BackupSettingsScreen);
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: 'Test result',
      onBack: safetyBack,
      children: result.opens ? _opened() : _broken(),
    );
  }

  List<Widget> _opened() {
    final good = CodeLockColor.accentVibrant;
    final warn = CodeLockColor.accentAmber;
    final inVault = result.records - result.extraRecords;
    final total = inVault + result.missingRecords;
    return [
      SafetyHeading(
        result.isDamaged
            ? 'Your backup opens, but part of it is damaged'
            : 'Your backup opens',
        text: '$inVault of the ${_count(total, 'record')} in your vault '
            '${inVault == 1 ? 'is' : 'are'} in it.',
      ),
      SettingsGroup(
        children: [
          SafetyRow(
            icon: Icons.check_circle_rounded,
            iconColor: good,
            title: 'File opened',
            subtitle: source,
          ),
          SafetyRow(
            icon: result.damagedValues == 0
                ? Icons.check_circle_rounded
                : Icons.error_rounded,
            iconColor: result.damagedValues == 0 ? good : warn,
            title: '${_count(result.records, 'record')} read',
            subtitle: result.damagedValues == 0
                ? 'No damaged values'
                : '${_count(result.damagedValues, 'value')} could not be read',
          ),
          if (result.photos > 0)
            SafetyRow(
              icon: result.missingPhotos == 0
                  ? Icons.check_circle_rounded
                  : Icons.error_rounded,
              iconColor: result.missingPhotos == 0 ? good : warn,
              title: '${_count(result.photos, 'photo')} in these records',
              subtitle: result.missingPhotos == 0
                  ? 'All of them are in the backup'
                  : '${result.missingPhotos} not in the backup',
            ),
          if (result.missingRecords > 0)
            SafetyRow(
              icon: Icons.error_rounded,
              iconColor: warn,
              title: '${_count(result.missingRecords, 'record')} missing',
              subtitle: 'Not in this backup. A new backup will add '
                  '${result.missingRecords == 1 ? 'it' : 'them'}.',
            ),
          if (result.extraRecords > 0)
            SafetyRow(
              icon: Icons.info_rounded,
              iconColor: CodeLockColor.infoText,
              title: '${_count(result.extraRecords, 'record')} only in the '
                  'backup',
              subtitle: 'No longer in your vault',
            ),
        ],
      ),
      const SafetyNote(
        'Changes you made to a record after this backup are not counted here. '
        'Keep backup files private, as you would your passwords.',
      ),
      if (result.isDamaged || result.missingRecords > 0)
        SafetyButton('Make a new backup', onPressed: _openBackup),
      SafetyButton('Done',
          isPrimary: !result.isDamaged && result.missingRecords == 0,
          onPressed: safetyBack),
      if (!result.isDamaged) const SafetyNativeAd('backup_test_result_screen'),
    ];
  }

  List<Widget> _broken() => [
        const SafetyHeading(
          'This backup does not open',
          text: 'The file is damaged, incomplete or not a CodeLock backup, so '
              'it could not bring your records back.',
        ),
        const SafetyNote(
          'Your vault is fine. Your records are still on this phone.',
          icon: Icons.verified_user_outlined,
        ),
        const SettingsGroup(
          title: 'What to do',
          children: [
            SafetyRow(
                icon: Icons.looks_one_outlined, title: 'Make a new backup now'),
            SafetyRow(
                icon: Icons.looks_two_outlined, title: 'Test the new one'),
            SafetyRow(
                icon: Icons.looks_3_outlined,
                title: 'Then delete the damaged file'),
          ],
        ),
        SafetyButton('Make a new backup', onPressed: _openBackup),
        const SafetyButton('Test a different file',
            isPrimary: false, onPressed: safetyBack),
      ];
}
