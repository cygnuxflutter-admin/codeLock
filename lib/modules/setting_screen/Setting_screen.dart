import 'package:code_lock/widget/code_lock_nav_bar.dart';
import 'package:code_lock/premium/premium_screen.dart';
import 'package:code_lock/premium/premium_service.dart';
import 'package:code_lock/premium/premium_store.dart';
import 'package:code_lock/widget/assistant_button.dart';
import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/models/get_database/get_description.dart';
import 'package:code_lock/models/get_database/get_titles.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/custom/image/code_lock_image.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:code_lock/services/security_service.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/analytics_service.dart';
import 'package:code_lock/services/biometric_service.dart';
import 'package:code_lock/services/shortcut_service.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:code_lock/widget/code_lock_settingbutton.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/modules/setting_screen/setting_screen_controller.dart';
import 'package:code_lock/modules/setting_screen/sub_screen/backup_settings_screen.dart';
import 'package:code_lock/widget/code_lock_native_ad.dart';
import 'package:code_lock/widget/password_generator_dialog.dart';
import 'package:code_lock/widget/code_lock_tost.dart';
import 'package:code_lock/widget/setting_focus.dart';
import 'package:code_lock/widget/settings_group.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:code_lock/modules/vault_assistant/assistant_agreement.dart';
import 'package:code_lock/services/vault_key_service.dart';
import 'package:code_lock/debug/sample_data.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class Settingscreen extends StatefulWidget {
  Settingscreen({Key? key}) : super(key: key);
  final SettingScreenController settingScreenController =
      Get.put(SettingScreenController());

  @override
  State<Settingscreen> createState() => _SettingscreenState();
}

