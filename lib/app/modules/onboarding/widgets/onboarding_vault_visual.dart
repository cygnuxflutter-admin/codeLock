import 'dart:math' as math;
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

class OnboardingVaultVisual extends StatefulWidget {
  const OnboardingVaultVisual({Key? key}) : super(key: key);

  @override
  State<OnboardingVaultVisual> createState() => _OnboardingVaultVisualState();
}

class _OnboardingVaultVisualState extends State<OnboardingVaultVisual>
    with SingleTickerProviderStateMixin {
  late AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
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
        height: 280,
        child: AnimatedBuilder(
          animation: _floatController,
          builder: (context, child) {
            final t = _floatController.value;
            // Smooth sine wave curves for staggered floating
            final offset1 = math.sin(t * math.pi) * 8.0;
            final offset2 = math.cos(t * math.pi) * 6.0;
            final offset3 = math.sin((t + 0.5) * math.pi) * 7.0;

            return Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.center,
              children: [
                // Background Ambient Glow
                Container(
                  width: 200,
                  height: 160,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: CodeLockColor.accentSecondary
                            .withValues(alpha: 0.2),
                        blurRadius: 40,
                        spreadRadius: 10,
                      ),
                    ],
                  ),
                ),

                // 1. Back Card: Secure Note / Document
                Positioned(
                  top: 30 + offset1,
                  child: Transform.rotate(
                    angle: -0.06,
                    child: Container(
                      width: 220,
                      height: 120,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: CodeLockColor.isDark
                            ? const Color(0xFF131B2E).withValues(alpha: 0.7)
                            : Colors.white.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: CodeLockColor.accentSecondary
                              .withValues(alpha: 0.3),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 15,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.notes_rounded,
                                  size: 16,
                                  color: CodeLockColor.accentSecondary),
                              const SizedBox(width: 6),
                              Text(
                                "Secret Recovery Notes",
                                style: TextStyle(
                                  color: CodeLockColor.white
                                      .withValues(alpha: 0.7),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Container(
                            height: 6,
                            width: 140,
                            decoration: BoxDecoration(
                              color: CodeLockColor.accentSecondary
                                  .withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 6,
                            width: 100,
                            decoration: BoxDecoration(
                              color: CodeLockColor.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 2. Middle Card: Credentials / Password Card
                Positioned(
                  top: 65 + offset2,
                  child: Transform.rotate(
                    angle: 0.05,
                    child: Container(
                      width: 235,
                      height: 125,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: CodeLockColor.isDark
                            ? const Color(0xFF16213B).withValues(alpha: 0.9)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: CodeLockColor.accentVibrant
                              .withValues(alpha: 0.4),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: CodeLockColor.accentVibrant
                                .withValues(alpha: 0.18),
                            blurRadius: 20,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: CodeLockColor.accentVibrant
                                          .withValues(alpha: 0.15),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.vpn_key_rounded,
                                      size: 14,
                                      color: CodeLockColor.accentVibrant,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    "Google Login",
                                    style: TextStyle(
                                      color: CodeLockColor.white,
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              Icon(
                                Icons.check_circle_rounded,
                                size: 16,
                                color: CodeLockColor.accentVibrant,
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: CodeLockColor.isDark
                                  ? const Color(0xFF0F172A)
                                  : const Color(0xFFF1F5F9),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "••••••••••••",
                                  style: TextStyle(
                                    color: CodeLockColor.white
                                        .withValues(alpha: 0.85),
                                    fontSize: 14,
                                    letterSpacing: 2,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Icon(
                                  Icons.copy_rounded,
                                  size: 14,
                                  color: CodeLockColor.accentVibrant,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // 3. Front Card: Credit / Payment Card
                Positioned(
                  top: 105 + offset3,
                  child: Container(
                    width: 250,
                    height: 135,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          CodeLockColor.accentGradientStart,
                          CodeLockColor.accentGradientEnd,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: CodeLockColor.accentVibrant
                              .withValues(alpha: 0.4),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            // Gold EMV Chip
                            Container(
                              width: 28,
                              height: 20,
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFD700),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Center(
                                child: Container(
                                  width: 22,
                                  height: 14,
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color:
                                          Colors.brown.withValues(alpha: 0.5),
                                      width: 0.8,
                                    ),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                            Icon(
                              Icons.contactless_rounded,
                              color: Colors.white.withValues(alpha: 0.85),
                              size: 20,
                            ),
                          ],
                        ),
                        Text(
                          "••••  ••••  ••••  8821",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.5,
                            shadows: [
                              Shadow(
                                color: Colors.black.withValues(alpha: 0.3),
                                blurRadius: 4,
                                offset: const Offset(0, 1),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              "CODE VAULT",
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.9),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                              ),
                            ),
                            Text(
                              "EXP 08/29",
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.8),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),

                // Floating Orbit Badges (Tag pills)
                Positioned(
                  left: 10,
                  top: 25 - offset1,
                  child: _buildFloatingTag(
                    icon: Icons.credit_card_rounded,
                    label: "Cards",
                    color: CodeLockColor.accentAmber,
                  ),
                ),
                Positioned(
                  right: 12,
                  top: 45 + offset2,
                  child: _buildFloatingTag(
                    icon: Icons.account_balance_rounded,
                    label: "Bank",
                    color: CodeLockColor.accentCyan,
                  ),
                ),
                Positioned(
                  right: 18,
                  bottom: 15 - offset3,
                  child: _buildFloatingTag(
                    icon: Icons.folder_special_rounded,
                    label: "Documents",
                    color: CodeLockColor.accentVibrant,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildFloatingTag({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: CodeLockColor.glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.4),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.2),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: CodeLockColor.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
