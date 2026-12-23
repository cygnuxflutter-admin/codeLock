import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/backup/clear_appdirectory.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/models/get_database/get_description.dart';
import 'package:code_lock/models/get_database/get_titles.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/custom/image/code_lock_image.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/services/offline_backup_service.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:code_lock/services/security_service.dart';
import 'package:code_lock/services/ad_consent_service.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/analytics_service.dart';
import 'package:code_lock/services/biometric_service.dart';
import 'package:code_lock/services/shortcut_service.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:code_lock/widget/code_lock_settingbutton.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/modules/setting_screen/setting_screen_controller.dart';
import 'package:code_lock/widget/code_lock_alertdialogbox.dart';
import 'package:code_lock/widget/code_lock_native_ad.dart';
import 'package:code_lock/widget/password_generator_dialog.dart';
import 'package:code_lock/widget/code_lock_force_update_dialog.dart';
import 'package:code_lock/widget/code_lock_tost.dart';
import 'package:code_lock/widget/first_time_guide.dart';
import 'package:code_lock/services/update_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:package_info_plus/package_info_plus.dart';

class Settingscreen extends StatefulWidget {
  Settingscreen({Key? key}) : super(key: key);
  final SettingScreenController settingScreenController =
      Get.put(SettingScreenController());

  @override
  State<Settingscreen> createState() => _SettingscreenState();
}

class _SettingscreenState extends State<Settingscreen> {
  final SingletonTimer time = SingletonTimer();
  String appVersion = '1.0.0';
  BiometricAvailability? _biometricAvailability;
  bool _isTogglingBiometric = false;
  bool _isAutofillSupported = false;
  bool _isAutofillEnabled = false;
  bool _isAdPrivacyRequired = false;

  @override
  void initState() {
    super.initState();
    _initPackageInfo();
    _loadBiometricAvailability();
    _loadAutofillStatus();
    _loadAdPrivacyStatus();
  }

  Future<void> _loadAdPrivacyStatus() async {
    final required = await AdConsentService.instance.isPrivacyOptionsRequired();
    if (!mounted || !required) return;
    setState(() => _isAdPrivacyRequired = true);
  }

