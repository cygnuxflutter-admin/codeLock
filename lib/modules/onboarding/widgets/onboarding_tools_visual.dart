import 'dart:math' as math;
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:flutter/material.dart';

/// Animated visual showcase for the 4th tour step highlighting CodeLock's
/// built-in Password Generator, Security Health Audit, and Encrypted Backups.
class OnboardingToolsVisual extends StatefulWidget {
  const OnboardingToolsVisual({Key? key}) : super(key: key);

  @override
  State<OnboardingToolsVisual> createState() => _OnboardingToolsVisualState();
}

class _OnboardingToolsVisualState extends State<OnboardingToolsVisual>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 300,
        height: 290,
        child: AnimatedBuilder(
          animation: _floatController,
          builder: (context, _) {
            final t = _floatController.value;
            final dy1 = math.sin(t * math.pi) * 4.0;
            final dy2 = math.cos(t * math.pi) * 4.0;

            return Stack(
              alignment: Alignment.center,
              children: [
                // Ambient glow
                Container(
                  width: 210,
                  height: 190,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: CodeLockColor.accentVibrant
                            .withValues(alpha: 0.18),
                        blurRadius: 45,
                        spreadRadius: 12,
                      ),
                    ],
                  ),
                ),

                Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Tool 1: Password Generator
                    Transform.translate(
                      offset: Offset(0, -dy1 * 0.5),
                      child: _buildToolCard(
                        icon: Icons.vpn_key_rounded,
                        color: CodeLockColor.accentVibrant,
                        title: "Password Generator",
                        subtitle: "xK9#mP2!qL • Strong",
                        badgeText: "GENERATE",
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Tool 2: Security Audit
                    _buildToolCard(
                      icon: Icons.health_and_safety_rounded,
                      color: CodeLockColor.accentSecondary,
                      title: "Security Health Audit",
                      subtitle: "Detect weak or reused passwords",
                      badgeText: "SCAN",
                    ),
                    const SizedBox(height: 8),

                    // Tool 3: Cloud & Local Backup
                    Transform.translate(
                      offset: Offset(0, dy2 * 0.5),
                      child: _buildToolCard(
                        icon: Icons.cloud_upload_rounded,
                        color: CodeLockColor.accentBlue,
                        title: "Encrypted Backup",
                        subtitle: "Google Drive & offline .cdlk file",
                        badgeText: "SAFE",
                      ),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildToolCard({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required String badgeText,
  }) {
    return Container(
      width: 280,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withValues(alpha: 0.35),
          width: 1.3,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F172A).withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: color),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: CodeLockColor.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: CodeLockColor.infoText,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              badgeText,
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
