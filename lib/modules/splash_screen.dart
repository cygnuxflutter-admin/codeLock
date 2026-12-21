import 'dart:async';
import 'dart:math' as math;
import 'package:code_lock/services/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../app_routes.dart';
import '../custom/colors/code_lock_color.dart';
import '../services/ad_service.dart';
import '../services/app_open_manager.dart';
import '../services/network_security_service.dart';
import '../services/remote_config_service.dart';
import '../services/update_service.dart';
import '../widget/code_lock_force_update_dialog.dart';

/// Production-grade SplashScreen with orbital security rings, breathing halo,
/// cold-start App Open Ad management, smart timeout buffering, and fallback.
class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late AnimationController _orbitController;
  late AnimationController _pulseController;

  late Animation<double> _logoScale;
  late Animation<double> _glowOpacity;
  late Animation<double> _titleOpacity;
  late Animation<Offset> _titleOffset;
  late Animation<double> _subtitleOpacity;
  late Animation<double> _badgeOpacity;

  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();

    // Mark splash screen as active in AppOpenManager
    AppOpenManager.instance.setSplashScreenActive(true);

    _setupAnimations();
    _startColdStartFlow();
  }

  void _setupAnimations() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);

    // 0.08 to 0.42: Logo Spring Scale
    _logoScale = Tween<double>(begin: 0.2, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.08, 0.42, curve: Curves.easeOutBack),
      ),
    );

    // Ambient halo opacity
    _glowOpacity = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeIn)),
        weight: 55,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.78)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 45,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.25, 1.0),
      ),
    );

    // Title Entrance
    _titleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.40, 0.65, curve: Curves.easeIn),
      ),
    );
    _titleOffset =
        Tween<Offset>(begin: const Offset(0, 0.25), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.40, 0.65, curve: Curves.easeOutCubic),
      ),
    );

    // Subtitle & bottom badge entrance
    _subtitleOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.58, 0.82, curve: Curves.easeIn),
      ),
    );

    _badgeOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: const Interval(0.72, 0.96, curve: Curves.easeOut),
      ),
    );

    _animationController.forward();
  }

  void _startColdStartFlow() {
    // Wait for initial branding animation to settle before launching ad
    Future.delayed(const Duration(milliseconds: 2200), () async {
      if (!mounted) return;

      // Verify network connectivity and ad blocker status
      await NetworkSecurityService.instance
          .ensureConnectionAndNoAdBlocker(context);
      if (!mounted) return;

      // 1. Check for Force Update or Flexible Update from Firebase
      final updateDetails = await UpdateService.instance.checkForUpdate();
      if (!mounted) return;

      if (updateDetails.isMandatory) {
        // App version is below minimum required version: halt cold start ads and present non-dismissible dialog
        AppOpenManager.instance.setSplashScreenActive(false);
        await CodeLockForceUpdateDialog.show(context, details: updateDetails);
        return;
      } else if (updateDetails.hasUpdate) {
        // Optional flexible update available: present update dialog with 'Maybe Later' option
        AppOpenManager.instance.setSplashScreenActive(false);
        await CodeLockForceUpdateDialog.show(context, details: updateDetails);
        if (!mounted) return;
        _navigateToNextScreen();
        return;
      }

      // 2. Smart Timeout Buffer from Remote Config (Default 5s)
      final timeoutDuration = Duration(
        seconds: RemoteConfigService.instance.splashTimeoutSeconds,
      );

      // Trigger Cold-Start App Open Ad Flow
      AppOpenManager.instance.showSplashAdWithTimeout(
        timeout: timeoutDuration,
        onProceed: _navigateToNextScreen,
        onFallbackInterstitial: _showFallbackInterstitial,
      );
    });
  }

  /// Fallback handler when App Open Ad is unavailable/timed out
  void _showFallbackInterstitial() {
    if (!mounted || _isNavigating) return;

    if (Get.isRegistered<AdService>() &&
        AdService.to.interstitialManager.isCached) {
      AdService.to.interstitialManager.showDirectInterstitial(
        screenName: 'splash_screen',
        onProceed: _navigateToNextScreen,
      );
    } else {
      _navigateToNextScreen();
    }
  }

  /// Clean navigation away from Splash Screen
  void _navigateToNextScreen() {
    if (!mounted || _isNavigating) return;
    _isNavigating = true;

    // Conclude cold start status in manager
    AppOpenManager.instance.setSplashScreenActive(false);

    // Navigate to next screen (Loading / Main Screen)
    Get.offAndToNamed(AppRoutes.LoadingScreen);
  }

  @override
  void dispose() {
    AppOpenManager.instance.setSplashScreenActive(false);
    _animationController.dispose();
    _orbitController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final themeController = ThemeController.instance;

    return Obx(() {
      themeController.themeVersion.value;
      final Color accent = CodeLockColor.accentVibrant;
      final Color secondary = CodeLockColor.accentSecondary;

      return Scaffold(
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
              // Subtle ambient top-right accent orb
              Positioned(
                top: -90,
                right: -70,
                child: Container(
                  width: 260,
                  height: 260,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        accent.withValues(alpha: CodeLockColor.isDark ? 0.16 : 0.12),
                        accent.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),

              // Subtle ambient bottom-left cyan orb
              Positioned(
                bottom: -100,
                left: -80,
                child: Container(
                  width: 280,
                  height: 280,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        secondary.withValues(
                            alpha: CodeLockColor.isDark ? 0.14 : 0.10),
                        secondary.withValues(alpha: 0.0),
                      ],
                    ),
                  ),
                ),
              ),

              SafeArea(
                child: AnimatedBuilder(
                  animation: Listenable.merge([
                    _animationController,
                    _orbitController,
                    _pulseController,
                  ]),
                  builder: (context, child) {
                    final double pulse = 0.94 + (_pulseController.value * 0.12);

                    return Column(
                      children: [
                        const Spacer(flex: 3),

                        // Orbital Rings + Frosted Squircle Logo
                        Center(
                          child: SizedBox(
                            width: 210,
                            height: 210,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                // Rotating security orbital rings
                                CustomPaint(
                                  size: const Size(210, 210),
                                  painter: _SplashOrbitPainter(
                                    rotation:
                                        _orbitController.value * 2 * math.pi,
                                    accent: accent,
                                    secondary: secondary,
                                    ringOpacity: _glowOpacity.value,
                                  ),
                                ),

                                // Breathing glow aura
                                Transform.scale(
                                  scale: _logoScale.value * pulse,
                                  child: Container(
                                    width: 132,
                                    height: 132,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(34),
                                      boxShadow: [
                                        BoxShadow(
                                          color: accent.withValues(
                                              alpha:
                                                  0.28 * _glowOpacity.value),
                                          blurRadius: 34,
                                          spreadRadius: 4,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // Logo Pedestal
                                Transform.scale(
                                  scale: _logoScale.value,
                                  child: Container(
                                    height: 116,
                                    width: 116,
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: CodeLockColor.glassBg,
                                      borderRadius: BorderRadius.circular(32),
                                      border: Border.all(
                                        color: accent.withValues(alpha: 0.35),
                                        width: 1.8,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                              alpha: CodeLockColor.isDark
                                                  ? 0.35
                                                  : 0.08),
                                          blurRadius: 24,
                                          offset: const Offset(0, 10),
                                        ),
                                      ],
                                    ),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(25),
                                      child: Image.asset(
                                        'assets/AppIcon/logo2.png',
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 26),

                        // Application Title Wordmark
                        SlideTransition(
                          position: _titleOffset,
                          child: Opacity(
                            opacity: _titleOpacity.value,
                            child: RichText(
                              textScaler: MediaQuery.textScalerOf(context),
                              text: TextSpan(
                                style: DefaultTextStyle.of(context).style,
                                children: [
                                  TextSpan(
                                    text: 'CODE ',
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 2.2,
                                      color: CodeLockColor.white,
                                    ),
                                  ),
                                  TextSpan(
                                    text: 'LOCK',
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 2.2,
                                      color: accent,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),

                        // Tagline
                        Opacity(
                          opacity: _subtitleOpacity.value,
                          child: Text(
                            'Secure Vault • Encrypted • Private',
                            style: TextStyle(
                              color: CodeLockColor.infoText,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Sleek AES-256 Encryption Pill
                        Opacity(
                          opacity: _badgeOpacity.value,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: CodeLockColor.glassBg,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.28),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.verified_user_rounded,
                                  size: 15,
                                  color: accent,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'AES-256 MILITARY GRADE',
                                  style: TextStyle(
                                    color: CodeLockColor.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const Spacer(flex: 3),

                        // Bottom Animated Pulse Indicator
                        Opacity(
                          opacity: _badgeOpacity.value,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _AnimatedPulseDot(
                                phase: _orbitController.value,
                                offset: 0.0,
                                color: accent,
                              ),
                              const SizedBox(width: 6),
                              _AnimatedPulseDot(
                                phase: _orbitController.value,
                                offset: 0.25,
                                color: accent,
                              ),
                              const SizedBox(width: 6),
                              _AnimatedPulseDot(
                                phase: _orbitController.value,
                                offset: 0.5,
                                color: accent,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 28),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      );
    });
  }
}

class _AnimatedPulseDot extends StatelessWidget {
  final double phase;
  final double offset;
  final Color color;

  const _AnimatedPulseDot({
    required this.phase,
    required this.offset,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final wave =
        (math.sin((phase * 2 * math.pi * 3) - (offset * 2 * math.pi)) + 1) / 2;
    return Container(
      width: 6 + (wave * 4),
      height: 6,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.3 + (wave * 0.7)),
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }
}

class _SplashOrbitPainter extends CustomPainter {
  final double rotation;
  final Color accent;
  final Color secondary;
  final double ringOpacity;

  _SplashOrbitPainter({
    required this.rotation,
    required this.accent,
    required this.secondary,
    required this.ringOpacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (ringOpacity <= 0.01) return;

    final center = Offset(size.width / 2, size.height / 2);
    final outerRadius = size.width * 0.45;
    final innerRadius = size.width * 0.36;

    // Faint outer static track
    final trackPaint = Paint()
      ..color = accent.withValues(alpha: 0.12 * ringOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, outerRadius, trackPaint);

    // Rotating dashed/arc outer ring
    final outerArcPaint = Paint()
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: math.pi,
        colors: [
          accent.withValues(alpha: 0.0),
          accent.withValues(alpha: 0.65 * ringOpacity),
        ],
        transform: GradientRotation(rotation),
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2.2;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outerRadius),
      rotation,
      math.pi * 0.75,
      false,
      outerArcPaint,
    );

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: outerRadius),
      rotation + math.pi,
      math.pi * 0.55,
      false,
      outerArcPaint,
    );

    // Counter-rotating inner ring
    final innerArcPaint = Paint()
      ..color = secondary.withValues(alpha: 0.45 * ringOpacity)
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: innerRadius),
      -rotation * 1.3,
      math.pi * 0.65,
      false,
      innerArcPaint,
    );

    // Glowing satellite dot on outer arc tip
    final dotAngle = rotation + math.pi * 0.75;
    final dotOffset = Offset(
      center.dx + outerRadius * math.cos(dotAngle),
      center.dy + outerRadius * math.sin(dotAngle),
    );
    final dotPaint = Paint()
      ..color = accent.withValues(alpha: 0.9 * ringOpacity);
    canvas.drawCircle(dotOffset, 3.5, dotPaint);
  }

  @override
  bool shouldRepaint(covariant _SplashOrbitPainter oldDelegate) =>
      oldDelegate.rotation != rotation ||
      oldDelegate.ringOpacity != ringOpacity ||
      oldDelegate.accent != accent;
}
