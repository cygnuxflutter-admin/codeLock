import 'dart:io';
import 'dart:typed_data';

import 'package:code_lock/app_routes.dart';
import 'package:code_lock/backup/backup_password.dart';
import 'package:code_lock/backup/google_drive_back_up.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:code_lock/modules/setting_screen/sub_screen/backup_settings_screen.dart';
import 'package:code_lock/services/backup_test_service.dart';
import 'package:code_lock/widget/settings_group.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

import '../home_screen/home_screen_controller.dart' hide Status;

/// Opens a backup and counts its records. Nothing is restored.
class BackupTestScreen extends StatefulWidget {
  const BackupTestScreen({Key? key}) : super(key: key);

  @override
  State<BackupTestScreen> createState() => _BackupTestScreenState();
}

class _BackupTestScreenState extends State<BackupTestScreen> {
  bool _isDrive = true;
  bool _isTesting = false;

  /// Null when the user did not enter the backup password.
  Future<BackupTestResult?> _test(Uint8List bytes, Set<String> ids) async {
    if (!mounted) return null;
    final opened = await BackupPassword.open(context, bytes);
    return opened == null
        ? null
        : BackupTestService().test(opened, vaultTitleIds: ids);
  }

  Future<void> _run() async {
    detectOnTap();
    setState(() => _isTesting = true);
    String source = '';
    String? problem;
    BackupTestResult? result;
    try {
      final vault = Get.find<HomeScreenController>();
      await vault.getTitleData();
      final ids = vault.titles.map((t) => t.titleId ?? '').toSet()..remove('');
      if (_isDrive) {
        final folder = await getTemporaryDirectory();
        final copy = File('${folder.path}/drive_backup_test.zip');
        try {
          final file = await DriveBackUP().downloadLatestTo(copy.path);
          if (file == null) {
            problem = 'No backup was opened. Make a Google Drive backup '
                'first, or sign in to the account that has it.';
          } else {
            final date = file.modifiedTime?.toLocal();
            source = date == null
                ? 'Newest backup in Google Drive'
                : 'Drive backup from ${DateFormat('d MMM yyyy').format(date)}';
            result = await _test(await copy.readAsBytes(), ids);
          }
        } finally {
          if (copy.existsSync()) copy.deleteSync();
        }
      } else {
        final picked = await FilePicker.platform.pickFiles(type: FileType.any);
        final file = picked?.files.single;
        if (file?.path != null) {
          source = file!.name;
          result = await _test(await File(file.path!).readAsBytes(), ids);
          // Removes the copy the file picker made, not the user's file.
          await FilePicker.platform.clearTemporaryFiles();
        }
      }
    } catch (_) {
      problem = _isDrive
          ? 'Could not reach Google Drive. Check the internet and try again.'
          : 'Could not read that file. Try again.';
    }
    if (result != null) {
      await BackupTestService.remember(passed: !result.isDamaged);
    }
    if (!mounted) return;
    setState(() => _isTesting = false);
    if (problem != null) showSafetyMessage(context, problem);
    if (result == null) return;
    final finished = result;
    await Get.to(
        () => BackupTestResultScreen(result: finished, source: source));
    if (mounted) setState(() {});
  }

  Widget _source(bool isDrive, IconData icon, String title, String subtitle) =>
      SafetyRow(
        icon: icon,
        title: title,
        subtitle: subtitle,
        trailing: Icon(
          _isDrive == isDrive
              ? Icons.radio_button_checked_rounded
              : Icons.radio_button_off_rounded,
          semanticLabel: _isDrive == isDrive ? 'Selected' : null,
          color: _isDrive == isDrive
              ? CodeLockColor.accentVibrant
              : CodeLockColor.infoText,
        ),
        onTap: () {
          detectOnTap();
          setState(() => _isDrive = isDrive);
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
          _isTesting ? 'Testing your backup...' : 'Test my backup',
          key: const Key('backup_test_run'),
          onPressed: _isTesting ? null : _run,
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
