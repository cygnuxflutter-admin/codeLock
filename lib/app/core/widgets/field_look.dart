import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

/// The one look of every input field in the app.
abstract class FieldLook {
  /// Also the smallest size that is easy to tap. Larger text makes it higher.
  static const double height = 48;
  static const double buttonHeight = 50;
  static const double radius = 14;

  /// Between a label and its field, and between two fields.
  static const double labelGap = 6;
  static const double fieldGap = 12;

  static TextStyle get label => TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: CodeLockColor.white.withValues(alpha: 0.85),
      );

  static TextStyle get text => TextStyle(
        fontSize: 15.5,
        fontWeight: FontWeight.w500,
        color: CodeLockColor.white,
      );

  static TextStyle get hint => TextStyle(
        fontSize: 15,
        color: CodeLockColor.white.withValues(alpha: 0.4),
      );

  /// For a field inside a [FieldBox].
  static InputDecoration input(String? hintText, {Widget? suffixIcon}) =>
      InputDecoration(
        hintText: hintText,
        hintStyle: hint,
        isDense: true,
        constraints: const BoxConstraints(minHeight: height),
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        suffixIcon: suffixIcon,
      );
}

/// The frame around a field and its buttons.
class FieldBox extends StatelessWidget {
  const FieldBox({
    Key? key,
    required this.child,
    this.hasError = false,
    this.hasFocus = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 14),
  }) : super(key: key);

  final Widget child;
  final bool hasError;
  final bool hasFocus;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final corners = BorderRadius.circular(FieldLook.radius);
    return Container(
      constraints: const BoxConstraints(minHeight: FieldLook.height),
      padding: padding,
      decoration: BoxDecoration(
        color: CodeLockColor.glassBg,
        borderRadius: corners,
      ),
      // In front, so the line takes no height.
      foregroundDecoration: BoxDecoration(
        borderRadius: corners,
        border: Border.all(
          color: hasError
              ? CodeLockColor.accentRose
              : hasFocus
                  ? CodeLockColor.accentVibrant
                  : CodeLockColor.glassBorder,
          width: hasError || hasFocus ? 1.5 : 1.2,
        ),
      ),
      child: child,
    );
  }
}
