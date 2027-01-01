import 'dart:math' as math;
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

/// Four dots that fill up, and shake after a wrong passcode.
class PinDots extends StatelessWidget {
  const PinDots({
    Key? key,
    required this.enteredPin,
    required this.isLocked,
    required this.isError,
    required this.shake,
    required this.accent,
  }) : super(key: key);

  final String enteredPin;
  final bool isLocked;
  final bool isError;
  final Animation<double> shake;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final Color activeDotColor =
        isError || isLocked ? CodeLockColor.accentRose : accent;

    return AnimatedBuilder(
      animation: shake,
      builder: (context, child) {
        final double dx =
            math.sin(shake.value * math.pi * 6) * 12 * (1.0 - shake.value);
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
            color: isError || isLocked
                ? CodeLockColor.accentRose.withValues(alpha: 0.45)
                : (enteredPin.isNotEmpty
                    ? accent.withValues(alpha: 0.35)
                    : CodeLockColor.glassBorder),
            width: 1.4,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(4, (index) {
            final bool isFilled = enteredPin.length > index;
            final bool isCurrent = enteredPin.isNotEmpty &&
                enteredPin.length == index &&
                !isLocked;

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
                          : (isError
                              ? CodeLockColor.accentRose.withValues(alpha: 0.2)
                              : Colors.transparent)),
                  border: Border.all(
                    color: isLocked || isError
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
}