class _SettingscreenState extends State<Settingscreen>
    with RefreshesAfterAssistant {
  final SingletonTimer time = SingletonTimer();
  BiometricAvailability? _biometricAvailability;
  bool _isTogglingBiometric = false;
  bool _isAutofillEnabled = false;
  final String? _focus = SettingFocus.requested;

  @override
  void initState() {
    super.initState();
    _loadBiometricAvailability();
    _loadAutofillStatus();
  }

  Future<void> _loadAutofillStatus() async {
    final supported = await ShortcutService.instance.isAutofillSupported();
    final enabled =
        supported ? await ShortcutService.instance.isAutofillEnabled() : false;
    if (!mounted) return;
    setState(() {
      _isAutofillEnabled = enabled;
    });
  }

  Future<void> _openAutofillSettings() async {
    detectOnTap();
    if (Get.isRegistered<AdService>()) {
      AdService.to.isIntentSuppressed = true;
    }
    final opened = await ShortcutService.instance.openAutofillSettings();
    if (!mounted) return;
    if (!opened) {
      CodeLockToast(
        context,
        text: "Autofill requires Android 8.0+ or device support",
      );
    }
    Future.delayed(const Duration(seconds: 2), () {
      if (Get.isRegistered<AdService>()) {
        AdService.to.isIntentSuppressed = false;
      }
      _loadAutofillStatus();
    });
  }

  Future<void> _loadBiometricAvailability() async {
    final availability =
        await BiometricService.instance.checkBiometricAvailability();
    if (!mounted) return;
    setState(() {
      _biometricAvailability = availability;
    });
  }

  String _biometricSubtitle() {
    final availability = _biometricAvailability;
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
    if (_isTogglingBiometric) return;
    detectOnTap();

    if (!enable) {
      await LocalData.setIsBiometric(false);
      AnalyticsService.instance.logCustomEvent(
        name: 'biometric_unlock_toggled',
        parameters: {'enabled': 0},
      );
      if (!mounted) return;
      setState(() {});
      CodeLockToast(context, text: "Biometric unlock disabled");
      return;
    }

    _isTogglingBiometric = true;
    try {
      final availability =
          await BiometricService.instance.checkBiometricAvailability();
      if (!mounted) return;
      setState(() {
        _biometricAvailability = availability;
      });

      final result = await BiometricService.instance.enableBiometricUnlock(
        reason: 'Verify your identity to enable biometric unlock',
        source: 'settings',
      );
      detectOnTap();
      if (!mounted) return;

      if (result.isSuccess) {
        setState(() {});
        CodeLockToast(context, text: "Biometric unlock enabled successfully");
        return;
      }

      final errorMsg = BiometricService.errorMessageFor(result.status);
      if (errorMsg != null) {
        CodeLockToast(context, text: errorMsg);
      }
    } finally {
      _isTogglingBiometric = false;
    }
  }

  Future<void> _toggleScreenSecurity(bool enable) async {
    detectOnTap();
    await SecurityService.instance.setSecureScreen(enable);
    if (mounted) setState(() {});
  }

  Future<void> _toggleAutoLockTimer(bool enable) async {
    await LocalData.setIsAutoLockEnabled(enable);
    if (enable) {
      detectOnTap();
      time.resetTimer((LocalData.getIsSec as num).toInt().clamp(10, 60));
    } else {
      time.stopTimer();
    }
    AnalyticsService.instance.logCustomEvent(
      name: 'auto_lock_timer_toggled',
      parameters: {'enabled': enable ? 1 : 0},
    );
    if (!mounted) return;
    setState(() {});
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

      AppDataBase appDataBase = AppDataBase();
      final results = await Future.wait([
        appDataBase.query(Tables.descriptions),
        appDataBase.query(Tables.titles),
      ]);
      List<DescriptionModel> list =
          results[0].map((e) => DescriptionModel.fromMap(e)).toList();
      List<TitleModel> titleList =
          results[1].map((e) => TitleModel.fromMap(e)).toList();

      if (mounted) Navigator.pop(context);

      final audit = VaultInsightsService.auditPasswords(
        descriptions: list,
        titles: titleList,
      );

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
              Text(
                "Security Health Audit",
                style: TextStyle(
                    color: CodeLockColor.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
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
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 8),
              Text(label,
                  style: TextStyle(color: CodeLockColor.white, fontSize: 14)),
            ],
          ),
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
    return SettingFocusScope(row: _focus, child: Obx(() {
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
                  onTap: () => _changeSampleData(SampleData.remove, 'removed'),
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
                onTap: () => _toggleBiometricUnlock(!LocalData.getIsBiometric),
                iconData: _biometricAvailability?.icon ??
                    Icons.fingerprint_rounded,
                text: "Biometric Unlock",
                subtitle: _biometricSubtitle(),
                badgeText: !LocalData.getIsBiometric &&
                        (_biometricAvailability?.isAvailable ?? false)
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
                onTap: () =>
                    _toggleScreenSecurity(!LocalData.getIsScreenSecurity),
                iconData: Icons.shield_outlined,
                text: "Screen Security",
                subtitle: "Block screenshots and recents preview",
                iconcolor: CodeLockColor.accentCyan,
                trailingWidget: Switch(
                  value: LocalData.getIsScreenSecurity,
                  activeThumbColor: CodeLockColor.accentVibrant,
                  onChanged: _toggleScreenSecurity,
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
                badgeText: _isAutofillEnabled ? "Active" : "Setup",
                badgeKey: const Key('autofill_service_badge'),
                badgeColor: _isAutofillEnabled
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
          LocalData.setAutoClearSec(val);
          setState(() {});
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
          onTap: () => _toggleAutoLockTimer(!isEnabled),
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
            onChanged: _toggleAutoLockTimer,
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
                          setState(() {
                            widget.settingScreenController.value = value;
                            LocalData.setIsSec(value);
                          });
                        },
                        onChangeStart: (_) => time.stopTimer(),
                        onChangeEnd: (double value) {
                          LocalData.setIsSec(value);
                          time.resetTimer(value.toInt());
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
