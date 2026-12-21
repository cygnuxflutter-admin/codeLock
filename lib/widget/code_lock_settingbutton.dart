import 'dart:ui';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:flutter/material.dart';

class SettingButton extends StatelessWidget {
  const SettingButton({
    Key? key,
    required this.onTap,
    this.icons,
    this.iconData,
    required this.text,
    required this.iconcolor,
    required this.iconsize,
    this.trailingWidget,
    this.subtitle,
    this.badgeText,
    this.badgeColor,
    this.badgeKey,
  }) : super(key: key);

  final AssetImage? icons;
  final IconData? iconData;
  final String text;
  final Color iconcolor;
  final double iconsize;
  final VoidCallback onTap;
  final Widget? trailingWidget;
  final String? subtitle;
  final String? badgeText;
  final Color? badgeColor;
  final Key? badgeKey;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: CodeLockColor.isDark
                  ? Colors.black.withOpacity(0.2)
                  : const Color(0xFF0F172A).withOpacity(0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    CodeLockColor.cardGradientStart,
                    CodeLockColor.cardGradientEnd,
                  ],
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: CodeLockColor.glassBorder,
                  width: 1.2,
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(16),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    child: Row(
                      children: [
                        // Icon Box with subtle color accent
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: iconcolor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: iconcolor.withOpacity(0.25),
                              width: 1,
                            ),
                          ),
                          child: icons != null
                              ? Image(
                                  image: icons!,
                                  color: iconcolor,
                                  height: iconsize > 24 ? 24 : iconsize,
                                  width: iconsize > 24 ? 24 : iconsize,
                                )
                              : Icon(
                                  iconData ?? Icons.settings_rounded,
                                  color: iconcolor,
                                  size: iconsize > 24 ? 24 : iconsize,
                                ),
                        ),
                        const SizedBox(width: 16),
                        // Label & optional Subtitle
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      text,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: CodeLockColor.white,
                                        letterSpacing: 0.3,
                                      ),
                                    ),
                                  ),
                                  if (badgeText != null) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      key: badgeKey ??
                                          const Key('setting_button_badge'),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: (badgeColor ?? iconcolor)
                                            .withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: (badgeColor ?? iconcolor)
                                              .withValues(alpha: 0.42),
                                          width: 0.9,
                                        ),
                                      ),
                                      child: Text(
                                        badgeText!,
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800,
                                          color: badgeColor ?? iconcolor,
                                          letterSpacing: 0.2,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              if (subtitle != null) ...[
                                const SizedBox(height: 2),
                                Text(
                                  subtitle!,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w500,
                                    color: CodeLockColor.white.withOpacity(0.5),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        trailingWidget ??
                            Icon(
                              Icons.chevron_right_rounded,
                              color: CodeLockColor.white.withOpacity(0.4),
                              size: 22,
                            ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
