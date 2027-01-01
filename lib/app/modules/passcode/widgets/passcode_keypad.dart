import 'dart:math' as math;
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// The number keys, with fingerprint or clear at the left.
class PasscodeKeypad extends StatelessWidget {
  const PasscodeKeypad({
    Key? key,
    required this.pin,
    required this.isLocked,
    required this.accent,
    required this.maxWidth,
    required this.maxHeight,
    required this.showBiometric,
    required this.biometricIcon,
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    required this.onBiometric,
  }) : super(key: key);

  final ValueNotifier<String> pin;
  final bool isLocked;
  final Color accent;
  final double maxWidth;
  final double maxHeight;
  final bool showBiometric;
  final IconData biometricIcon;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final VoidCallback onBiometric;

  Widget _digit(String digit, String? letters, double size, double rowGap) {
    return Expanded(
      child: _KeypadButton(
        key: ValueKey<String>('keypad_digit_$digit'),
        size: size,
        verticalPadding: rowGap,
        digit: digit,
        letters: letters,
        isLocked: isLocked,
        accent: accent,
        onTap: () => onDigit(digit),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
                _digit("1", null, buttonSize, rowGap),
                _digit("2", "ABC", buttonSize, rowGap),
                _digit("3", "DEF", buttonSize, rowGap),
              ],
            ),
            Row(
              children: [
                _digit("4", "GHI", buttonSize, rowGap),
                _digit("5", "JKL", buttonSize, rowGap),
                _digit("6", "MNO", buttonSize, rowGap),
              ],
            ),
            Row(
              children: [
                _digit("7", "PQRS", buttonSize, rowGap),
                _digit("8", "TUV", buttonSize, rowGap),
                _digit("9", "WXYZ", buttonSize, rowGap),
              ],
            ),
            Row(
              children: [
                Expanded(
                  child: ValueListenableBuilder<String>(
                    valueListenable: pin,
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
                                    ? CodeLockColor.white
                                        .withValues(alpha: 0.22)
                                    : accent,
                              ),
                              onTap: onBiometric,
                            )
                          : _KeypadButton(
                              key:
                                  const ValueKey<String>('clear_keypad_button'),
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
                              onTap: onClear,
                            );
                    },
                  ),
                ),
                _digit("0", "+", buttonSize, rowGap),
                Expanded(
                  child: ValueListenableBuilder<String>(
                    valueListenable: pin,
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
                        onTap: onBackspace,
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
