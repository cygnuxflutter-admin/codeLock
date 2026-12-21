import 'dart:async';
import 'dart:math' as math;
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/enums.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/network_security_service.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:code_lock/widget/code_lock_banner_ad.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class LoadingScreen extends StatefulWidget {
  const LoadingScreen({Key? key}) : super(key: key);

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen>
    with TickerProviderStateMixin {
  // 1. Progress Controller (1% to 100%)
  late AnimationController _progressController;
  late Animation<double> _progressAnimation;

  // 2. Liquid Wave & Scanner Motion Controller
  late AnimationController _waveController;

  // 3. Shackle Unlock Animation Controller (plays at 100%)
  late AnimationController _unlockController;
  late Animation<double> _shackleLiftAnimation;
  late Animation<double> _shackleRotateAnimation;

  // 4. Subtle Pulse for finished state
  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  int _currentPercent = 1;
  String _statusText = "Securing your vault...";
  bool _isUnlocked = false;

  @override
  void initState() {
    super.initState();

    // Liquid wave & orbital sweep animation
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    // Glow pulse
    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _glowAnimation = Tween<double>(begin: 0.96, end: 1.06).animate(
      CurvedAnimation(parent: _glowController, curve: Curves.easeInOut),
    );

    // Shackle unlock animation (lifts up and rotates slightly)
    _unlockController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    _shackleLiftAnimation = Tween<double>(begin: 0.0, end: -11.0).animate(
      CurvedAnimation(
        parent: _unlockController,
        curve: Curves.easeOutBack,
      ),
    );

    _shackleRotateAnimation = Tween<double>(begin: 0.0, end: -0.17).animate(
      CurvedAnimation(
        parent: _unlockController,
        curve: Curves.easeOutBack,
      ),
    );

    // Progress 1% to 100%
    _progressController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );

    _progressAnimation = Tween<double>(begin: 0.01, end: 1.0).animate(
      CurvedAnimation(
        parent: _progressController,
        curve: Curves.easeInOutCubic,
      ),
    );

    _progressController.addListener(() {
      final percent = (_progressAnimation.value * 100).clamp(1, 100).toInt();
      if (percent != _currentPercent) {
        setState(() {
          _currentPercent = percent;
          _updateStatus(percent);
        });
      }
    });

    _progressController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _isUnlocked = true;
          _statusText = "Vault Ready • Access Granted!";
        });

        // Trigger padlock shackle spring open
        _unlockController.forward();

        // Delay and navigate to next screen
        Future.delayed(const Duration(milliseconds: 700), () async {
          if (!mounted) return;
          await NetworkSecurityService.instance
              .ensureConnectionAndNoAdBlocker(context);
          if (!mounted) return;
          _navigateToNextScreen();
        });
      }
    });

    // Start progress
    _progressController.forward();
  }

  void _updateStatus(int percent) {
    if (percent < 30) {
      _statusText = "Initializing secure storage...";
    } else if (percent < 60) {
      _statusText = "Encrypting local database...";
    } else if (percent < 85) {
      _statusText = "Verifying safety protocols...";
    } else if (percent < 100) {
      _statusText = "Almost ready...";
    }
  }

  void _navigateToNextScreen() {
    if (LocalData.getIsLogin == false || LocalData.getIsLogin == null) {
      if (!LocalData.getIsOnboardingDone) {
        dashBoardMenu.value = DashBoardMenu.startScreen;
        Get.offAndToNamed(AppRoutes.OnboardingScreen);
      } else {
        dashBoardMenu.value = DashBoardMenu.startScreen;
        Get.offAndToNamed(AppRoutes.StartScreen);
      }
    } else {
      dashBoardMenu.value = DashBoardMenu.masterPassword;
      Get.offAndToNamed(AppRoutes.MasterPassword);
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    _waveController.dispose();
    _unlockController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeController = ThemeController.instance;

    return Obx(() {
      themeController.themeVersion.value;

      final bgColors = [
        CodeLockColor.bgGradientStart,
        CodeLockColor.bgGradientEnd,
      ];

      final textColor = CodeLockColor.white;
      final subtextColor = CodeLockColor.infoText;
      final cardBg = CodeLockColor.cardGradientStart.withValues(alpha: 0.94);
      final cardBorder = CodeLockColor.glassBorder;
      final accent = CodeLockColor.accentVibrant;
      final secondary = CodeLockColor.accentSecondary;

      return PopScope(
        canPop: false,
        child: Scaffold(
          bottomNavigationBar: const SafeArea(
            top: false,
            child: CodeLockBannerAd(screenName: 'loading_screen'),
          ),
          body: Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: bgColors,
              ),
            ),
            child: Stack(
              children: [
                // Ambient radial glow behind centerpiece
                Positioned.fill(
                  child: Align(
                    alignment: const Alignment(0, -0.35),
                    child: Container(
                      width: 300,
                      height: 300,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accent.withValues(
                                alpha: CodeLockColor.isDark ? 0.16 : 0.10),
                            accent.withValues(alpha: 0.0),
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
                        physics: const BouncingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minWidth: constraints.maxWidth,
                            minHeight: constraints.maxHeight,
                          ),
                          child: IntrinsicHeight(
                            child: Center(
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 480),
                                child: SizedBox(
                                  width: constraints.maxWidth,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 24),
                              child: Column(
                      children: [
                        const Spacer(flex: 2),

                        // ==========================================
                        // 1. ORBITAL DIAL + GLASS LIQUID VAULT PADLOCK
                        // ==========================================
                        Center(
                          child: SizedBox(
                            width: 244,
                            height: 244,
                            child: AnimatedBuilder(
                              animation: Listenable.merge([
                                _waveController,
                                _progressController,
                                _unlockController,
                                _glowController,
                              ]),
                              builder: (context, child) {
                                return Stack(
                                  alignment: Alignment.center,
                                  clipBehavior: Clip.none,
                                  children: [
                                    // Precision Orbital Dial Ring
                                    CustomPaint(
                                      size: const Size(244, 244),
                                      painter: _VaultDialPainter(
                                        progress: _progressAnimation.value,
                                        sweepPhase: _waveController.value,
                                        accent: accent,
                                        secondary: secondary,
                                        trackColor: CodeLockColor.white
                                            .withValues(alpha: 0.08),
                                      ),
                                    ),

                                    // Breathing glow behind padlock
                                    Transform.scale(
                                      scale: _isUnlocked
                                          ? _glowAnimation.value
                                          : 1.0,
                                      child: Container(
                                        width: 130,
                                        height: 130,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: accent.withValues(
                                                  alpha: _isUnlocked
                                                      ? 0.28
                                                      : 0.16),
                                              blurRadius: 30,
                                              spreadRadius: 6,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),

                                    // Padlock assembly centered inside dial with generous top clearance
                                    SizedBox(
                                      width: 126,
                                      height: 162,
                                      child: Stack(
                                        alignment: Alignment.center,
                                        clipBehavior: Clip.none,
                                        children: [
                                          // A. Animated Open-U Shackle (left hinge stays anchored, right leg pops clear)
                                          Positioned(
                                            top: 18 + _shackleLiftAnimation.value,
                                            child: Transform.rotate(
                                              key: const Key('loading_padlock_shackle'),
                                              angle:
                                                  _shackleRotateAnimation.value,
                                              alignment: Alignment.bottomLeft,
                                              child: CustomPaint(
                                                size: const Size(56, 64),
                                                painter: _PadlockShacklePainter(
                                                  color: _isUnlocked
                                                      ? accent
                                                      : (CodeLockColor.isDark
                                                          ? const Color(
                                                              0xFF94A3B8)
                                                          : const Color(
                                                              0xFF64748B)),
                                                  strokeWidth: 9.0,
                                                ),
                                              ),
                                            ),
                                          ),

                                          // B. Padlock Body with Dual Liquid Waves
                                          Positioned(
                                            bottom: 6,
                                            child: Container(
                                              width: 96,
                                              height: 92,
                                              decoration: BoxDecoration(
                                                color: cardBg,
                                                borderRadius:
                                                    BorderRadius.circular(25),
                                                border: Border.all(
                                                  color: _isUnlocked
                                                      ? accent.withValues(
                                                          alpha: 0.65)
                                                      : cardBorder,
                                                  width: 2.0,
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(
                                                            alpha: CodeLockColor
                                                                    .isDark
                                                                ? 0.35
                                                                : 0.10),
                                                    blurRadius: 18,
                                                    offset: const Offset(0, 8),
                                                  ),
                                                ],
                                              ),
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(23),
                                                child: Stack(
                                                  alignment: Alignment.center,
                                                  children: [
                                                    // Liquid Waves
                                                    CustomPaint(
                                                      size: const Size(96, 92),
                                                      painter:
                                                          _LiquidWavePainter(
                                                        progress:
                                                            _progressAnimation
                                                                .value,
                                                        wavePhase:
                                                            _waveController
                                                                    .value *
                                                                2 *
                                                                math.pi,
                                                        startColor: secondary,
                                                        endColor: accent,
                                                      ),
                                                    ),

                                                    // Subtle top-left glass specular highlight
                                                    Positioned(
                                                      top: 8,
                                                      left: 10,
                                                      child: Container(
                                                        width: 26,
                                                        height: 7,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: Colors.white
                                                              .withValues(
                                                                  alpha: 0.22),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(6),
                                                        ),
                                                      ),
                                                    ),

                                                    // Center Keyhole / Checkmark Icon
                                                    AnimatedSwitcher(
                                                      duration: const Duration(
                                                          milliseconds: 300),
                                                      transitionBuilder:
                                                          (child, anim) =>
                                                              ScaleTransition(
                                                        scale: anim,
                                                        child: child,
                                                      ),
                                                      child: _isUnlocked
                                                          ? const Icon(
                                                              Icons
                                                                  .check_rounded,
                                                              key: ValueKey(
                                                                  "check"),
                                                              size: 38,
                                                              color:
                                                                  Colors.white,
                                                            )
                                                          : Column(
                                                              key:
                                                                  const ValueKey(
                                                                      "keyhole"),
                                                              mainAxisAlignment:
                                                                  MainAxisAlignment
                                                                      .center,
                                                              children: [
                                                                Container(
                                                                  width: 12,
                                                                  height: 12,
                                                                  decoration:
                                                                      BoxDecoration(
                                                                    shape: BoxShape
                                                                        .circle,
                                                                    color: Colors
                                                                        .white
                                                                        .withValues(
                                                                            alpha:
                                                                                0.92),
                                                                  ),
                                                                ),
                                                                Container(
                                                                  width: 5.0,
                                                                  height: 13,
                                                                  decoration:
                                                                      BoxDecoration(
                                                                    color: Colors
                                                                        .white
                                                                        .withValues(
                                                                            alpha:
                                                                                0.92),
                                                                    borderRadius:
                                                                        const BorderRadius
                                                                            .only(
                                                                      bottomLeft:
                                                                          Radius.circular(
                                                                              3),
                                                                      bottomRight:
                                                                          Radius.circular(
                                                                              3),
                                                                    ),
                                                                  ),
                                                                ),
                                                              ],
                                                            ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),

                        const Spacer(flex: 1),

                        // ==========================================
                        // 2. PERCENTAGE & BRAND WORDMARK
                        // ==========================================
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              "$_currentPercent",
                              style: TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1.0,
                                color: textColor,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                            const SizedBox(width: 2),
                            Text(
                              "%",
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: accent,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 6),

                        RichText(
                          textScaler: MediaQuery.textScalerOf(context),
                          text: TextSpan(
                            style: DefaultTextStyle.of(context).style,
                            children: [
                              TextSpan(
                                text: "CODE ",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.0,
                                  color: textColor,
                                ),
                              ),
                              TextSpan(
                                text: "LOCK",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 2.0,
                                  color: accent,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 22),

                        // ==========================================
                        // 3. SLEEK PROGRESS CAPSULE + STAGE CHIPS
                        // ==========================================
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Container(
                            height: 8,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: CodeLockColor.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                return Align(
                                  alignment: Alignment.centerLeft,
                                  child: AnimatedContainer(
                                    duration: const Duration(milliseconds: 50),
                                    width: constraints.maxWidth *
                                        (_currentPercent / 100.0),
                                    height: double.infinity,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(10),
                                      gradient: LinearGradient(
                                        colors: [
                                          secondary,
                                          accent,
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: accent.withValues(alpha: 0.45),
                                          blurRadius: 10,
                                          offset: const Offset(0, 2),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Dynamic Status Message
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 250),
                          child: Text(
                            _statusText,
                            key: ValueKey<String>(_statusText),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: _isUnlocked ? accent : subtextColor,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),

                        const SizedBox(height: 18),

                        // Live 3-Step Security Checklist Pills
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            _StageChip(
                              label: "Storage",
                              done: _currentPercent >= 30,
                              active: _currentPercent < 30,
                              accent: accent,
                            ),
                            _StageChip(
                              label: "AES-256",
                              done: _currentPercent >= 60,
                              active: _currentPercent >= 30 &&
                                  _currentPercent < 60,
                              accent: accent,
                            ),
                            _StageChip(
                              label: "Verify",
                              done: _isUnlocked || _currentPercent >= 85,
                              active: _currentPercent >= 60 &&
                                  _currentPercent < 85,
                              accent: accent,
                            ),
                          ],
                        ),

                        const Spacer(flex: 2),

                        // Bottom Security Pill
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 7),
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
                                Icons.lock_outline_rounded,
                                size: 14,
                                color: accent,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                "End-to-End Encrypted Vault",
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: subtextColor,
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),
                      ],
                    ),
                                    ),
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

class _StageChip extends StatelessWidget {
  final String label;
  final bool done;
  final bool active;
  final Color accent;

  const _StageChip({
    required this.label,
    required this.done,
    required this.active,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: done
            ? accent.withValues(alpha: 0.14)
            : (active
                ? CodeLockColor.glassBg
                : CodeLockColor.glassBg.withValues(alpha: 0.6)),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: done
              ? accent.withValues(alpha: 0.45)
              : (active
                  ? accent.withValues(alpha: 0.25)
                  : CodeLockColor.glassBorder),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            done
                ? Icons.check_circle_rounded
                : (active
                    ? Icons.sync_rounded
                    : Icons.radio_button_unchecked_rounded),
            size: 13,
            color: done
                ? accent
                : (active ? accent.withValues(alpha: 0.8) : CodeLockColor.hinttext),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: done || active ? FontWeight.w700 : FontWeight.w500,
              color: done
                  ? accent
                  : (active ? CodeLockColor.white : CodeLockColor.infoText),
            ),
          ),
        ],
      ),
    );
  }
}

// =========================================================================
// CUSTOM PAINTER: PRECISION ORBITAL PROGRESS DIAL
// =========================================================================

class _VaultDialPainter extends CustomPainter {
  final double progress;
  final double sweepPhase;
  final Color accent;
  final Color secondary;
  final Color trackColor;

  _VaultDialPainter({
    required this.progress,
    required this.sweepPhase,
    required this.accent,
    required this.secondary,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * 0.44;
    const startAngle = -math.pi / 2;

    // 1. Subtle dial tick marks around circumference
    const int tickCount = 36;
    for (int i = 0; i < tickCount; i++) {
      final angle = startAngle + (i / tickCount) * 2 * math.pi;
      final isMajor = i % 3 == 0;
      final tickProgress = i / tickCount;
      final bool isLit = tickProgress <= progress;

      final outer = radius + (isMajor ? 9 : 6);
      final inner = radius + 2;

      final p1 = Offset(
        center.dx + inner * math.cos(angle),
        center.dy + inner * math.sin(angle),
      );
      final p2 = Offset(
        center.dx + outer * math.cos(angle),
        center.dy + outer * math.sin(angle),
      );

      final tickPaint = Paint()
        ..color = isLit
            ? accent.withValues(alpha: isMajor ? 0.75 : 0.45)
            : trackColor
        ..strokeWidth = isMajor ? 2.0 : 1.2
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(p1, p2, tickPaint);
    }

    // 2. Background circular track
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0;
    canvas.drawCircle(center, radius - 4, trackPaint);

    // 3. Active gradient progress arc
    final sweepAngle = (progress.clamp(0.0, 1.0)) * 2 * math.pi;
    if (sweepAngle > 0.01) {
      final arcRect = Rect.fromCircle(center: center, radius: radius - 4);
      final progressPaint = Paint()
        ..shader = SweepGradient(
          startAngle: 0,
          endAngle: 2 * math.pi,
          colors: [secondary, accent, secondary],
          transform: const GradientRotation(startAngle),
        ).createShader(arcRect)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 5.5;

      canvas.drawArc(arcRect, startAngle, sweepAngle, false, progressPaint);

      // Glowing tip dot
      final tipAngle = startAngle + sweepAngle;
      final tip = Offset(
        center.dx + (radius - 4) * math.cos(tipAngle),
        center.dy + (radius - 4) * math.sin(tipAngle),
      );
      canvas.drawCircle(
        tip,
        6.5,
        Paint()..color = accent.withValues(alpha: 0.3),
      );
      canvas.drawCircle(
        tip,
        4.0,
        Paint()..color = Colors.white,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _VaultDialPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.sweepPhase != sweepPhase ||
      oldDelegate.accent != accent;
}

// =========================================================================
// CUSTOM PAINTER: LIQUID WAVE FILL
// =========================================================================

class _LiquidWavePainter extends CustomPainter {
  final double progress;
  final double wavePhase;
  final Color startColor;
  final Color endColor;

  _LiquidWavePainter({
    required this.progress,
    required this.wavePhase,
    required this.startColor,
    required this.endColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0) return;

    final width = size.width;
    final height = size.height;

    final baseWaterLevel = height * (1.0 - progress);
    final waveAmplitude = progress >= 0.98 ? 0.0 : 4.2;
    const waveFrequency = 1.25;

    // Back wave
    final backWavePath = Path()..moveTo(0, height);
    for (double x = 0; x <= width; x++) {
      final y = baseWaterLevel +
          waveAmplitude *
              math.sin((x / width * 2 * math.pi * waveFrequency) +
                  wavePhase +
                  math.pi / 2);
      backWavePath.lineTo(x, y);
    }
    backWavePath
      ..lineTo(width, height)
      ..close();

    final backWavePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomCenter,
        end: Alignment.topCenter,
        colors: [
          startColor.withValues(alpha: 0.42),
          endColor.withValues(alpha: 0.42),
        ],
      ).createShader(Rect.fromLTWH(0, 0, width, height));
    canvas.drawPath(backWavePath, backWavePaint);

    // Front wave
    final foreWavePath = Path()..moveTo(0, height);
    for (double x = 0; x <= width; x++) {
      final y = baseWaterLevel +
          waveAmplitude *
              math.sin((x / width * 2 * math.pi * waveFrequency) + wavePhase);
      foreWavePath.lineTo(x, y);
    }
    foreWavePath
      ..lineTo(width, height)
      ..close();

    final foreWavePaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.bottomLeft,
        end: Alignment.topRight,
        colors: [startColor, endColor],
      ).createShader(Rect.fromLTWH(0, 0, width, height));
    canvas.drawPath(foreWavePath, foreWavePaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidWavePainter oldDelegate) => true;
}

// =========================================================================
// CUSTOM PAINTER: OPEN-U PADLOCK SHACKLE
// =========================================================================

class _PadlockShacklePainter extends CustomPainter {
  final Color color;
  final double strokeWidth;

  const _PadlockShacklePainter({
    required this.color,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final halfStroke = strokeWidth / 2;
    final leftX = halfStroke;
    final rightX = size.width - halfStroke;
    final archRadius = (rightX - leftX) / 2;
    final archCenterY = halfStroke + archRadius;

    // Left leg stays deep inside the lock body as the hinge;
    // right leg is shorter so lifting + tilting pops it cleanly clear of the body.
    final leftBottomY = size.height - 3.0;
    const rightBottomY = 48.0;

    final shacklePath = Path()
      ..moveTo(leftX, leftBottomY)
      ..lineTo(leftX, archCenterY)
      ..arcTo(
        Rect.fromCircle(
          center: Offset(size.width / 2, archCenterY),
          radius: archRadius,
        ),
        math.pi,
        math.pi,
        false,
      )
      ..lineTo(rightX, rightBottomY);

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(shacklePath, paint);
  }

  @override
  bool shouldRepaint(covariant _PadlockShacklePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
