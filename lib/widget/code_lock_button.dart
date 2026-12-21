import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:flutter/material.dart';

class CodeLockButton extends StatelessWidget {
  const CodeLockButton({
    Key? key,
    this.size,
    this.color = Colors.white,
    required this.buttonText,
    this.fontWeight = FontWeight.w700,
    required this.onPressed,
    this.buttonColor,
    this.icon,
  }) : super(key: key);

  final Size? size;
  final Color? color;
  final Color? buttonColor;
  final String buttonText;
  final FontWeight? fontWeight;
  final VoidCallback onPressed;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size?.width,
      height: size?.height ?? 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: buttonColor != null
            ? null
            : LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [
                  CodeLockColor.accentGradientStart,
                  CodeLockColor.accentGradientEnd,
                ],
              ),
        color: buttonColor,
        boxShadow: [
          BoxShadow(
            color: (buttonColor ?? CodeLockColor.accentVibrant).withOpacity(0.35),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onPressed,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  icon!,
                  const SizedBox(width: 8),
                ],
                Text(
                  buttonText,
                  style: TextStyle(
                    color: color,
                    fontWeight: fontWeight,
                    fontSize: 17,
                    letterSpacing: 0.8,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
