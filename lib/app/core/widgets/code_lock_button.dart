import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/field_look.dart';
import 'package:flutter/material.dart';

/// The wide button for the main action of a page, and the outlined one next to
/// it. Short choices inside a dialog or a line of text use a [TextButton].
class CodeLockButton extends StatelessWidget {
  const CodeLockButton(
    this.label, {
    Key? key,
    required this.onPressed,
    this.isPrimary = true,
    this.isBusy = false,
    this.color,
  }) : super(key: key);

  final String label;

  /// Null turns the button off.
  final VoidCallback? onPressed;
  final bool isPrimary;

  /// Shows a spinner and takes no taps, so nothing is saved twice.
  final bool isBusy;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final fill = color ?? CodeLockColor.accentGradientEnd;
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    const size = Size(0, FieldLook.buttonHeight);
    final child = isBusy
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(
                strokeWidth: 2.5, color: Colors.white),
          )
        : Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
          );
    return SizedBox(
      width: double.infinity,
      child: isPrimary
          ? FilledButton(
              onPressed: isBusy ? null : onPressed,
              style: FilledButton.styleFrom(
                minimumSize: size,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                backgroundColor: fill,
                foregroundColor: Colors.white,
                disabledBackgroundColor: isBusy ? fill : null,
                shape: shape,
              ),
              child: child,
            )
          : OutlinedButton(
              onPressed: isBusy ? null : onPressed,
              style: OutlinedButton.styleFrom(
                minimumSize: size,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                foregroundColor: color ?? CodeLockColor.white,
                side: BorderSide(color: CodeLockColor.glassBorder),
                shape: shape,
              ),
              child: child,
            ),
    );
  }
}
