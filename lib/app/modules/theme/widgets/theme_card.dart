import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

/// The name of a part of the page.
class ThemeSectionTitle extends StatelessWidget {
  const ThemeSectionTitle({
    Key? key,
    required this.title,
    this.trailing,
  }) : super(key: key);

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 20, bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: CodeLockColor.white),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// The box each part stands in.
class ThemeCard extends StatelessWidget {
  const ThemeCard({
    Key? key,
    required this.child,
    this.padding,
  }) : super(key: key);

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                CodeLockColor.cardGradientStart,
                CodeLockColor.cardGradientEnd,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: CodeLockColor.glassBorder,
              width: 1.2,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
