import 'package:code_lock/app/core/utils/owns_controller.dart';
import 'package:code_lock/app/modules/settings/security_settings_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_nav_bar.dart';
import 'package:code_lock/app/modules/premium/premium_screen.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/premium/premium_store.dart';
import 'package:code_lock/app/core/widgets/assistant_button.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/values/code_lock_image.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_settingbutton.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/settings/backup_settings_screen.dart';
import 'package:code_lock/app/core/widgets/code_lock_native_ad.dart';
import 'package:code_lock/app/core/widgets/password_generator_dialog.dart';
import 'package:code_lock/app/core/widgets/code_lock_message.dart';
import 'package:code_lock/app/core/widgets/setting_focus.dart';
import 'package:code_lock/app/core/widgets/settings_group.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/modules/assistant/assistant_agreement.dart';
import 'package:code_lock/app/data/services/security/vault_key_service.dart';
import 'package:code_lock/app/data/debug/sample_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class Settingscreen extends StatefulWidget {
  const Settingscreen({Key? key}) : super(key: key);

  @override
  State<Settingscreen> createState() => _SettingscreenState();
}

class _SettingscreenState extends State<Settingscreen>
    with
        RefreshesAfterAssistant,
        OwnsController<Settingscreen, SecuritySettingsController> {
  @override
  SecuritySettingsController createController() => SecuritySettingsController();

  final String? _focus = SettingFocus.requested;

  Future<void> _openAutofillSettings() async {
    detectOnTap();
    if (await controller.openAutofillSettings() || !mounted) return;
    showCodeLockToast(
      context,
      text: "Autofill requires Android 8.0+ or device support",
    );
  }

  String _biometricSubtitle() {
    final availability = controller.biometrics;
    if (availability == null) {
      return LocalData.getIsBiometric
          ? "Enabled • Unlock vault with biometrics"
          : "Unlock vault using fingerprint or face unlock";
    }
    if (!availability.hasHardware && !availability.isDeviceSupported) {
      return "Biometric hardware not available on this device";
    }
    if (!availability.isEnrolled) {
      return "Add fingerprint or face unlock in device settings";
    }
    final label = availability.label;
    if (availability.faceNotOffered) {
      return "${LocalData.getIsBiometric ? 'Enabled • ' : ''}$label only. "
          "Face Unlock is not set up, or your phone does not offer it to apps.";
    }
    final text = LocalData.getIsBiometric
        ? "Enabled • Unlock vault with $label"
        : "Unlock vault using $label";
    // "Biometrics" is a phone that does not say which kind, so it may be face.
    return availability.offersFace || availability.label == 'Biometrics'
        ? "$text. Face unlock can be easier to fool than your passcode."
        : text;
  }

  Future<void> _toggleBiometricUnlock(bool enable) async {
    final message =
        await controller.setBiometricUnlock(enable, isStillOpen: () => mounted);
    if (message != null && mounted) showCodeLockToast(context, text: message);
  }

  Future<void> _runSecurityAudit() async {
    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Center(
          child: CircularProgressIndicator(color: CodeLockColor.accentVibrant),
        ),
      );

      final audit = await controller.auditPasswords();
      if (mounted) Navigator.pop(context);

      if (!mounted) return;
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: CodeLockColor.cardGradientStart,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(color: CodeLockColor.glassBorder, width: 1.2),
          ),
          title: Row(
            children: [
              Icon(Icons.health_and_safety_rounded,
                  color: CodeLockColor.accentVibrant, size: 26),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Security Health Audit",
                  style: TextStyle(
                      color: CodeLockColor.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    audit.total == 0
                        ? "No saved passwords found in your vault to audit."
                        : "Audit Summary (${audit.total} password${audit.total == 1 ? '' : 's'} analyzed):",
                    style: TextStyle(
                        color: CodeLockColor.white.withValues(alpha: 0.8),
                        fontSize: 14),
                  ),
                  const SizedBox(height: 16),
                  _buildAuditRow("Strong Passwords", "${audit.strongCount}",
                      const Color(0xFF10B981), Icons.check_circle_rounded),
                  _buildAuditRow("Fair Passwords", "${audit.fairCount}",
                      const Color(0xFFEAB308), Icons.info_rounded),
                  _buildAuditRow("Weak Passwords", "${audit.weakCount}",
                      const Color(0xFFEF4444), Icons.warning_rounded),
                  _buildAuditRow("Reused Passwords", "${audit.duplicateCount}",
                      const Color(0xFFF97316), Icons.repeat_rounded),
                  if (audit.issues.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Divider(color: CodeLockColor.glassBorder),
                    const SizedBox(height: 10),
                    Text(
                      "TAP TO FIX (${audit.issues.length})",
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.9,
                        color: CodeLockColor.accentAmber,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...audit.issues.map(
                      (issue) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: InkWell(
                          onTap: () async {
                            Navigator.pop(ctx);
                            await Get.toNamed(
                              AppRoutes.DescriptionScreen,
                              arguments: {
                                'titleId': issue.titleId,
                                'titleName': issue.titleName,
                                'isEditMode': true,
                              },
                            );
                            if (Get.isRegistered<HomeScreenController>()) {
                              final homeCtrl = Get.find<HomeScreenController>();
                              await homeCtrl.getTitleData();
                            }
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 10),
                            decoration: BoxDecoration(
                              color: CodeLockColor.glassBg,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: (issue.isWeak
                                        ? const Color(0xFFEF4444)
                                        : const Color(0xFFF97316))
                                    .withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        issue.titleName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: CodeLockColor.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 13.5,
                                        ),
                                      ),
                                      Text(
                                        '${issue.fieldName} • ${issue.isWeak ? issue.strengthLabel : 'Reused'}',
                                        style: TextStyle(
                                          color: issue.isWeak
                                              ? const Color(0xFFEF4444)
                                              : const Color(0xFFF97316),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: CodeLockColor.accentVibrant
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    "Fix",
                                    style: TextStyle(
                                      color: CodeLockColor.accentVibrant,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text("Close",
                  style: TextStyle(
                      color: CodeLockColor.accentVibrant,
                      fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      );
    } catch (e) {
      if (mounted && Navigator.canPop(context)) Navigator.pop(context);
    }
  }

  Widget _buildAuditRow(
      String label, String value, Color color, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label,
                style: TextStyle(color: CodeLockColor.white, fontSize: 14)),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: color.withOpacity(0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              value,
              style: TextStyle(
                  color: color, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _changeSampleData(
      Future<int> Function() change, String done) async {
    detectOnTap();
    String message;
    try {
      message = '${await change()} sample records $done.';
    } catch (e) {
      message = 'Sample data could not be changed: $e';
    }
    debugPrint('[SampleData] $message');
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final ThemeController themeController = ThemeController.instance;
    return SettingFocusScope(
        row: _focus,
        child: Obx(() {
          themeController.themeVersion.value;
          return SettingsScaffold(
            title: "Settings",
            tab: HomeTab.settings,
            onBack: () {
              detectOnTap();
              Navigator.maybePop(context);
            },
            children: [
              if (PremiumService.isShown)
                SettingsGroup(
                  children: [
                    SettingButton(
                      key: const Key('premium_setting'),
                      onTap: () async {
                        detectOnTap();
                        await PremiumScreen.open();
                        if (mounted) setState(() {});
                      },
                      iconData: Icons.workspace_premium_outlined,
                      text: "Premium",
                      subtitle: PremiumService.instance.isActive.value
                          ? "Active. No ads, no limits."
                          : "No ads, no limits.",
                      iconcolor: CodeLockColor.accentAmber,
                    ),
                  ],
                ),
              if (kDebugMode)
                SettingsGroup(
                  title: "Test build only",
                  children: [
                    SettingButton(
                      key: const Key('add_sample_data'),
                      onTap: () => _changeSampleData(SampleData.add, 'added'),
                      iconData: Icons.science_outlined,
                      text: "Add sample data",
                      subtitle: "14 made-up records. Yours stay as they are.",
                      iconcolor: CodeLockColor.accentAmber,
                    ),
                    SettingButton(
                      key: const Key('remove_sample_data'),
                      onTap: () =>
                          _changeSampleData(SampleData.remove, 'removed'),
                      iconData: Icons.delete_sweep_outlined,
                      text: "Remove sample data",
                      subtitle: "Only the made-up records",
                      iconcolor: CodeLockColor.accentRose,
                    ),
                    if (PremiumService.instance.isTestStore &&
                        PremiumService.instance.isActive.value)
                      SettingButton(
                        key: const Key('undo_test_purchase'),
                        onTap: () async {
                          detectOnTap();
                          await TestStore.forget();
                          await PremiumService.instance.restore();
                          if (mounted) setState(() {});
                        },
                        iconData: Icons.undo_rounded,
                        text: "Undo test purchase",
                        subtitle: "Be a free user again",
                        iconcolor: CodeLockColor.accentRose,
                      ),
                  ],
                ),
              _buildProtectionStatus(),
              SettingsGroup(
                title: "Security",
                children: [
                  SettingButton(
                    key: const Key('change_passcode_setting'),
                    onTap: () {
                      detectOnTap();
                      Get.toNamed(AppRoutes.ChangeCodeLockScreen);
                    },
                    icons: const AssetImage(CodeLockImages.change_codelock),
                    text: allLanguages!.changeCodelock,
                    iconcolor: CodeLockColor.accentVibrant,
                  ),
                  SettingButton(
                    key: const Key('biometric_unlock_setting'),
                    onTap: () =>
                        _toggleBiometricUnlock(!LocalData.getIsBiometric),
                    iconData: controller.biometrics?.icon ??
                        Icons.fingerprint_rounded,
                    text: "Biometric Unlock",
                    subtitle: _biometricSubtitle(),
                    badgeText: !LocalData.getIsBiometric &&
                            (controller.biometrics?.isAvailable ?? false)
                        ? "Recommended"
                        : null,
                    badgeColor: CodeLockColor.accentAmber,
                    iconcolor: CodeLockColor.accentVibrant,
                    trailingWidget: Switch(
                      key: const Key('biometric_unlock_switch'),
                      value: LocalData.getIsBiometric,
                      activeThumbColor: CodeLockColor.accentVibrant,
                      onChanged: _toggleBiometricUnlock,
                    ),
                  ),
                  SettingButton(
                    key: const Key('screen_security_setting'),
                    onTap: () => controller
                        .setScreenSecurity(!LocalData.getIsScreenSecurity),
                    iconData: Icons.shield_outlined,
                    text: "Screen Security",
                    subtitle: "Block screenshots and recents preview",
                    iconcolor: CodeLockColor.accentCyan,
                    trailingWidget: Switch(
                      value: LocalData.getIsScreenSecurity,
                      activeThumbColor: CodeLockColor.accentVibrant,
                      onChanged: controller.setScreenSecurity,
                    ),
                  ),
                  _buildAutoLockRow(),
                  SettingButton(
                    key: const Key('auto_clear_clipboard_setting'),
                    onTap: null,
                    iconData: Icons.content_paste_go_rounded,
                    text: "Auto-Clear Clipboard",
                    iconcolor: CodeLockColor.accentVibrant,
                    trailingWidget: _buildClipboardDropdown(),
                  ),
                  SettingButton(
                    key: const Key('autofill_service_setting'),
                    onTap: _openAutofillSettings,
                    iconData: Icons.auto_fix_high_rounded,
                    text: "Autofill in Chrome & Apps",
                    badgeText:
                        controller.isAutofillEnabled ? "Active" : "Setup",
                    badgeKey: const Key('autofill_service_badge'),
                    badgeColor: controller.isAutofillEnabled
                        ? CodeLockColor.accentVibrant
                        : CodeLockColor.accentCyan,
                    iconcolor: CodeLockColor.accentCyan,
                  ),
                ],
              ),
              SettingsGroup(
                title: "Vault",
                children: [
                  SettingButton(
                    key: const Key('vault_assistant_setting'),
                    onTap: () async {
                      detectOnTap();
                      await Get.toNamed(AppRoutes.VaultAssistantScreen);
                      if (mounted) setState(() {});
                    },
                    iconData: Icons.chat_bubble_outline_rounded,
                    text: "Vault Assistant",
                    iconcolor: CodeLockColor.accentVibrant,
                    trailingWidget: Switch(
                      key: const Key('vault_assistant_switch'),
                      value: AssistantAgreement.isAllowed,
                      activeThumbColor: CodeLockColor.accentVibrant,
                      onChanged: (isOn) async {
                        detectOnTap();
                        // Turning it on shows what the user agrees to.
                        isOn
                            ? await Get.toNamed(AppRoutes.VaultAssistantScreen)
                            : await AssistantAgreement.set(false);
                        if (mounted) setState(() {});
                      },
                    ),
                  ),
                  SettingButton(
                    key: const Key('backup_data_setting'),
                    onTap: () async {
                      detectOnTap();
                      await Get.toNamed(AppRoutes.BackupSettingsScreen);
                      if (mounted) setState(() {});
                    },
                    icons: const AssetImage(CodeLockImages.backup),
                    text: "Backup & Data",
                    subtitle: BackupSettingsScreen.lastBackupLabel(),
                    iconcolor: CodeLockColor.accentBlue,
                  ),
                  SettingButton(
                    onTap: () {
                      detectOnTap();
                      PasswordGeneratorSheet.show(context);
                    },
                    iconData: Icons.vpn_key_rounded,
                    text: "Password Generator",
                    iconcolor: CodeLockColor.accentVibrant,
                  ),
                  SettingButton(
                    key: const Key('password_audit_setting'),
                    onTap: () {
                      detectOnTap();
                      _runSecurityAudit();
                    },
                    iconData: Icons.health_and_safety_rounded,
                    text: "Password Security Audit",
                    iconcolor: CodeLockColor.accentVibrant,
                  ),
                ],
              ),
              // Between the groups, where more people see it than at the end. Clear
              // of the rows, so a tap meant for one cannot land on the ad.
              const CodeLockNativeAd(
                screenName: 'setting_screen',
                layoutType: NativeLayout.compact,
                margin: EdgeInsets.only(top: 24, bottom: 8),
              ),
              SettingsGroup(
                title: "App",
                children: [
                  SettingButton(
                    onTap: () async {
                      detectOnTap();
                      await Get.toNamed(AppRoutes.ThemeScreen);
                      if (mounted) setState(() {});
                    },
                    iconData: Icons.palette_outlined,
                    text: "Appearance & Theme",
                    iconcolor: CodeLockColor.accentVibrant,
                  ),
                  SettingButton(
                    onTap: () {
                      detectOnTap();
                      Get.toNamed(AppRoutes.LanguageScreen);
                    },
                    icons: const AssetImage(CodeLockImages.change_language),
                    text: allLanguages!.changeLanguage,
                    iconcolor: CodeLockColor.accentSecondary,
                  ),
                  SettingButton(
                    key: const Key('help_about_setting'),
                    onTap: () {
                      detectOnTap();
                      Get.toNamed(AppRoutes.HelpAboutScreen);
                    },
                    iconData: Icons.help_outline_rounded,
                    text: "Help & About",
                    iconcolor: CodeLockColor.accentSecondary,
                  ),
                ],
              ),
            ],
          );
        }));
  }

  Widget _buildProtectionStatus() {
    if (VaultKeyService.usesSharedKey) return const SharedKeyNote();
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: CodeLockColor.accentVibrant.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.shield_rounded,
              color: CodeLockColor.accentVibrant, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Saved values are encrypted on this device",
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: CodeLockColor.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildClipboardDropdown() {
    return DropdownButtonHideUnderline(
      child: DropdownButton<int>(
        value: LocalData.getAutoClearSec,
        dropdownColor: CodeLockColor.cardGradientStart,
        borderRadius: BorderRadius.circular(14),
        icon: Icon(Icons.arrow_drop_down_rounded,
            color: CodeLockColor.accentVibrant, size: 22),
        isDense: true,
        style: TextStyle(
          color: CodeLockColor.white,
          fontSize: 14,
          fontWeight: FontWeight.w600,
        ),
        items: [
          for (final seconds in const [15, 30, 60])
            DropdownMenuItem(value: seconds, child: Text("${seconds}s")),
        ],
        onChanged: (val) {
          if (val == null) return;
          detectOnTap();
          controller.setClipboardSeconds(val);
        },
      ),
    );
  }

  Widget _buildAutoLockRow() {
    final bool isEnabled = LocalData.getIsAutoLockEnabled;
    final double interval =
        (LocalData.getIsSec as num).toDouble().clamp(10.0, 60.0);

    return Column(
      children: [
        SettingButton(
          key: const Key('auto_lock_timer_setting'),
          onTap: () => controller.setAutoLock(!isEnabled),
          iconData: isEnabled ? Icons.timer_outlined : Icons.timer_off_outlined,
          text: allLanguages?.applicationLockInterval ??
              "Application Lock Interval",
          subtitle: isEnabled
              ? "Lock app after ${interval.toInt()}s of inactivity"
              : "Timer off • Locks on background or close",
          iconcolor:
              isEnabled ? CodeLockColor.accentSecondary : CodeLockColor.gray,
          trailingWidget: Switch(
            key: const Key('auto_lock_timer_switch'),
            value: isEnabled,
            activeThumbColor: CodeLockColor.accentVibrant,
            onChanged: controller.setAutoLock,
          ),
        ),
        if (isEnabled)
          Padding(
            padding: const EdgeInsets.fromLTRB(50, 0, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: CodeLockColor.accentVibrant,
                      inactiveTrackColor:
                          CodeLockColor.white.withValues(alpha: 0.1),
                      thumbColor: CodeLockColor.accentVibrant,
                      overlayColor:
                          CodeLockColor.accentVibrant.withValues(alpha: 0.2),
                      trackHeight: 4,
                    ),
                    child: SizedBox(
                      height: 40,
                      child: Slider(
                        key: const Key('auto_lock_interval_slider'),
                        value: interval,
                        min: 10,
                        max: 60,
                        semanticFormatterCallback: (value) =>
                            '${value.round()} seconds',
                        onChanged: (double value) {
                          controller.setAutoLockSeconds(value);
                        },
                        onChangeStart: (_) => controller.pauseAutoLock(),
                        onChangeEnd: (double value) {
                          controller.restartAutoLock(value);
                        },
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  key: const Key('auto_lock_interval_badge'),
                  width: 36,
                  child: Text(
                    '${interval.toInt()}s',
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: CodeLockColor.accentVibrant,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
