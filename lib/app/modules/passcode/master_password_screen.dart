import 'package:code_lock/app/modules/passcode/widgets/biometric_hint_pill.dart';
import 'package:code_lock/app/modules/passcode/widgets/lock_status.dart';
import 'package:code_lock/app/modules/passcode/widgets/passcode_keypad.dart';
import 'package:code_lock/app/modules/passcode/widgets/password_card.dart';
import 'package:code_lock/app/modules/passcode/widgets/pin_dots.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/values/code_lock_string.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_app_title.dart';
import 'package:code_lock/app/core/widgets/code_lock_exit_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_controller.dart';

class MasterPassword extends StatefulWidget {
  const MasterPassword({Key? key}) : super(key: key);

  static int _activeInstanceCount = 0;

  static bool get isLockVisible => _activeInstanceCount > 0;

  /// Goes up each time the lock appears, so a screen under it can hide secrets.
  static final ValueNotifier<int> timesShown = ValueNotifier<int>(0);

  static bool _isUnlocked = false;
  static Completer<void>? _unlocked;

  /// Called only after the right passcode or fingerprint.
  static void markUnlocked() => _isUnlocked = true;

  static Future<void> waitUntilUnlocked() async {
    while (isLockVisible) {
      await (_unlocked ??= Completer<void>()).future;
    }
  }

  /// Arguments for a lock that appears while the user is in the app. The
  /// fingerprint window opens by itself only when the user opens the app or
  /// comes back to it, so here it waits for a tap on its button.
  static const whileInApp = {'returnOnUnlock': true, 'askFingerprint': false};

  /// Shows the lock and returns true once the user has unlocked it.
  static Future<bool> ask() async =>
      await Get.toNamed(AppRoutes.MasterPassword, arguments: whileInApp) ==
      true;

  /// Puts the lock back when something else closed it without a passcode.
  static void _restoreIfRemoved() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_isUnlocked ||
          isLockVisible ||
          LocalData.getIsLogin != true ||
          Get.key.currentState == null ||
          Get.currentRoute == AppRoutes.SplashScreen ||
          Get.currentRoute == AppRoutes.LoadingScreen ||
          Get.currentRoute == AppRoutes.StartScreen) {
        return;
      }
      ask();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @visibleForTesting
  static void resetLockVisibilityForTesting() {
    _activeInstanceCount = 0;
    _isUnlocked = true;
    _unlocked = null;
  }

  @override
  State<MasterPassword> createState() => _MasterPasswordState();
}

