import 'package:code_lock/app/modules/premium/paywall.dart';
import 'dart:async';
import 'package:code_lock/app/core/values/code_lock_string.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_message.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class MasterPasswordScreenController extends GetxController {
  TextEditingController password = TextEditingController();
  String? login = LocalData.getPasswordData;

  SingletonTimer time = SingletonTimer();

  // Failed attempts & 2-minute lockout state
  final RxInt failedAttempts = 0.obs;
  final RxInt remainingLockoutSeconds = 0.obs;
  final RxBool isLocked = false.obs;
  Timer? _lockoutTimer;

  // Biometric unlock state
  final RxBool isBiometricEnabled = false.obs;
  final RxBool isBiometricAvailable = false.obs;
  final RxBool isBiometricAuthenticating = false.obs;
  final RxBool isBiometricSetupQueued = false.obs;
  final RxString biometricLabel = 'Biometrics'.obs;
  final Rx<IconData> biometricIcon = Icons.fingerprint_rounded.obs;
  bool _returnOnUnlock = false;

  static const int maxFailedAttempts = LocalData.maxFailedAttempts;
  static const int lockoutDurationSeconds = 120; // 2 minutes

  bool get shouldReturnOnUnlock => _returnOnUnlock;

  bool get canUseBiometricUnlock =>
      isBiometricEnabled.value && isBiometricAvailable.value && !isLocked.value;

  @override
  void onInit() {
    super.onInit();
    syncReturnOnUnlockFromArgs();
    _checkInitialLockout();
    refreshBiometricState();
  }

  void syncReturnOnUnlockFromArgs([dynamic args]) {
    final resolved = args ?? Get.arguments;
    if (resolved is Map && resolved.containsKey('returnOnUnlock')) {
      _returnOnUnlock = resolved['returnOnUnlock'] == true;
    }
  }

  Future<void> refreshBiometricState() async {
    final bool enabled = LocalData.getIsBiometric;
    isBiometricEnabled.value = enabled;
    isBiometricSetupQueued.value =
        BiometricService.instance.pendingSetupAfterUnlock;

    final availability =
        await BiometricService.instance.checkBiometricAvailability();
    isBiometricAvailable.value = availability.isAvailable;
    biometricLabel.value = availability.label;
    biometricIcon.value = availability.icon;
  }

  void onTapSetupBiometricHint() {
    if (isLocked.value) return;
    BiometricService.instance.requestSetupAfterUnlock();
    isBiometricSetupQueued.value = true;
    AnalyticsService.instance.logCustomEvent(
      name: 'biometric_lock_hint_tapped',
      parameters: {'biometric_type': BiometricAvailability.statisticsType},
    );
  }

  Future<void> maybeAutoPromptBiometrics(BuildContext context) async {
    await refreshBiometricState();
    if (!context.mounted || !canUseBiometricUnlock) return;
    await authenticateWithBiometrics(context, isAutoPrompt: true);
  }

  Future<bool> authenticateWithBiometrics(
    BuildContext context, {
    bool isAutoPrompt = false,
  }) async {
    if (isLocked.value) {
      if (!isAutoPrompt && context.mounted) {
        showCodeLockToast(
          context,
          text: "App is locked. Try again in $formattedLockoutTime",
        );
      }
      return false;
    }

    if (!isBiometricEnabled.value || !isBiometricAvailable.value) {
      return false;
    }

    isBiometricAuthenticating.value = true;
    try {
      final result = await BiometricService.instance.authenticateWithStatus(
        reason: 'Authenticate to unlock CodeLock',
      );
      if (result.isSuccess) {
        AnalyticsService.instance.logCustomEvent(
          name: 'biometric_unlock_success',
          parameters: {'auto_prompt': isAutoPrompt ? 1 : 0},
        );
        await _completeUnlock();
        return true;
      }

      if (!isAutoPrompt && context.mounted) {
        switch (result.status) {
          case BiometricAuthStatus.cancelled:
          case BiometricAuthStatus.alreadyInProgress:
            break;
          case BiometricAuthStatus.lockedOut:
            showCodeLockToast(
              context,
              text:
                  "Too many biometric attempts. Unlock using your master code.",
            );
            break;
          case BiometricAuthStatus.permanentlyLockedOut:
            showCodeLockToast(
              context,
              text:
                  "Biometrics locked by device. Unlock using your master code.",
            );
            break;
          case BiometricAuthStatus.notEnrolled:
            showCodeLockToast(
              context,
              text:
                  "No biometrics enrolled on this device. Unlock using your master code.",
            );
            break;
          case BiometricAuthStatus.notAvailable:
            showCodeLockToast(
              context,
              text:
                  "Biometrics unavailable on this device. Unlock using your master code.",
            );
            break;
          case BiometricAuthStatus.failed:
            showCodeLockToast(
              context,
              text: "Biometric verification failed. Please try again.",
            );
            break;
          case BiometricAuthStatus.success:
            break;
        }
      }
      return false;
    } finally {
      isBiometricAuthenticating.value = false;
    }
  }

  /// Picks up wrong tries made in Autofill or on another screen.
  Future<void> refreshLockout() async {
    await LocalData.reload();
    _checkInitialLockout();
  }

  void _checkInitialLockout() {
    int remaining = LocalData.getRemainingLockoutSeconds();
    if (remaining > 0) {
      remainingLockoutSeconds.value = remaining;
      isLocked.value = true;
      failedAttempts.value = LocalData.getFailedAttempts;
      _startLockoutCountdown();
    } else {
      failedAttempts.value = LocalData.getFailedAttempts;
      if (failedAttempts.value >= maxFailedAttempts) {
        LocalData.clearLockout();
        failedAttempts.value = 0;
      }
    }
  }

  String get formattedLockoutTime {
    int minutes = remainingLockoutSeconds.value ~/ 60;
    int seconds = remainingLockoutSeconds.value % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void _startLockoutCountdown() {
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      int remaining = LocalData.getRemainingLockoutSeconds();
      if (remaining <= 0) {
        timer.cancel();
        remainingLockoutSeconds.value = 0;
        isLocked.value = false;
        failedAttempts.value = 0;
        LocalData.clearLockout();
      } else {
        remainingLockoutSeconds.value = remaining;
        isLocked.value = true;
      }
    });
  }

  Future<void> _handleFailedAttempt(
    BuildContext context, {
    bool showToast = true,
  }) async {
    final int left = await LocalData.addFailedAttempt();
    final int current = maxFailedAttempts - left;
    failedAttempts.value = current;

    if (!context.mounted) return;
    if (current >= maxFailedAttempts) {
      remainingLockoutSeconds.value = lockoutDurationSeconds;
      isLocked.value = true;
      _startLockoutCountdown();
      if (!context.mounted || !showToast) return;
      showCodeLockToast(
        context,
        text: "Too many failed attempts! App locked for 2 minutes.",
      );
    } else if (showToast) {
      int remaining = maxFailedAttempts - current;
      String attemptWord = remaining == 1 ? "attempt" : "attempts";
      showCodeLockToast(
        context,
        text: "Incorrect code. $remaining $attemptWord remaining.",
      );
    }
  }

  Future<void> _handleSuccessfulUnlock() async {
    _lockoutTimer?.cancel();
    remainingLockoutSeconds.value = 0;
    failedAttempts.value = 0;
    isLocked.value = false;
    await LocalData.clearLockout();
  }

  Future<void> _completeUnlock() async {
    MasterPassword.markUnlocked();
    await _handleSuccessfulUnlock();
    time.startTimer();
    if (_returnOnUnlock && (Get.key.currentState?.canPop() ?? false)) {
      Get.back(result: true);
      return;
    }
    await Paywall.openHome();
  }

  passwordToast(BuildContext context) async {
    await refreshLockout();
    if (!context.mounted) return;
    if (isLocked.value) {
      showCodeLockToast(
        context,
        text: "App is locked. Try again in $formattedLockoutTime",
      );
      return;
    }

    if (password.text.isEmpty) {
      showCodeLockToast(context, text: allLanguages!.entersomething);
    } else if (password.text == LocalData.getPasswordData) {
      await _completeUnlock();
    } else {
      await _handleFailedAttempt(context);
    }
  }

  Future<bool> passCodeToast(BuildContext context) async {
    await refreshLockout();
    if (isLocked.value || !context.mounted) {
      return false;
    }

    if (CodeLockString.pas3.isEmpty) {
      showCodeLockToast(
        context,
        text: allLanguages?.entersomething ?? 'Please enter passcode',
      );
      return false;
    } else if (CodeLockString.pas3 == LocalData.getPasswordData) {
      CodeLockString.pas3 = '';
      await _completeUnlock();
      return true;
    } else {
      CodeLockString.pas3 = '';
      await _handleFailedAttempt(context, showToast: false);
      return false;
    }
  }

  @override
  void onClose() {
    _lockoutTimer?.cancel();
    super.onClose();
  }
}
