import 'dart:async';
import 'dart:math' as math;
import 'dart:ui';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/string/code_lock_string.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:code_lock/widget/code_lock_app_title.dart';
import 'package:code_lock/widget/code_lock_exit_dialog.dart';
import 'package:code_lock/widget/code_lock_native_ad.dart';
import 'package:code_lock/widget/code_lock_tetxtfield.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'master_password_screen_controller.dart';

class MasterPassword extends StatefulWidget {
  const MasterPassword({Key? key}) : super(key: key);

  static int _activeInstanceCount = 0;

  static bool get isLockVisible => _activeInstanceCount > 0;

  @visibleForTesting
  static void resetLockVisibilityForTesting() {
    _activeInstanceCount = 0;
  }

  @override
  State<MasterPassword> createState() => _MasterPasswordState();
}

class _MasterPasswordState extends State<MasterPassword>
    with TickerProviderStateMixin {
  late final MasterPasswordScreenController controller =
      Get.isRegistered<MasterPasswordScreenController>()
          ? Get.find<MasterPasswordScreenController>()
          : Get.put(MasterPasswordScreenController());

  late AnimationController _entranceController;
  late AnimationController _pulseController;
  late AnimationController _shakeController;
  Worker? _failedAttemptsWorker;
  Timer? _autoPromptTimer;
  Timer? _submitTimer;

  final ValueNotifier<String> _pinNotifier = ValueNotifier<String>('');
  int _lastFailedCount = 0;
  bool _isErrorFlash = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    MasterPassword._activeInstanceCount++;
    controller.syncReturnOnUnlockFromArgs();
    _lastFailedCount = controller.failedAttempts.value;

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    )..forward();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);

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

    if (LocalData.getIsBiometric && !controller.isLocked.value) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _autoPromptTimer = Timer(const Duration(milliseconds: 350), () {
          if (!mounted) return;
          controller.maybeAutoPromptBiometrics(context);
        });
      });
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
    MasterPassword._activeInstanceCount =
        math.max(0, MasterPassword._activeInstanceCount - 1);
    _autoPromptTimer?.cancel();
    _submitTimer?.cancel();
    _failedAttemptsWorker?.dispose();
    _pinNotifier.dispose();
    _entranceController.dispose();
    _pulseController.dispose();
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
              // Ambient top radial glow matching status color
              Positioned(
                top: -110,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    width: 320,
                    height: 320,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          statusColor.withValues(
                              alpha: CodeLockColor.isDark ? 0.22 : 0.14),
                          statusColor.withValues(alpha: 0.0),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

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
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      SizedBox(
                                        height: isPassMode
                                            ? constraints.maxHeight * 0.05
                                            : (isLocked ? 14 : 22),
                                      ),

                                      // Breathing Shield Vault Emblem
                                      _buildVaultShieldHeader(
                                        isLocked: isLocked,
                                        statusColor: statusColor,
                                        accent: accent,
                                      ),
                                      const SizedBox(height: 14),

                                      // Status Pill Badge
                                      _buildStatusPill(
                                        isLocked: isLocked,
                                        failed: failed,
                                        statusColor: statusColor,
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
                                                    (!isPassMode && failed > 0)
                                                ? CodeLockColor.accentRose
                                                : CodeLockColor.infoText,
                                            fontWeight: isLocked ||
                                                    (!isPassMode && failed > 0)
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                          ),
                                        ),
                                      ),

                                      if (isLocked)
                                        _buildLockoutCard(constraints),

                                      if (isPassMode) ...[
                                        const SizedBox(height: 20),
                                        _buildPasswordCard(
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
                                        const SizedBox(height: 16),
                                        const CodeLockNativeAd(
                                          screenName: 'master_password_screen',
                                          layoutType: NativeLayout.large,
                                        ),
                                      ],

                                      if (!isPassMode) ...[
                                        SizedBox(height: isLocked ? 14 : 20),
                                        ValueListenableBuilder<String>(
                                          valueListenable: _pinNotifier,
                                          builder: (context, enteredPin, _) {
                                            return _buildPinDotsCapsule(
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
                                        _buildModernKeypad(
                                          isLocked: isLocked,
                                          accent: accent,
                                          maxWidth: constraints.maxWidth,
                                          maxHeight: constraints.maxHeight,
                                          showBiometric: showBiometric,
                                          biometricIcon: biometricIcon,
                                        ),
                                        if (showBiometric) ...[
                                          const SizedBox(height: 14),
                                          _buildBiometricUnlockPill(
                                            isLocked: isLocked,
                                            isAuthenticating:
                                                isBiometricAuthenticating,
                                            biometricLabel: biometricLabel,
                                            biometricIcon: biometricIcon,
                                            accent: accent,
                                          ),
                                        ] else if (showBiometricSetupHint) ...[
                                          const SizedBox(height: 12),
                                          _buildBiometricSetupHintPill(
                                            isQueued: isSetupQueued,
                                            biometricLabel: biometricLabel,
                                            biometricIcon: biometricIcon,
                                            accent: accent,
                                          ),
                                        ],
                                      ],
                                    ),

                                  // Bottom Encrypted Security Pill
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        top: 12, bottom: 18),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 15, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: CodeLockColor.glassBg,
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: CodeLockColor.glassBorder,
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.verified_user_outlined,
                                            size: 14,
                                            color: accent,
                                          ),
                                          const SizedBox(width: 7),
                                          Text(
                                            "AES-256 Bit Encrypted Vault",
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: CodeLockColor.infoText,
                                              letterSpacing: 0.4,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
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

  Widget _buildVaultShieldHeader({
    required bool isLocked,
    required Color statusColor,
    required Color accent,
  }) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        final double pulseScale = 1.0 + (_pulseController.value * 0.08);
        return SizedBox(
          width: 96,
          height: 96,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: pulseScale,
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: statusColor.withValues(alpha: 0.24),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withValues(alpha: 0.22),
                        blurRadius: 24,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                width: 74,
                height: 74,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      CodeLockColor.cardGradientStart,
                      CodeLockColor.cardGradientEnd,
                    ],
                  ),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.38),
                    width: 1.6,
                  ),
                ),
                child: isLocked
                    ? Icon(
                        Icons.lock_clock_rounded,
                        size: 32,
                        color: CodeLockColor.accentRose,
                      )
                    : Image.asset(
                        'assets/AppIcon/logo_transparent.png',
                        fit: BoxFit.contain,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildStatusPill({
    required bool isLocked,
    required int failed,
    required Color statusColor,
  }) {
    final String label = isLocked
        ? 'LOCKED • ${controller.formattedLockoutTime}'
        : (failed > 0
            ? '${3 - failed} OF 3 ATTEMPTS LEFT'
            : 'PRIVATE VAULT PROTECTED');

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: statusColor,
              letterSpacing: 0.9,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLockoutCard(BoxConstraints constraints) {
    final double ratio = (controller.remainingLockoutSeconds.value /
            MasterPasswordScreenController.lockoutDurationSeconds)
        .clamp(0.0, 1.0);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.only(top: 16, left: 24, right: 24),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            CodeLockColor.cardGradientStart,
            CodeLockColor.cardGradientEnd,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: CodeLockColor.accentRose.withValues(alpha: 0.4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: CodeLockColor.accentRose.withValues(alpha: 0.14),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.shield_outlined,
                size: 18,
                color: CodeLockColor.accentRose,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  "App Locked (3 Failed Attempts)",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: CodeLockColor.accentRose,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            "Please wait before trying again:",
            style: TextStyle(
              fontSize: 12,
              color: CodeLockColor.infoText,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
            decoration: BoxDecoration(
              color: CodeLockColor.accentRose.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: CodeLockColor.accentRose.withValues(alpha: 0.25),
              ),
            ),
            child: Text(
              controller.formattedLockoutTime,
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                letterSpacing: 2.2,
                color: CodeLockColor.accentRose,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 4,
              backgroundColor:
                  CodeLockColor.accentRose.withValues(alpha: 0.12),
              valueColor:
                  AlwaysStoppedAnimation<Color>(CodeLockColor.accentRose),
            ),
          ),
        ],
      ),
    ),
      ),
    );
  }

  Widget _buildPasswordCard({
    required bool isLocked,
    required bool showBiometric,
    required bool showBiometricSetupHint,
    required bool isSetupQueued,
    required bool isAuthenticating,
    required String biometricLabel,
    required IconData biometricIcon,
    required Color accent,
  }) {
    final String passwordHint = allLanguages?.password ?? "Password";

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  CodeLockColor.cardGradientStart,
                  CodeLockColor.cardGradientEnd,
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: CodeLockColor.glassBorder,
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withValues(alpha: CodeLockColor.isDark ? 0.35 : 0.06),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color:
                            CodeLockColor.accentVibrant.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        Icons.vpn_key_rounded,
                        size: 18,
                        color: CodeLockColor.accentVibrant,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Master Password",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: CodeLockColor.white,
                            ),
                          ),
                          Text(
                            "Decrypt local database keys",
                            style: TextStyle(
                              fontSize: 11.5,
                              color: CodeLockColor.infoText,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                IgnorePointer(
                  ignoring: isLocked,
                  child: Opacity(
                    opacity: isLocked ? 0.45 : 1.0,
                    child: codeLockTextfield(
                      controller: controller.password,
                      hintText: passwordHint,
                      firstColor: CodeLockColor.accentVibrant,
                      SecondColor: Colors.black.withValues(alpha: 0.2),
                      HinttextColor: CodeLockColor.white.withValues(alpha: 0.5),
                      cursorColor: CodeLockColor.accentVibrant,
                      isPassword: true,
                    ),
                  ),
                ),
                const SizedBox(height: 22),
                InkWell(
                  onTap: isLocked
                      ? null
                      : () {
                          FocusScope.of(context).unfocus();
                          controller.passwordToast(context);
                        },
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    height: 54,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: isLocked
                          ? null
                          : LinearGradient(
                              colors: [
                                CodeLockColor.accentGradientStart,
                                CodeLockColor.accentGradientEnd,
                              ],
                            ),
                      color: isLocked ? CodeLockColor.glassBorder : null,
                      boxShadow: isLocked
                          ? []
                          : [
                              BoxShadow(
                                color: CodeLockColor.accentVibrant
                                    .withValues(alpha: 0.35),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                    ),
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isLocked
                              ? Icons.lock_clock_rounded
                              : Icons.lock_open_rounded,
                          size: 20,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            isLocked
                                ? "Vault Locked (${controller.formattedLockoutTime})"
                                : "Unlock Vault",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (showBiometric) ...[
                  const SizedBox(height: 12),
                  InkWell(
                    key: const Key('biometric_password_button'),
                    onTap: isLocked || isAuthenticating
                        ? null
                        : () {
                            FocusScope.of(context).unfocus();
                            controller.authenticateWithBiometrics(context);
                          },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      height: 48,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: isLocked
                            ? CodeLockColor.glassBg.withValues(alpha: 0.45)
                            : accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isLocked
                              ? CodeLockColor.glassBorder
                              : accent.withValues(alpha: 0.38),
                          width: 1.3,
                        ),
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            biometricIcon,
                            size: 21,
                            color: isLocked
                                ? CodeLockColor.infoText.withValues(alpha: 0.5)
                                : accent,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              isAuthenticating
                                  ? "Verifying $biometricLabel..."
                                  : "Unlock with $biometricLabel",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isLocked
                                    ? CodeLockColor.infoText
                                        .withValues(alpha: 0.5)
                                    : accent,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                if (!showBiometric && showBiometricSetupHint) ...[
                  const SizedBox(height: 12),
                  _buildBiometricSetupHintPill(
                    isQueued: isSetupQueued,
                    biometricLabel: biometricLabel,
                    biometricIcon: biometricIcon,
                    accent: accent,
                    fullWidth: true,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    ),
      ),
    );
  }

  Widget _buildBiometricSetupHintPill({
    required bool isQueued,
    required String biometricLabel,
    required IconData biometricIcon,
    required Color accent,
    bool fullWidth = false,
  }) {
    final pill = Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('biometric_setup_hint_pill'),
        onTap: () {
          FocusScope.of(context).unfocus();
          HapticFeedback.selectionClick();
          controller.onTapSetupBiometricHint();
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: isQueued
                ? accent.withValues(alpha: 0.12)
                : CodeLockColor.glassBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isQueued
                  ? accent.withValues(alpha: 0.45)
                  : accent.withValues(alpha: 0.25),
              width: 1.1,
            ),
          ),
          child: Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isQueued ? Icons.check_circle_outline_rounded : biometricIcon,
                size: 17,
                color: accent,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  isQueued
                      ? "Unlock with ${LocalData.getIsPass == true ? 'password' : 'PIN'} to enable $biometricLabel"
                      : "Enable $biometricLabel after unlock",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isQueued ? accent : CodeLockColor.infoText,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              if (!isQueued) ...[
                const SizedBox(width: 5),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 11,
                  color: accent.withValues(alpha: 0.8),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (fullWidth) {
      return pill;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: pill,
    );
  }

  Widget _buildBiometricUnlockPill({
    required bool isLocked,
    required bool isAuthenticating,
    required String biometricLabel,
    required IconData biometricIcon,
    required Color accent,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('biometric_unlock_pill'),
        onTap: isLocked || isAuthenticating
            ? null
            : () => controller.authenticateWithBiometrics(context),
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
          decoration: BoxDecoration(
            color: isLocked
                ? CodeLockColor.glassBg.withValues(alpha: 0.5)
                : accent.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isLocked
                  ? CodeLockColor.glassBorder
                  : accent.withValues(alpha: 0.4),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                biometricIcon,
                size: 19,
                color: isLocked
                    ? CodeLockColor.infoText.withValues(alpha: 0.5)
                    : accent,
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  isAuthenticating
                      ? "Verifying $biometricLabel..."
                      : "Unlock with $biometricLabel",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: isLocked
                        ? CodeLockColor.infoText.withValues(alpha: 0.5)
                        : accent,
                    letterSpacing: 0.3,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPinDotsCapsule({
    required String enteredPin,
    required bool isLocked,
    required Color accent,
  }) {
    final Color activeDotColor =
        _isErrorFlash || isLocked ? CodeLockColor.accentRose : accent;

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final double dx = math.sin(_shakeController.value * math.pi * 6) *
            12 *
            (1.0 - _shakeController.value);
        return Transform.translate(
          offset: Offset(dx, 0),
          child: child,
        );
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        decoration: BoxDecoration(
          color: CodeLockColor.glassBg,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: _isErrorFlash || isLocked
                ? CodeLockColor.accentRose.withValues(alpha: 0.45)
                : (enteredPin.isNotEmpty
                    ? accent.withValues(alpha: 0.35)
                    : CodeLockColor.glassBorder),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black
                  .withValues(alpha: CodeLockColor.isDark ? 0.25 : 0.04),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(4, (index) {
            final bool isFilled = enteredPin.length > index;
            final bool isCurrent =
                enteredPin.isNotEmpty && enteredPin.length == index && !isLocked;

            return AnimatedScale(
              duration: const Duration(milliseconds: 100),
              curve: Curves.easeOut,
              scale: isFilled ? 1.12 : 1.0,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 100),
                curve: Curves.easeOut,
                margin: const EdgeInsets.symmetric(horizontal: 11),
                width: 16,
                height: 16,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: isFilled && !isLocked
                      ? LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            CodeLockColor.accentGradientStart,
                            CodeLockColor.accentGradientEnd,
                          ],
                        )
                      : null,
                  color: isLocked
                      ? CodeLockColor.accentRose.withValues(alpha: 0.2)
                      : (isFilled
                          ? null
                          : (_isErrorFlash
                              ? CodeLockColor.accentRose.withValues(alpha: 0.2)
                              : Colors.transparent)),
                  border: Border.all(
                    color: isLocked || _isErrorFlash
                        ? CodeLockColor.accentRose.withValues(alpha: 0.55)
                        : (isFilled
                            ? activeDotColor
                            : (isCurrent
                                ? accent.withValues(alpha: 0.65)
                                : CodeLockColor.white.withValues(alpha: 0.28))),
                    width: isCurrent || isFilled ? 2.2 : 1.8,
                  ),
                  boxShadow: isFilled && !isLocked
                      ? [
                          BoxShadow(
                            color: activeDotColor.withValues(alpha: 0.42),
                            blurRadius: 8,
                            spreadRadius: 1,
                          )
                        ]
                      : [],
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _buildDigitCell({
    required String digit,
    String? letters,
    required double buttonSize,
    required double rowGap,
    required bool isLocked,
    required Color accent,
  }) {
    return Expanded(
      child: _KeypadButton(
        key: ValueKey<String>('keypad_digit_$digit'),
        size: buttonSize,
        verticalPadding: rowGap,
        digit: digit,
        letters: letters,
        isLocked: isLocked,
        accent: accent,
        onTap: () => _onDigitPressed(digit),
      ),
    );
  }

  Widget _buildModernKeypad({
    required bool isLocked,
    required Color accent,
    required double maxWidth,
    required double maxHeight,
    required bool showBiometric,
    required IconData biometricIcon,
  }) {
    final bool compact = isLocked || maxHeight < 680.0;
    final double keypadWidth = math.min(maxWidth - 48, compact ? 264.0 : 300.0);
    final double buttonSize = compact
        ? ((keypadWidth - 36) / 3).clamp(52.0, 64.0)
        : ((keypadWidth - 36) / 3).clamp(64.0, 76.0);
    final double rowGap = compact ? 10.0 : 12.0;

    return RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: <Type, GestureRecognizerFactory>{
        EagerGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<EagerGestureRecognizer>(
          () => EagerGestureRecognizer(),
          (EagerGestureRecognizer instance) {},
        ),
      },
      child: SizedBox(
        width: keypadWidth,
        child: Column(
        children: [
          Row(
            children: [
              _buildDigitCell(
                digit: "1",
                buttonSize: buttonSize,
                rowGap: rowGap,
                isLocked: isLocked,
                accent: accent,
              ),
              _buildDigitCell(
                digit: "2",
                letters: "ABC",
                buttonSize: buttonSize,
                rowGap: rowGap,
                isLocked: isLocked,
                accent: accent,
              ),
              _buildDigitCell(
                digit: "3",
                letters: "DEF",
                buttonSize: buttonSize,
                rowGap: rowGap,
                isLocked: isLocked,
                accent: accent,
              ),
            ],
          ),
          Row(
            children: [
              _buildDigitCell(
                digit: "4",
                letters: "GHI",
                buttonSize: buttonSize,
                rowGap: rowGap,
                isLocked: isLocked,
                accent: accent,
              ),
              _buildDigitCell(
                digit: "5",
                letters: "JKL",
                buttonSize: buttonSize,
                rowGap: rowGap,
                isLocked: isLocked,
                accent: accent,
              ),
              _buildDigitCell(
                digit: "6",
                letters: "MNO",
                buttonSize: buttonSize,
                rowGap: rowGap,
                isLocked: isLocked,
                accent: accent,
              ),
            ],
          ),
          Row(
            children: [
              _buildDigitCell(
                digit: "7",
                letters: "PQRS",
                buttonSize: buttonSize,
                rowGap: rowGap,
                isLocked: isLocked,
                accent: accent,
              ),
              _buildDigitCell(
                digit: "8",
                letters: "TUV",
                buttonSize: buttonSize,
                rowGap: rowGap,
                isLocked: isLocked,
                accent: accent,
              ),
              _buildDigitCell(
                digit: "9",
                letters: "WXYZ",
                buttonSize: buttonSize,
                rowGap: rowGap,
                isLocked: isLocked,
                accent: accent,
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: _pinNotifier,
                  builder: (context, enteredPin, _) {
                    final bool useBiometricKey =
                        showBiometric && enteredPin.isEmpty;
                    return useBiometricKey
                        ? _KeypadButton(
                            key: const Key('biometric_keypad_button'),
                            size: buttonSize,
                            verticalPadding: rowGap,
                            digit: "",
                            semanticLabel: "Biometric unlock",
                            isLocked: isLocked,
                            isActionKey: true,
                            isHighlighted: true,
                            accent: accent,
                            customChild: Icon(
                              biometricIcon,
                              size: 27,
                              color: isLocked
                                  ? CodeLockColor.white.withValues(alpha: 0.22)
                                  : accent,
                            ),
                            onTap: () =>
                                controller.authenticateWithBiometrics(context),
                          )
                        : _KeypadButton(
                            key: const ValueKey<String>('clear_keypad_button'),
                            size: buttonSize,
                            verticalPadding: rowGap,
                            digit: "",
                            semanticLabel: "Clear passcode",
                            isLocked: isLocked,
                            isActionKey: true,
                            accent: accent,
                            customChild: Icon(
                              Icons.refresh_rounded,
                              size: 24,
                              color: enteredPin.isNotEmpty && !isLocked
                                  ? accent
                                  : CodeLockColor.white.withValues(
                                      alpha: isLocked ? 0.22 : 0.45),
                            ),
                            onTap: _onClearPressed,
                          );
                  },
                ),
              ),
              _buildDigitCell(
                digit: "0",
                letters: "+",
                buttonSize: buttonSize,
                rowGap: rowGap,
                isLocked: isLocked,
                accent: accent,
              ),
              Expanded(
                child: ValueListenableBuilder<String>(
                  valueListenable: _pinNotifier,
                  builder: (context, enteredPin, _) {
                    return _KeypadButton(
                      key: const ValueKey<String>('backspace_keypad_button'),
                      size: buttonSize,
                      verticalPadding: rowGap,
                      digit: "",
                      semanticLabel: "Backspace",
                      isLocked: isLocked,
                      isActionKey: true,
                      accent: accent,
                      customChild: Icon(
                        Icons.backspace_outlined,
                        size: 23,
                        color: enteredPin.isNotEmpty && !isLocked
                            ? CodeLockColor.white
                            : CodeLockColor.white
                                .withValues(alpha: isLocked ? 0.22 : 0.55),
                      ),
                      onTap: _onBackspacePressed,
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
      ),
    );
  }
}

class _KeypadButton extends StatefulWidget {
  final double size;
  final double verticalPadding;
  final String digit;
  final String? letters;
  final Widget? customChild;
  final String? semanticLabel;
  final bool isLocked;
  final bool isActionKey;
  final bool isHighlighted;
  final Color accent;
  final VoidCallback onTap;

  const _KeypadButton({
    super.key,
    required this.size,
    required this.verticalPadding,
    required this.digit,
    this.letters,
    this.customChild,
    this.semanticLabel,
    required this.isLocked,
    this.isActionKey = false,
    this.isHighlighted = false,
    required this.accent,
    required this.onTap,
  });

  @override
  State<_KeypadButton> createState() => _KeypadButtonState();
}

class _KeypadButtonState extends State<_KeypadButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pressController;
  int? _activePointer;

  @override
  void initState() {
    super.initState();
    _pressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 110),
    );
  }

  @override
  void didUpdateWidget(covariant _KeypadButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isLocked && !oldWidget.isLocked) {
      _activePointer = null;
      _pressController.value = 0.0;
    }
  }

  @override
  void dispose() {
    _pressController.dispose();
    super.dispose();
  }

  void _handlePointerDown(PointerDownEvent event) {
    if (widget.isLocked) return;
    if (_activePointer != null && _activePointer != event.pointer) return;
    _activePointer = event.pointer;
    // Snap immediately to full highlight on touch down for zero-lag feedback.
    _pressController.value = 1.0;
    widget.onTap();
  }

  void _handlePointerEnd(int pointer) {
    if (pointer != _activePointer) return;
    _activePointer = null;
    if (mounted) {
      _pressController.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool disabled = widget.isLocked;
    final Color baseBorderColor = disabled
        ? CodeLockColor.glassBorder.withValues(alpha: 0.4)
        : (widget.isHighlighted
            ? widget.accent.withValues(alpha: 0.42)
            : CodeLockColor.glassBorder);

    return Semantics(
      button: true,
      enabled: !disabled,
      label: widget.semanticLabel ?? widget.digit,
      onTap: disabled ? null : widget.onTap,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: disabled ? null : _handlePointerDown,
        onPointerUp: (event) => _handlePointerEnd(event.pointer),
        onPointerCancel: (event) => _handlePointerEnd(event.pointer),
        child: SizedBox(
          height: widget.size + widget.verticalPadding,
          child: Center(
            child: AnimatedBuilder(
              animation: _pressController,
              builder: (context, child) {
                final double t = disabled ? 0.0 : _pressController.value;
                final Color borderColor = Color.lerp(
                  baseBorderColor,
                  widget.accent.withValues(alpha: 0.55),
                  t,
                )!;
                final Color pressTint = widget.accent.withValues(
                  alpha: (CodeLockColor.isDark ? 0.22 : 0.14) * t,
                );

                return Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: disabled || widget.isActionKey
                        ? null
                        : LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              CodeLockColor.cardGradientStart,
                              CodeLockColor.cardGradientEnd,
                            ],
                          ),
                    color: disabled
                        ? CodeLockColor.glassBg.withValues(alpha: 0.45)
                        : (widget.isHighlighted
                            ? widget.accent.withValues(alpha: 0.13)
                            : (widget.isActionKey
                                ? CodeLockColor.glassBg.withValues(alpha: 0.72)
                                : null)),
                    border: Border.all(
                      color: borderColor,
                      width: 1.2,
                    ),
                    boxShadow: disabled
                        ? const []
                        : [
                            BoxShadow(
                              color: CodeLockColor.isDark
                                  ? Colors.black.withValues(alpha: 0.25)
                                  : const Color(0xFF0F172A)
                                      .withValues(alpha: 0.05),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: pressTint,
                    ),
                    child: child,
                  ),
                );
              },
              child: Center(
                child: widget.customChild ??
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          widget.digit,
                          style: TextStyle(
                            fontSize: widget.size < 60 ? 22 : 26,
                            fontWeight: FontWeight.w700,
                            color: disabled
                                ? CodeLockColor.white.withValues(alpha: 0.25)
                                : CodeLockColor.white,
                            height: 1.1,
                          ),
                        ),
                        if (widget.letters != null) ...[
                          const SizedBox(height: 1),
                          Text(
                            widget.letters!,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                              color: disabled
                                  ? CodeLockColor.white.withValues(alpha: 0.15)
                                  : CodeLockColor.infoText,
                              letterSpacing: 1.3,
                            ),
                          ),
                        ],
                      ],
                    ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
