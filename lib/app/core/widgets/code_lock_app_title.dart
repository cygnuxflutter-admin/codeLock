import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

class CodeLockAppTitle extends StatelessWidget {
  final String? title;
  final bool showBadge;
  final double fontSize;
  final double? badgeSize;
  final double letterSpacing;
  final double badgeSpacing;

  const CodeLockAppTitle({
    this.title,
    this.showBadge = true,
    this.fontSize = 20,
    this.badgeSize,
    this.letterSpacing = -0.2,
    this.badgeSpacing = 7,
    Key? key,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    if (title != null && title!.isNotEmpty) {
      return Text(
        title!,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
          color: CodeLockColor.white,
        ),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (showBadge) ...[
            Image.asset(
              'assets/AppIcon/logo_transparent.png',
              height: badgeSize ?? (fontSize * 1.3),
              width: badgeSize ?? (fontSize * 1.3),
              fit: BoxFit.contain,
            ),
            SizedBox(width: badgeSpacing),
          ],
          RichText(
            textScaler: MediaQuery.textScalerOf(context),
            text: TextSpan(
              style: DefaultTextStyle.of(context).style,
              children: [
                TextSpan(
                  text: "Code",
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    letterSpacing: letterSpacing,
                    color: CodeLockColor.white,
                  ),
                ),
                TextSpan(
                  text: "Lock",
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w800,
                    letterSpacing: letterSpacing,
                    color: CodeLockColor.accentVibrant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