  Future<void> _loadAutofillStatus() async {
    final supported = await ShortcutService.instance.isAutofillSupported();
    final enabled =
        supported ? await ShortcutService.instance.isAutofillEnabled() : false;
    if (!mounted) return;
    setState(() {
      _isAutofillSupported = supported;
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
    return LocalData.getIsBiometric
        ? "Enabled • Unlock vault with $label"
        : "Unlock vault using $label";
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

  Future<void> _initPackageInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      setState(() {
        appVersion = info.version;
      });
    } catch (e) {
      debugPrint("Error fetching package info: $e");
    }
  }

  Future<void> _checkUpdateManually() async {
    detectOnTap();
    final updateDetails = await UpdateService.instance.checkForUpdate();
    if (!mounted) return;
    if (updateDetails.hasUpdate) {
      await CodeLockForceUpdateDialog.show(context, details: updateDetails);
    } else {
      CodeLockToast(
        context,
        text: "App is up to date (v$appVersion)",
      );
    }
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

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 20, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: CodeLockColor.white),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeController themeController = ThemeController.instance;
    return Obx(() {
      themeController.themeVersion.value;
      return Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          elevation: 0,
          backgroundColor: Colors.transparent,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: Center(
              child: InkWell(
                onTap: () {
                  detectOnTap();
                  Get.back();
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: CodeLockColor.glassBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: CodeLockColor.glassBorder,
                      width: 1.2,
                    ),
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    semanticLabel: 'Back',
                    size: 18,
                    color: CodeLockColor.white,
                  ),
                ),
              ),
            ),
          ),
          centerTitle: true,
          title: Text(
            "Settings",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: CodeLockColor.white,
              letterSpacing: 0.5,
            ),
          ),
        ),
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                CodeLockColor.bgGradientStart,
                CodeLockColor.bgGradientEnd,
              ],
            ),
          ),
          child: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(
                  left: 20, right: 20, top: 10, bottom: 40),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Security Status Banner
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              CodeLockColor.accentVibrant.withOpacity(0.14),
                              CodeLockColor.accentGradientEnd.withOpacity(0.06),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color:
                                CodeLockColor.accentVibrant.withOpacity(0.28),
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: CodeLockColor.accentVibrant
                                    .withOpacity(0.2),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.shield_rounded,
                                color: CodeLockColor.accentVibrant,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Vault protection is on",
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                      color: CodeLockColor.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    "Your records are encrypted on this device",
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: CodeLockColor.accentVibrant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),

                      _buildSectionTitle("Security & Access"),

                      SettingButton(
                        onTap: () {
                          detectOnTap();
                          Get.toNamed(AppRoutes.ChangeCodeLockScreen);
                        },
                        icons: const AssetImage(CodeLockImages.change_codelock),
                        text: allLanguages!.changeCodelock,
                        subtitle: "Update your master password or passcode",
                        iconcolor: CodeLockColor.accentVibrant,
                        iconsize: 24,
                      ),

                      SettingButton(
                        key: const Key('biometric_unlock_setting'),
                        onTap: () =>
                            _toggleBiometricUnlock(!LocalData.getIsBiometric),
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
                        iconsize: 24,
                        trailingWidget: Switch(
                          key: const Key('biometric_unlock_switch'),
                          value: LocalData.getIsBiometric,
                          activeThumbColor: CodeLockColor.accentVibrant,
                          onChanged: _toggleBiometricUnlock,
                        ),
                      ),

                      SettingButton(
                        onTap: () async {
                          detectOnTap();
                          bool current = LocalData.getIsScreenSecurity;
                          await SecurityService.instance
                              .setSecureScreen(!current);
                          setState(() {});
                        },
                        iconData: Icons.shield_outlined,
                        text: "Screen Security",
                        subtitle:
                            "Block screenshots and hide app preview in recents",
                        iconcolor: CodeLockColor.accentCyan,
                        iconsize: 24,
                        trailingWidget: Switch(
                          value: LocalData.getIsScreenSecurity,
                          activeColor: CodeLockColor.accentVibrant,
                          onChanged: (val) async {
                            detectOnTap();
                            await SecurityService.instance.setSecureScreen(val);
                            setState(() {});
                          },
                        ),
                      ),

                      SettingButton(
                        key: const Key('autofill_service_setting'),
                        onTap: _openAutofillSettings,
                        iconData: Icons.auto_fix_high_rounded,
                        text: "Autofill in Chrome & Apps",
                        subtitle: _isAutofillEnabled
                            ? "Enabled • Autofill & save passwords automatically"
                            : (_isAutofillSupported
                                ? "Tap to set CodeLock as Android Autofill service"
                                : "Autofill & save passwords in Chrome and apps"),
                        badgeText: _isAutofillEnabled ? "Active" : "Setup",
                        badgeKey: const Key('autofill_service_badge'),
                        badgeColor: _isAutofillEnabled
                            ? CodeLockColor.accentVibrant
                            : CodeLockColor.accentCyan,
                        iconcolor: CodeLockColor.accentCyan,
                        iconsize: 24,
                      ),

                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6.0),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                CodeLockColor.cardGradientStart,
                                CodeLockColor.cardGradientEnd,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: CodeLockColor.glassBorder,
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: CodeLockColor.accentVibrant
                                      .withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: CodeLockColor.accentVibrant
                                        .withOpacity(0.25),
                                    width: 1,
                                  ),
                                ),
                                child: Icon(
                                  Icons.content_paste_go_rounded,
                                  size: 22,
                                  color: CodeLockColor.accentVibrant,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "Auto-Clear Clipboard",
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: CodeLockColor.white,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "Clear copied passwords after interval",
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: CodeLockColor.white
                                            .withOpacity(0.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 2),
                                decoration: BoxDecoration(
                                  color: CodeLockColor.accentVibrant
                                      .withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: CodeLockColor.accentVibrant
                                        .withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<int>(
                                    value: LocalData.getAutoClearSec,
                                    dropdownColor: CodeLockColor.isDark
                                        ? const Color(0xFF1A233A)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                    icon: Icon(Icons.arrow_drop_down_rounded,
                                        color: CodeLockColor.accentVibrant,
                                        size: 22),
                                    isDense: true,
                                    items: [
                                      DropdownMenuItem(
                                        value: 15,
                                        child: Text(
                                          "15s",
                                          style: TextStyle(
                                            color: CodeLockColor.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      DropdownMenuItem(
                                        value: 30,
                                        child: Text(
                                          "30s",
                                          style: TextStyle(
                                            color: CodeLockColor.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      DropdownMenuItem(
                                        value: 60,
                                        child: Text(
                                          "60s",
                                          style: TextStyle(
                                            color: CodeLockColor.white,
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                    selectedItemBuilder:
                                        (BuildContext context) {
                                      return [15, 30, 60].map((int val) {
                                        return Align(
                                          alignment: Alignment.centerLeft,
                                          child: Text(
                                            "${val}s",
                                            style: TextStyle(
                                              color:
                                                  CodeLockColor.accentVibrant,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        );
                                      }).toList();
                                    },
                                    onChanged: (val) {
                                      if (val != null) {
                                        LocalData.setAutoClearSec(val);
                                        setState(() {});
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      Builder(
                        builder: (context) {
                          final bool isAutoLockEnabled =
                              LocalData.getIsAutoLockEnabled;
                          final double currentInterval =
                              (LocalData.getIsSec as num)
                                  .toDouble()
                                  .clamp(10.0, 60.0);

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6.0),
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                      colors: [
                                        CodeLockColor.cardGradientStart,
                                        CodeLockColor.cardGradientEnd,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: CodeLockColor.glassBorder,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      InkWell(
                                        onTap: () => _toggleAutoLockTimer(
                                            !isAutoLockEnabled),
                                        borderRadius: BorderRadius.circular(12),
                                        child: Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.all(10),
                                              decoration: BoxDecoration(
                                                color: (isAutoLockEnabled
                                                        ? CodeLockColor
                                                            .accentSecondary
                                                        : CodeLockColor.gray)
                                                    .withValues(alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                border: Border.all(
                                                  color: (isAutoLockEnabled
                                                          ? CodeLockColor
                                                              .accentSecondary
                                                          : CodeLockColor.gray)
                                                      .withValues(alpha: 0.25),
                                                  width: 1,
                                                ),
                                              ),
                                              child: Icon(
                                                isAutoLockEnabled
                                                    ? Icons.timer_outlined
                                                    : Icons.timer_off_outlined,
                                                size: 22,
                                                color: isAutoLockEnabled
                                                    ? CodeLockColor
                                                        .accentSecondary
                                                    : CodeLockColor.gray,
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    allLanguages
                                                            ?.applicationLockInterval ??
                                                        "Application Lock Interval",
                                                    style: TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      color:
                                                          CodeLockColor.white,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    isAutoLockEnabled
                                                        ? "Lock app after ${currentInterval.toInt()}s of inactivity"
                                                        : "Timer off • Locks on background or close",
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: CodeLockColor.white
                                                          .withValues(
                                                              alpha: 0.55),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Switch(
                                              key: const Key(
                                                  'auto_lock_timer_switch'),
                                              value: isAutoLockEnabled,
                                              activeThumbColor:
                                                  CodeLockColor.accentVibrant,
                                              onChanged: _toggleAutoLockTimer,
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isAutoLockEnabled) ...[
                                        const SizedBox(height: 14),
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                "Inactivity timeout",
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w600,
                                                  color: CodeLockColor.infoText,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Container(
                                              key: const Key(
                                                  'auto_lock_interval_badge'),
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                color: CodeLockColor
                                                    .accentVibrant
                                                    .withValues(alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Text(
                                                '${currentInterval.toInt()}s',
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.w700,
                                                  color: CodeLockColor
                                                      .accentVibrant,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 4),
                                        SliderTheme(
                                          data:
                                              SliderTheme.of(context).copyWith(
                                            activeTrackColor:
                                                CodeLockColor.accentVibrant,
                                            inactiveTrackColor: CodeLockColor
                                                .white
                                                .withValues(alpha: 0.1),
                                            thumbColor:
                                                CodeLockColor.accentVibrant,
                                            overlayColor: CodeLockColor
                                                .accentVibrant
                                                .withValues(alpha: 0.2),
                                            trackHeight: 4,
                                          ),
                                          child: Slider(
                                            key: const Key(
                                                'auto_lock_interval_slider'),
                                            value: currentInterval,
                                            min: 10,
                                            max: 60,
                                            label: widget
                                                .settingScreenController.value
                                                .round()
                                                .toString(),
                                            onChanged: (double value) {
                                              setState(() {
                                                widget.settingScreenController
                                                    .value = value;
                                                LocalData.setIsSec(value);
                                              });
                                            },
                                            onChangeStart: (double value) {
                                              time.stopTimer();
                                            },
                                            onChangeEnd: (double value) {
                                              LocalData.setIsSec(value);
                                              time.resetTimer(value.toInt());
                                            },
                                          ),
                                        ),
                                      ] else ...[
                                        const SizedBox(height: 12),
                                        Container(
                                          key: const Key(
                                              'auto_lock_bg_only_notice'),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 10),
                                          decoration: BoxDecoration(
                                            color: CodeLockColor.accentVibrant
                                                .withValues(alpha: 0.08),
                                            borderRadius:
                                                BorderRadius.circular(12),
                                            border: Border.all(
                                              color: CodeLockColor.accentVibrant
                                                  .withValues(alpha: 0.25),
                                            ),
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Icon(
                                                Icons.phonelink_lock_rounded,
                                                size: 18,
                                                color:
                                                    CodeLockColor.accentVibrant,
                                              ),
                                              const SizedBox(width: 9),
                                              Expanded(
                                                child: Text(
                                                  "Stays unlocked while you use the app. Automatically locks when moved to background or closed.",
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    height: 1.35,
                                                    fontWeight: FontWeight.w500,
                                                    color:
                                                        CodeLockColor.infoText,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),

                      _buildSectionTitle("Vault Tools & Health"),

                      SettingButton(
                        onTap: () {
                          detectOnTap();
                          PasswordGeneratorSheet.show(context);
                        },
                        iconData: Icons.vpn_key_rounded,
                        text: "Password Generator",
                        subtitle: "Generate strong, randomized passwords",
                        iconcolor: CodeLockColor.accentVibrant,
                        iconsize: 24,
                      ),

                      SettingButton(
                        onTap: () {
                          detectOnTap();
                          _runSecurityAudit();
                        },
                        iconData: Icons.health_and_safety_rounded,
                        text: "Password Security Audit",
                        subtitle: "Scan vault for weak or duplicate passwords",
                        iconcolor: const Color(0xFF10B981),
                        iconsize: 24,
                      ),

                      _buildSectionTitle("Data & Backup"),

                      SettingButton(
                        onTap: () {
                          detectOnTap();
                          CodeLockAlertDialogbox(
                            context,
                            titletext: "Back Up Your Data",
                            text:
                                "Back up your encrypted data to Google Drive.\n\nYou can restore it anytime on your other devices.",
                            first: allLanguages!.notNow,
                            second: allLanguages!.ok,
                            NoOnPressed: () {
                              detectOnTap();
                              Get.back();
                            },
                            YesOnPressed: () {
                              detectOnTap();
                              Get.back();
                              widget.settingScreenController.backUp();
                            },
                          );
                        },
                        icons: const AssetImage(CodeLockImages.backup),
                        text: allLanguages!.backUp,
                        subtitle: "Sync data securely to Google Drive",
                        iconcolor: CodeLockColor.accentBlue,
                        iconsize: 24,
                      ),
                      SettingButton(
                        onTap: () {
                          detectOnTap();
                          Get.toNamed(AppRoutes.restoreScreen);
                        },
                        icons: const AssetImage(CodeLockImages.restore),
                        text: allLanguages!.restore,
                        subtitle: "Restore previously backed up files",
                        iconcolor: CodeLockColor.accentPurple,
                        iconsize: 24,
                      ),
                      SettingButton(
                        key: const Key('export_encrypted_backup_setting'),
                        onTap: () {
                          detectOnTap();
                          Future<void> runExport() async {
                            await OfflineBackupService.instance
                                .exportBackup(context);
                            if (mounted) setState(() {});
                          }

                          CodeLockAlertDialogbox(
                            context,
                            titletext: "Export Encrypted Backup",
                            text:
                                "Save an offline AES-encrypted (.cdlk) copy of your vault.",
                            first: allLanguages!.notNow,
                            second: "Export",
                            NoOnPressed: () {
                              detectOnTap();
                              Get.back();
                            },
                            YesOnPressed: () {
                              detectOnTap();
                              Get.back();
                              runExport();
                            },
                          );
                        },
                        iconData: Icons.file_upload_outlined,
                        text: "Export Encrypted Backup",
                        subtitle: LocalData.getLastBackupTimestamp > 0
                            ? "Save .cdlk file • Last backed up ${DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(LocalData.getLastBackupTimestamp)).inDays}d ago"
                            : "Save encrypted (.cdlk) backup offline",
                        iconcolor: CodeLockColor.accentAmber,
                        iconsize: 24,
                      ),
                      SettingButton(
                        onTap: () {
                          detectOnTap();
                          OfflineBackupService.instance.importBackup(context);
                        },
                        iconData: Icons.file_download_outlined,
                        text: "Restore from Local File",
                        subtitle:
                            "Restore vault from a backup (.cdlk / .zip) file",
                        iconcolor: const Color(0xFF06B6D4),
                        iconsize: 24,
                      ),
                      SettingButton(
                        onTap: () {
                          detectOnTap();
                          CodeLockAlertDialogbox(
                            context,
                            titletext: "Reset All Data",
                            text:
                                "Are you sure you want to reset all data?\n\nThis will permanently delete all encrypted entries. This action cannot be undone.",
                            first: allLanguages!.notNow,
                            second: allLanguages!.ok,
                            NoOnPressed: () {
                              detectOnTap();
                              Get.back();
                            },
                            YesOnPressed: () async {
                              time.stopTimer();
                              await LocalData.clear();
                              await ThemeController.instance.resetToDefault();
                              AppDataBase app = AppDataBase();
                              deleteFiles();
                              await clearImageFolder();
                              await app.resetDataBase();
                              Get.offAllNamed(AppRoutes.SplashScreen);
                            },
                          );
                        },
                        icons: const AssetImage(CodeLockImages.reset_data),
                        text: allLanguages!.resetData,
                        subtitle: "Wipe all local vault data",
                        iconcolor: CodeLockColor.accentRose,
                        iconsize: 24,
                      ),

                      _buildSectionTitle("Preferences & About"),

                      SettingButton(
                        onTap: () async {
                          detectOnTap();
                          await Get.toNamed(AppRoutes.ThemeScreen);
                          if (mounted) setState(() {});
                        },
                        iconData: Icons.palette_outlined,
                        text: "Appearance & Theme",
                        subtitle:
                            "${themeController.modeSummary} • ${themeController.fontLabel} • ${themeController.textScalePercentLabel}",
                        iconcolor: CodeLockColor.accentVibrant,
                        iconsize: 24,
                      ),

                      SettingButton(
                        onTap: () {
                          detectOnTap();
                          Get.toNamed(AppRoutes.OnboardingScreen,
                              arguments: {'fromSettings': true});
                        },
                        iconData: Icons.auto_awesome_rounded,
                        text: "App Tour & Features",
                        subtitle:
                            "Interactive 4-step tour, workflow & live guide",
                        iconcolor: CodeLockColor.accentVibrant,
                        iconsize: 24,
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
                        subtitle: "Step-by-step cheat sheet & quick help",
                        iconcolor: CodeLockColor.accentSecondary,
                        iconsize: 24,
                      ),

                      SettingButton(
                        onTap: () {
                          detectOnTap();
                          Get.toNamed(AppRoutes.LanguageScreen);
                        },
                        icons: const AssetImage(CodeLockImages.change_language),
                        text: allLanguages!.changeLanguage,
                        subtitle: "Switch application language",
                        iconcolor: CodeLockColor.accentSecondary,
                        iconsize: 24,
                      ),

                      SettingButton(
                        onTap: () {
                          detectOnTap();
                          Get.toNamed(AppRoutes.DisclaimerScreen);
                        },
                        icons: const AssetImage(CodeLockImages.disclaimer),
                        text: allLanguages!.desclaimer,
                        subtitle: "Terms and privacy information",
                        iconcolor: CodeLockColor.gray,
                        iconsize: 24,
                      ),

                      SettingButton(
                        onTap: _checkUpdateManually,
                        iconData: Icons.system_update_rounded,
                        text: "Check for Updates",
                        subtitle: "Tap to verify latest vault version",
                        iconcolor: CodeLockColor.accentVibrant,
                        iconsize: 24,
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
                          iconsize: 24,
                        ),

                      const SizedBox(height: 16),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 8.0),
                        child: CodeLockNativeAd(
                          screenName: 'setting_screen',
                          layoutType: NativeLayout.large,
                        ),
                      ),
                      const SizedBox(height: 32),
                      if (appVersion.isNotEmpty)
                        Center(
                          child: GestureDetector(
                            onTap: _checkUpdateManually,
                            child: Text(
                              "CodeLock v$appVersion • Protected",
                              style: TextStyle(
                                color:
                                    CodeLockColor.white.withValues(alpha: 0.4),
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 1.0,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}
