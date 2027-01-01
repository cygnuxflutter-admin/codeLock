import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/values/code_lock_image.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/data/services/config/update_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_banner_ad.dart';
import 'package:code_lock/app/core/widgets/code_lock_force_update_dialog.dart';
import 'package:code_lock/app/core/widgets/code_lock_settingbutton.dart';
import 'package:code_lock/app/core/widgets/code_lock_message.dart';
import 'package:code_lock/app/core/widgets/first_time_guide.dart';
import 'package:code_lock/app/core/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Guides, legal information, updates and ad privacy choices.
class HelpAboutScreen extends StatefulWidget {
  const HelpAboutScreen({Key? key}) : super(key: key);

  @override
  State<HelpAboutScreen> createState() => _HelpAboutScreenState();
}

class _HelpAboutScreenState extends State<HelpAboutScreen> {
  String _appVersion = '';
  bool _isAdPrivacyRequired = false;

  @override
  void initState() {
    super.initState();
    _loadVersion();
    _loadAdPrivacyStatus();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (mounted) setState(() => _appVersion = info.version);
    } catch (e) {
      debugPrint("Error fetching package info: $e");
    }
  }

  Future<void> _loadAdPrivacyStatus() async {
    final required = await AdConsentService.instance.isPrivacyOptionsRequired();
    if (!mounted || !required) return;
    setState(() => _isAdPrivacyRequired = true);
  }

  Future<void> _checkForUpdate() async {
    detectOnTap();
    final details = await UpdateService.instance.checkForUpdate();
    if (!mounted) return;
    if (details.hasUpdate) {
      await CodeLockForceUpdateDialog.show(context, details: details);
    } else {
      showCodeLockToast(context, text: "App is up to date (v$_appVersion)");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      ThemeController.instance.themeVersion.value;
      return SettingsScaffold(
        title: "Help & About",
        onBack: () {
          detectOnTap();
          Get.back();
        },
        bottomBar: const SafeArea(
          top: false,
          child: CodeLockBannerAd(screenName: 'help_about_screen'),
        ),
        children: [
          SettingsGroup(
            title: "Help",
            children: [
              SettingButton(
                onTap: () {
                  detectOnTap();
                  Get.toNamed(AppRoutes.OnboardingScreen,
                      arguments: {'fromSettings': true});
                },
                iconData: Icons.auto_awesome_rounded,
                text: "App Tour & Features",
                iconcolor: CodeLockColor.accentVibrant,
              ),
              SettingButton(
                onTap: () {
                  detectOnTap();
                  HowItWorksSheet.show(
                    context,
                    onReplayTour: () {
                      LocalData.setIsHomeCoachDone(false);
                      LocalData.setIsQuickGuideDismissed(false);
                      Get.offAllNamed(AppRoutes.HomeScreen,
                          arguments: {'startTour': true});
                    },
                  );
                },
                iconData: Icons.help_outline_rounded,
                text: "Vault Quick Guide",
                iconcolor: CodeLockColor.accentSecondary,
              ),
            ],
          ),
          SettingsGroup(
            title: "About",
            children: [
              SettingButton(
                onTap: _checkForUpdate,
                iconData: Icons.system_update_rounded,
                text: "Check for Updates",
                subtitle:
                    _appVersion.isEmpty ? null : "Installed version $_appVersion",
                iconcolor: CodeLockColor.accentVibrant,
              ),
              SettingButton(
                key: const Key('policy_setting'),
                onTap: () {
                  detectOnTap();
                  Get.toNamed(AppRoutes.PolicyInfoScreen);
                },
                iconData: Icons.policy_outlined,
                text: "Privacy and Terms",
                subtitle: "What stays on your phone and what does not",
                iconcolor: CodeLockColor.accentVibrant,
              ),
              SettingButton(
                onTap: () {
                  detectOnTap();
                  Get.toNamed(AppRoutes.DisclaimerScreen);
                },
                icons: const AssetImage(CodeLockImages.disclaimer),
                text: allLanguages!.desclaimer,
                iconcolor: CodeLockColor.gray,
              ),
              if (_isAdPrivacyRequired)
                SettingButton(
                  onTap: () {
                    detectOnTap();
                    AdConsentService.instance.showPrivacyOptions();
                  },
                  iconData: Icons.privacy_tip_outlined,
                  text: "Ad Privacy Choices",
                  subtitle: "Review or change your ad consent",
                  iconcolor: CodeLockColor.accentSecondary,
                ),
            ],
          ),
        ],
      );
    });
  }
}
