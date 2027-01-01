import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/models/get_database/get_description.dart';
import 'package:code_lock/models/get_database/get_titles.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/analytics_service.dart';
import 'package:code_lock/services/biometric_service.dart';
import 'package:code_lock/services/security_service.dart';
import 'package:code_lock/services/shortcut_service.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:get/get.dart';

/// The switches of the Settings screen. Backup and restore have the
/// SettingScreenController.
class SecuritySettingsController extends GetxController {
  final SingletonTimer _time = SingletonTimer();

  BiometricAvailability? biometrics;
  bool isAutofillEnabled = false;
  bool _isTogglingBiometric = false;

  @override
  void onInit() {
    super.onInit();
    _loadBiometrics();
    _loadAutofillStatus();
  }

  // --------------------------------------------------------------- autofill

  Future<void> _loadAutofillStatus() async {
    final service = ShortcutService.instance;
    isAutofillEnabled = await service.isAutofillSupported() &&
        await service.isAutofillEnabled();
    update();
  }

  /// Returns whether the phone could open them.
  Future<bool> openAutofillSettings() async {
    if (Get.isRegistered<AdService>()) {
      AdService.to.isIntentSuppressed = true;
    }
    final isOpened = await ShortcutService.instance.openAutofillSettings();
    Future.delayed(const Duration(seconds: 2), () {
      if (Get.isRegistered<AdService>()) {
        AdService.to.isIntentSuppressed = false;
      }
      _loadAutofillStatus();
    });
    return isOpened;
  }

  // -------------------------------------------------------------- biometrics

  Future<void> _loadBiometrics() async {
    biometrics = await BiometricService.instance.checkBiometricAvailability();
    update();
  }

  /// Gives back what to tell the user, or null.
  Future<String?> setBiometricUnlock(bool enable,
      {required bool Function() isStillOpen}) async {
    if (_isTogglingBiometric) return null;
    detectOnTap();

    if (!enable) {
      await LocalData.setIsBiometric(false);
      AnalyticsService.instance.logCustomEvent(
        name: 'biometric_unlock_toggled',
        parameters: {'enabled': 0},
      );
      update();
      return "Biometric unlock disabled";
    }

    _isTogglingBiometric = true;
    try {
      await _loadBiometrics();
      if (!isStillOpen()) return null;
      final result = await BiometricService.instance.enableBiometricUnlock(
        reason: 'Verify your identity to enable biometric unlock',
        source: 'settings',
      );
      detectOnTap();
      update();
      return result.isSuccess
          ? "Biometric unlock enabled successfully"
          : BiometricService.errorMessageFor(result.status);
    } finally {
      _isTogglingBiometric = false;
    }
  }

  // ------------------------------------------------- screen, lock, clipboard

  Future<void> setScreenSecurity(bool enable) async {
    detectOnTap();
    await SecurityService.instance.setSecureScreen(enable);
    update();
  }

  Future<void> setAutoLock(bool enable) async {
    await LocalData.setIsAutoLockEnabled(enable);
    if (enable) {
      detectOnTap();
      _time.resetTimer((LocalData.getIsSec as num).toInt().clamp(10, 60));
    } else {
      _time.stopTimer();
    }
    AnalyticsService.instance.logCustomEvent(
      name: 'auto_lock_timer_toggled',
      parameters: {'enabled': enable ? 1 : 0},
    );
    update();
  }

  void setAutoLockSeconds(double seconds) {
    LocalData.setIsSec(seconds);
    update();
  }

  /// While the user drags the slider.
  void pauseAutoLock() => _time.stopTimer();

  void restartAutoLock(double seconds) {
    LocalData.setIsSec(seconds);
    _time.resetTimer(seconds.toInt());
  }

  void setClipboardSeconds(int seconds) {
    LocalData.setAutoClearSec(seconds);
    update();
  }

  // ------------------------------------------------------------------ audit

  Future<PasswordAuditReport> auditPasswords() async {
    final database = AppDataBase();
    final results = await Future.wait([
      database.query(Tables.descriptions),
      database.query(Tables.titles),
    ]);
    return VaultInsightsService.auditPasswords(
      descriptions: results[0].map((e) => DescriptionModel.fromMap(e)).toList(),
      titles: results[1].map((e) => TitleModel.fromMap(e)).toList(),
    );
  }
}
