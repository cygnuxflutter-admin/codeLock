import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:flutter/material.dart';

class OnboardingPinLockVisual extends StatefulWidget {
  const OnboardingPinLockVisual({Key? key}) : super(key: key);

  @override
  State<OnboardingPinLockVisual> createState() =>
      _OnboardingPinLockVisualState();
}

class _OnboardingPinLockVisualState extends State<OnboardingPinLockVisual>
    with TickerProviderStateMixin {
  late AnimationController _sequenceController;
  late AnimationController _pulseController;
  late Animation<double> _shackleAnimation;

  @override
  void initState() {
    super.initState();

    // 1. PIN typing and lock sequence (repeats continuously)
    _sequenceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    )..repeat();

    // 2. Continuous ambient pulse
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    // 3. Shackle snap down when 4th digit is entered
    _shackleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: -10.0, end: -10.0),
        weight: 60, // Open while digits 1, 2, 3 are typed
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: -10.0, end: 0.0)
            .chain(CurveTween(curve: Curves.bounceOut)),
        weight: 15, // Snap lock at digit 4
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 0.0),
        weight: 25, // Remain locked for rest of cycle
      ),
    ]).animate(_sequenceController);
  }

  @override
  void dispose() {
    _sequenceController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 300,
        height: 290,
        child: AnimatedBuilder(
          animation: Listenable.merge([_sequenceController, _pulseController]),
          builder: (context, child) {
            // Sequence phase: 0.0 to 1.0
            // 0.0-0.6 = entering 4 digits (0, 1, 2, 3)
            // 0.6-0.75 = locked snap
            // 0.75-1.0 = display success check
            final progress = _sequenceController.value;
            final int activeDigits = (progress * 5).clamp(0, 4).toInt();
            final bool isLocked = progress >= 0.60;

            return Stack(
              alignment: Alignment.center,
              children: [
                // 1. Background ultrasonic ripple waves
                CustomPaint(
                  size: const Size(300, 290),
                  painter: _PinRipplePainter(
                    progress: _pulseController.value,
                    color: CodeLockColor.accentSecondary,
                  ),
                ),

                // 2. Main Vault Keypad Container
                Container(
                  width: 210,
                  height: 235,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: isLocked
                          ? CodeLockColor.accentVibrant
                          : CodeLockColor.glassBorder,
                      width: 1.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isLocked
                            ? CodeLockColor.accentVibrant
                                .withValues(alpha: 0.25)
                            : const Color(0xFF64748B).withValues(alpha: 0.12),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Padlock Graphic with Animated Shackle
                      SizedBox(
                        height: 52,
                        width: 44,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Shackle
                            Positioned(
                              top: 2 + _shackleAnimation.value,
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(13),
                                    topRight: Radius.circular(13),
                                  ),
                                  border: Border.all(
                                    color: isLocked
                                        ? CodeLockColor.accentVibrant
                                        : const Color(0xFF64748B),
                                    width: 4.5,
                                  ),
                                ),
                              ),
                            ),
                            // Lock Body
                            Positioned(
                              bottom: 2,
                              child: Container(
                                width: 38,
                                height: 30,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      CodeLockColor.accentGradientStart,
                                      CodeLockColor.accentGradientEnd,
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                  boxShadow: [
                                    BoxShadow(
                                      color: CodeLockColor.accentVibrant
                                          .withValues(alpha: 0.4),
                                      blurRadius: 8,
                                      offset: const Offset(0, 3),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: Icon(
                                    isLocked
                                        ? Icons.check_rounded
                                        : Icons.lock_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),

                      // 4 PIN Dots Indicator
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: List.generate(4, (index) {
                            final isFilled = activeDigits > index;
                            return AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              margin:
                                  const EdgeInsets.symmetric(horizontal: 5),
                              width: isFilled ? 12 : 9,
                              height: isFilled ? 12 : 9,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isFilled
                                    ? CodeLockColor.accentVibrant
                                    : Colors.transparent,
                                border: Border.all(
                                  color: isFilled
                                      ? CodeLockColor.accentVibrant
                                      : const Color(0xFF94A3B8),
                                  width: 1.8,
                                ),
                                boxShadow: isFilled
                                    ? [
                                        BoxShadow(
                                          color: CodeLockColor.accentVibrant
                                              .withValues(alpha: 0.6),
                                          blurRadius: 6,
                                          spreadRadius: 1,
                                        ),
                                      ]
                                    : [],
                              ),
                            );
                          }),
                        ),
                      ),

                      // Mini Keypad Grid (3x3 numbers + 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: Column(
                          children: [
                            _buildKeypadRow(["1", "2", "3"], activeDigits, [1]),
                            const SizedBox(height: 6),
                            _buildKeypadRow(["4", "5", "6"], activeDigits, [2]),
                            const SizedBox(height: 6),
                            _buildKeypadRow(["7", "8", "9"], activeDigits, [3, 4]),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // Top Left: Auto-Lock Badge
                Positioned(
                  top: 14,
                  left: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: CodeLockColor.accentAmber.withValues(alpha: 0.4),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.timer_outlined,
                          size: 13,
                          color: CodeLockColor.accentAmber,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "Auto-Lock",
                          style: TextStyle(
                            color: CodeLockColor.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Top Right: Privacy Guard Badge
                Positioned(
                  top: 14,
                  right: 10,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: CodeLockColor.accentVibrant.withValues(alpha: 0.4),
                        width: 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.05),
                          blurRadius: 10,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.shield_outlined,
                          size: 13,
                          color: CodeLockColor.accentVibrant,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          "Privacy Guard",
                          style: TextStyle(
                            color: CodeLockColor.white,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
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

  Widget _buildKeypadRow(
      List<String> keys, int activeDigits, List<int> triggerSteps) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: keys.map((key) {
        final bool isTapped = triggerSteps.contains(activeDigits) &&
            (key == "2" || key == "5" || key == "7" || key == "9");

        return AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          width: 44,
          height: 28,
          decoration: BoxDecoration(
            color: isTapped
                ? CodeLockColor.accentVibrant.withValues(alpha: 0.2)
                : const Color(0xFFF8FAFC),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isTapped
                  ? CodeLockColor.accentVibrant
                  : const Color(0xFFE2E8F0),
              width: 1,
            ),
          ),
          child: Center(
            child: Text(
              key,
              style: TextStyle(
                color: isTapped
                    ? CodeLockColor.accentVibrant
                    : const Color(0xFF334155),
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _PinRipplePainter extends CustomPainter {
  final double progress;
  final Color color;

  _PinRipplePainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    for (int i = 0; i < 3; i++) {
      final p = (progress + (i * 0.33)) % 1.0;
      final currentRadius = 85 + (p * (maxRadius - 85));
      final opacity = (1.0 - p).clamp(0.0, 1.0) * 0.25;

      final paint = Paint()
        ..color = color.withValues(alpha: opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8;

      canvas.drawCircle(center, currentRadius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _PinRipplePainter oldDelegate) => true;
}
