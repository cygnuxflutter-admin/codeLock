import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/safety/backup_test_screen.dart';
import 'package:code_lock/app/modules/safety/business_vault_screen.dart';
import 'package:code_lock/app/modules/safety/lost_phone_screen.dart';
import 'package:code_lock/app/modules/safety/number_change_screen.dart';
import 'package:code_lock/app/modules/safety/privacy_proof_screen.dart';
import 'package:code_lock/app/modules/safety/scam_guard.dart';
import 'package:code_lock/app/modules/safety/simple_mode.dart';
import 'package:code_lock/app/data/services/backup/backup_test_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_banner_ad.dart';
import 'package:code_lock/app/core/widgets/code_lock_nav_bar.dart';
import 'package:code_lock/app/core/widgets/code_lock_settingbutton.dart';
import 'package:code_lock/app/core/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:code_lock/app/modules/home/home_screen_controller.dart' hide Status;

/// The seven safety tools in one place. This menu shows a banner; the tools
/// themselves stay ad free.
class SafetyToolsScreen extends StatefulWidget {
  const SafetyToolsScreen({Key? key}) : super(key: key);

  @override
  State<SafetyToolsScreen> createState() => _SafetyToolsScreenState();
}

class _SafetyToolsScreenState extends State<SafetyToolsScreen> {
  @override
  void initState() {
    super.initState();
    if (!Get.isRegistered<HomeScreenController>()) {
      Get.put(HomeScreenController());
    }
  }

  Widget _tool(String key, IconData icon, Color color, String title,
      String subtitle, Widget Function() screen) {
    return SettingButton(
      key: Key(key),
      iconData: icon,
      iconcolor: color,
      text: title,
      subtitle: subtitle,
      onTap: () async {
        detectOnTap();
        await Get.to(screen);
        if (mounted) setState(() {});
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: 'Safety tools',
      tab: HomeTab.safety,
      onBack: () {
        detectOnTap();
        Navigator.maybePop(context);
      },
      bottomBar: const SafeArea(
        top: false,
        child: CodeLockBannerAd(screenName: 'safety_tools_screen'),
      ),
      children: [
        SettingsGroup(
          title: 'Be ready',
          children: [
            _tool(
                'tool_scam',
                Icons.phone_in_talk_outlined,
                CodeLockColor.accentRose,
                'Scam guard',
                'A pause before you copy a PIN',
                () => const ScamCheckScreen()),
            _tool(
                'tool_lost',
                Icons.phonelink_erase_rounded,
                CodeLockColor.accentAmber,
                'Lost phone plan',
                'Make it now, before you need it',
                () => const LostPhoneScreen()),
          ],
        ),
        SettingsGroup(
          title: 'Check your vault',
          children: [
            _tool(
                'tool_backup',
                Icons.settings_backup_restore_rounded,
                CodeLockColor.accentBlue,
                'Backup test',
                BackupTestService.lastTestLabel(),
                () => const BackupTestScreen()),
            _tool(
                'tool_number',
                Icons.sim_card_outlined,
                CodeLockColor.accentPurple,
                'Changing my number',
                'See which accounts use the old one',
                () => const NumberChangeScreen()),
            _tool(
                'tool_privacy',
                Icons.policy_outlined,
                CodeLockColor.accentVibrant,
                'Privacy proof',
                'When CodeLock used the internet',
                () => const PrivacyProofScreen()),
          ],
        ),
        SettingsGroup(
          title: 'Made for you',
          children: [
            _tool(
                'tool_business',
                Icons.storefront_outlined,
                CodeLockColor.accentCyan,
                'Business vault',
                'GST, licences and digital signature',
                () => const BusinessVaultScreen()),
            _tool(
                'tool_simple',
                Icons.text_increase_rounded,
                CodeLockColor.accentTeal,
                'Simple mode',
                'Big text, few buttons, easy words',
                () => const SimpleModeSetupScreen()),
          ],
        ),
      ],
    );
  }
}
