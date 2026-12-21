import 'dart:math' as math;
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:flutter/material.dart';

class OnboardingSecurityVisual extends StatefulWidget {
  const OnboardingSecurityVisual({Key? key}) : super(key: key);

  @override
  State<OnboardingSecurityVisual> createState() => _OnboardingSecurityVisualState();
}

class _OnboardingSecurityVisualState extends State<OnboardingSecurityVisual>
    with TickerProviderStateMixin {
  late AnimationController _radarController;
  late AnimationController _orbitController;
  late AnimationController _pulseController;
  late Animation<double> _pulseScale;

  @override
  void initState() {
    super.initState();

    // 1. Radar wave pulse
    _radarController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();

    // 2. Orbital particle rotation
    _orbitController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 4000),
    )..repeat();

    // 3. Shield breathing pulse
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);

    _pulseScale = Tween<double>(begin: 0.96, end: 1.04).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _radarController.dispose();
    _orbitController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 280,
        height: 280,
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _radarController,
            _orbitController,
            _pulseController,
          ]),
          builder: (context, child) {
            return Stack(
              alignment: Alignment.center,
              children: [
                // 1. Expanding Radar Waves CustomPainter
                CustomPaint(
                  size: const Size(280, 280),
                  painter: _RadarWavesPainter(
                    progress: _radarController.value,
                    color: CodeLockColor.accentVibrant,
                  ),
                ),

                // 2. Tilted Orbit Track 1
                Transform.rotate(
                  angle: -0.35,
                  child: Container(
                    width: 230,
                    height: 100,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(115),
                      border: Border.all(
                        color: CodeLockColor.accentSecondary.withValues(alpha: 0.18),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),

                // 3. Tilted Orbit Track 2
                Transform.rotate(
                  angle: 0.35,
                  child: Container(
                    width: 220,
                    height: 95,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(110),
                      border: Border.all(
                        color: CodeLockColor.accentVibrant.withValues(alpha: 0.15),
                        width: 1.5,
                      ),
                    ),
                  ),
                ),

                // 4. Orbiting Particles along elliptical path
                _buildOrbitingNode(
                  angleOffset: 0,
                  rotationAngle: -0.35,
                  rx: 115,
                  ry: 50,
                  icon: Icons.key_rounded,
                  color: CodeLockColor.accentGradientStart,
                ),
                _buildOrbitingNode(
                  angleOffset: math.pi,
                  rotationAngle: -0.35,
                  rx: 115,
                  ry: 50,
                  icon: Icons.verified_user_rounded,
                  color: CodeLockColor.accentSecondary,
                ),
                _buildOrbitingNode(
                  angleOffset: math.pi / 2,
                  rotationAngle: 0.35,
                  rx: 110,
                  ry: 47,
                  icon: Icons.lock_outline_rounded,
                  color: CodeLockColor.accentAmber,
                ),

                // 5. Ambient Glowing Core
                Transform.scale(
                  scale: _pulseScale.value,
                  child: Container(
                    width: 130,
                    height: 130,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: CodeLockColor.accentVibrant.withValues(alpha: 0.35),
                          blurRadius: 40,
                          spreadRadius: 8,
                        ),
                      ],
                    ),
                  ),
                ),

                // 6. Central Layered Shield
                Transform.scale(
                  scale: _pulseScale.value,
                  child: Container(
                    width: 120,
                    height: 130,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(32),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          CodeLockColor.accentGradientStart,
                          CodeLockColor.accentGradientEnd,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.25),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Subtle inner shield ring
                        Icon(
                          Icons.shield_rounded,
                          size: 78,
                          color: Colors.white.withValues(alpha: 0.92),
                        ),
                        // Padlock inside shield
                        Positioned(
                          top: 48,
                          child: Icon(
                            Icons.lock_rounded,
                            size: 32,
                            color: CodeLockColor.accentGradientEnd,
                          ),
                        ),
                        // AES-256 mini badge on bottom of shield
                        Positioned(
                          bottom: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: const Text(
                              "AES-256",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrbitingNode({
    required double angleOffset,
    required double rotationAngle,
    required double rx,
    required double ry,
    required IconData icon,
    required Color color,
  }) {
    final theta = _orbitController.value * 2 * math.pi + angleOffset;
    final x = rx * math.cos(theta);
    final y = ry * math.sin(theta);

    // Apply 2D rotation of ellipse
    final rotatedX = x * math.cos(rotationAngle) - y * math.sin(rotationAngle);
    final rotatedY = x * math.sin(rotationAngle) + y * math.cos(rotationAngle);

    return Transform.translate(
      offset: Offset(rotatedX, rotatedY),
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: CodeLockColor.glassBg,
          border: Border.all(color: color, width: 1.5),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.4),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(icon, size: 14, color: color),
      ),
    );
  }
}

class _RadarWavesPainter extends CustomPainter {
  final double progress;
  final Color color;

  _RadarWavesPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    // Draw 3 staggered expanding wave rings
    for (int i = 0; i < 3; i++) {
      final p = (progress + (i * 0.33)) % 1.0;
      final currentRadius = 60 + (p * (maxRadius - 60));
      final opacity = (1.0 - p).clamp(0.0, 1.0) * 0.35;

      final paint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;

      canvas.drawCircle(center, currentRadius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _RadarWavesPainter oldDelegate) => true;
}