class _MasterPasswordState extends State<MasterPassword>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final MasterPasswordScreenController controller =
      Get.isRegistered<MasterPasswordScreenController>()
          ? Get.find<MasterPasswordScreenController>()
          : Get.put(MasterPasswordScreenController());

  late AnimationController _entranceController;
  late AnimationController _shakeController;
  Worker? _failedAttemptsWorker;
  Timer? _autoPromptTimer;
  Timer? _submitTimer;

  final ValueNotifier<String> _pinNotifier = ValueNotifier<String>('');
  int _lastFailedCount = 0;
  bool _isErrorFlash = false;
  bool _isSubmitting = false;
  bool _wasAway = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    MasterPassword._activeInstanceCount++;
    WidgetsBinding.instance
        .addPostFrameCallback((_) => MasterPassword.timesShown.value++);
    MasterPassword._isUnlocked = false;
    controller.refreshLockout();
    controller.syncReturnOnUnlockFromArgs();
    _lastFailedCount = controller.failedAttempts.value;

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
    );

    _failedAttemptsWorker = ever<int>(controller.failedAttempts, (count) {
      if (count > _lastFailedCount && mounted) {
        _triggerErrorShake();
      }
      _lastFailedCount = count;
    });

    final arguments = Get.arguments;
    if (arguments is! Map || arguments['askFingerprint'] != false) {
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _askFingerprintSoon());
    }
  }

  void _askFingerprintSoon() {
    if (!mounted || !LocalData.getIsBiometric || controller.isLocked.value) {
      return;
    }
    _autoPromptTimer?.cancel();
    _autoPromptTimer = Timer(const Duration(milliseconds: 350), () {
      if (mounted) controller.maybeAutoPromptBiometrics(context);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _wasAway = true;
      _autoPromptTimer?.cancel();
    } else if (state == AppLifecycleState.resumed && _wasAway) {
      _wasAway = false;
      controller.refreshLockout();
      // On some phones the fingerprint window itself pauses the app. Asking
      // again right after the user closed it would never let them out.
      final fingerprint = BiometricService.instance;
      if (fingerprint.isAuthenticating ||
          fingerprint.wasRecentlyAuthenticating) {
        return;
      }
      _askFingerprintSoon();
    }
  }

  void _triggerErrorShake() {
    HapticFeedback.heavyImpact();
    setState(() => _isErrorFlash = true);
    _shakeController.forward(from: 0.0).whenComplete(() {
      if (mounted && _isErrorFlash && !_shakeController.isAnimating) {
        setState(() => _isErrorFlash = false);
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    MasterPassword._activeInstanceCount =
        math.max(0, MasterPassword._activeInstanceCount - 1);
    if (!MasterPassword.isLockVisible) {
      if (!MasterPassword._isUnlocked) MasterPassword._restoreIfRemoved();
      MasterPassword._unlocked?.complete();
      MasterPassword._unlocked = null;
    }
    _autoPromptTimer?.cancel();
    _submitTimer?.cancel();
    _failedAttemptsWorker?.dispose();
    _pinNotifier.dispose();
    _entranceController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _clearErrorFeedback() {
    if (_shakeController.isAnimating || _shakeController.value != 0.0) {
      _shakeController.stop();
      _shakeController.reset();
    }
    if (_isErrorFlash && mounted) {
      setState(() => _isErrorFlash = false);
    }
  }

  void _onDigitPressed(String digit) {
    if (controller.isLocked.value) {
      HapticFeedback.vibrate();
      return;
    }
    if (_isSubmitting) return;

    final String currentPin = _pinNotifier.value;
    if (currentPin.length >= 4) return;

    _clearErrorFeedback();
    HapticFeedback.lightImpact();

    final String nextPin = '$currentPin$digit';
    _pinNotifier.value = nextPin;

    if (nextPin.length == 4) {
      _submitTimer?.cancel();
      _submitTimer = Timer(const Duration(milliseconds: 90), () {
        _submitPin(nextPin);
      });
    }
  }

  Future<void> _submitPin(String pin) async {
    if (!mounted || _isSubmitting || controller.isLocked.value) return;
    _isSubmitting = true;
    CodeLockString.pas3 = pin;
    try {
      final bool unlocked = await controller.passCodeToast(context);
      if (!mounted) return;
      if (!unlocked) {
        _pinNotifier.value = '';
      }
    } finally {
      _isSubmitting = false;
    }
  }

  void _onBackspacePressed() {
    if (controller.isLocked.value || _isSubmitting) return;
    _submitTimer?.cancel();
    _submitTimer = null;
    _clearErrorFeedback();

    final String currentPin = _pinNotifier.value;
    if (currentPin.isNotEmpty) {
      HapticFeedback.lightImpact();
      _pinNotifier.value = currentPin.substring(0, currentPin.length - 1);
    }
  }

  void _onClearPressed() {
    if (controller.isLocked.value || _isSubmitting) return;
    _submitTimer?.cancel();
    _submitTimer = null;
    _clearErrorFeedback();

    if (_pinNotifier.value.isNotEmpty) {
      HapticFeedback.lightImpact();
      _pinNotifier.value = '';
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeController = ThemeController.instance;
    final bool isPassMode = LocalData.getIsPass == true;

    return Obx(() {
      themeController.themeVersion.value;
      final bool isLocked = controller.isLocked.value;
      final int failed = controller.failedAttempts.value;
      // Read here, because the LayoutBuilder below hides it from Obx and the
      // countdown would stand still.
      controller.remainingLockoutSeconds.value;
      final bool showBiometric = controller.isBiometricEnabled.value &&
          controller.isBiometricAvailable.value;
      final bool canUseBiometric = showBiometric && !isLocked;
      final bool showBiometricSetupHint = !showBiometric &&
          !controller.shouldReturnOnUnlock &&
          controller.isBiometricAvailable.value &&
          !isLocked &&
          !LocalData.getIsBiometricSuggestionDismissed;
      final bool isSetupQueued = controller.isBiometricSetupQueued.value;
      final bool isBiometricAuthenticating =
          controller.isBiometricAuthenticating.value;
      final String biometricLabel = controller.biometricLabel.value;
      final IconData biometricIcon = controller.biometricIcon.value;

      final Color accent = CodeLockColor.accentVibrant;
      final Color statusColor = isLocked
          ? CodeLockColor.accentRose
          : (failed > 0 ? CodeLockColor.accentAmber : accent);

      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          CodeLockExitDialog.show(context);
        },
        child: Scaffold(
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
            child: Stack(
              children: [
                SafeArea(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: constraints.maxWidth,
                            minHeight: constraints.maxHeight,
                          ),
                          child: SizedBox(
                            width: constraints.maxWidth,
                            child: FadeTransition(
                              opacity: CurvedAnimation(
                                parent: _entranceController,
                                curve: Curves.easeOut,
                              ),
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.04),
                                  end: Offset.zero,
                                ).animate(
                                  CurvedAnimation(
                                    parent: _entranceController,
                                    curve: Curves.easeOutCubic,
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.center,
                                      children: [
                                        SizedBox(
                                          height: isPassMode
                                              ? constraints.maxHeight * 0.05
                                              : (isLocked ? 14 : 22),
                                        ),

                                        // Brand mark
                                        VaultShield(isLocked: isLocked),
                                        const SizedBox(height: 14),

                                        // Only shown when something needs attention. Its space is
// reserved so the keypad never moves while someone types.
                                        Visibility(
                                          visible: isLocked || failed > 0,
                                          maintainSize: true,
                                          maintainAnimation: true,
                                          maintainState: true,
                                          child: AttemptsPill(
                                            controller: controller,
                                            isLocked: isLocked,
                                            failed: failed,
                                            statusColor: statusColor,
                                          ),
                                        ),
                                        const SizedBox(height: 10),

                                        // App Title
                                        const CodeLockAppTitle(
                                          showBadge: false,
                                          fontSize: 25,
                                        ),
                                        const SizedBox(height: 6),

                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 24),
                                          child: Text(
                                            isLocked
                                                ? "Vault temporarily locked"
                                                : (isPassMode
                                                    ? (canUseBiometric
                                                        ? "Enter password or use $biometricLabel"
                                                        : "Enter master password to unlock")
                                                    : (failed > 0
                                                        ? "Incorrect passcode. Please try again."
                                                        : (canUseBiometric
                                                            ? "Enter passcode or use $biometricLabel"
                                                            : "Enter your 4-digit master passcode"))),
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              color: isLocked ||
                                                      (!isPassMode &&
                                                          failed > 0)
                                                  ? CodeLockColor.accentRose
                                                  : CodeLockColor.infoText,
                                              fontWeight: isLocked ||
                                                      (!isPassMode &&
                                                          failed > 0)
                                                  ? FontWeight.w700
                                                  : FontWeight.w500,
                                            ),
                                          ),
                                        ),

                                        if (isLocked)
                                          LockoutCard(controller: controller),

                                        if (isPassMode) ...[
                                          const SizedBox(height: 20),
                                          PasswordCard(
                                            controller: controller,
                                            isLocked: isLocked,
                                            showBiometric: showBiometric,
                                            showBiometricSetupHint:
                                                showBiometricSetupHint,
                                            isSetupQueued: isSetupQueued,
                                            isAuthenticating:
                                                isBiometricAuthenticating,
                                            biometricLabel: biometricLabel,
                                            biometricIcon: biometricIcon,
                                            accent: accent,
                                          ),
                                        ],

                                        if (!isPassMode) ...[
                                          SizedBox(height: isLocked ? 14 : 20),
                                          ValueListenableBuilder<String>(
                                            valueListenable: _pinNotifier,
                                            builder: (context, enteredPin, _) {
                                              return PinDots(
                                                isError: _isErrorFlash,
                                                shake: _shakeController,
                                                enteredPin: enteredPin,
                                                isLocked: isLocked,
                                                accent: accent,
                                              );
                                            },
                                          ),
                                        ],
                                      ],
                                    ),

                                    if (!isPassMode)
                                      Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          const SizedBox(height: 12),
                                          PasscodeKeypad(
                                            pin: _pinNotifier,
                                            onDigit: _onDigitPressed,
                                            onBackspace: _onBackspacePressed,
                                            onClear: _onClearPressed,
                                            onBiometric: () => controller
                                                .authenticateWithBiometrics(
                                                    context),
                                            isLocked: isLocked,
                                            accent: accent,
                                            maxWidth: constraints.maxWidth,
                                            maxHeight: constraints.maxHeight,
                                            showBiometric: showBiometric,
                                            biometricIcon: biometricIcon,
                                          ),
                                          if (showBiometricSetupHint) ...[
                                            const SizedBox(height: 12),
                                            BiometricHintPill(
                                              controller: controller,
                                              isQueued: isSetupQueued,
                                              biometricLabel: biometricLabel,
                                              biometricIcon: biometricIcon,
                                              accent: accent,
                                            ),
                                          ],
                                        ],
                                      ),

                                    // Bottom Encrypted Security Pill
                                    OnDeviceNote(accent: accent),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    });
  }
}
