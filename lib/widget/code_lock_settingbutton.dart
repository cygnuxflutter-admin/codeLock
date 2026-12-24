import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/widget/setting_focus.dart';
import 'package:flutter/material.dart';

/// One compact settings row. Rows sit together inside a `SettingsGroup`.
class SettingButton extends StatelessWidget {
  const SettingButton({
    Key? key,
    required this.onTap,
    this.icons,
    this.iconData,
    required this.text,
    required this.iconcolor,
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

  /// Null for a row whose only control is its [trailingWidget].
  final VoidCallback? onTap;
  final Widget? trailingWidget;
  final String? subtitle;
  final String? badgeText;
  final Color? badgeColor;
  final Key? badgeKey;

  Widget _buildBadge() {
    final color = badgeColor ?? iconcolor;
    return Container(
      key: badgeKey ?? const Key('setting_button_badge'),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        badgeText!,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SettingFocus(
      isTarget: SettingFocusScope.isFor(context, key),
      child: _buildRow(),
    );
  }

  Widget _buildRow() {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 7, 12, 7),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: iconcolor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: icons != null
                    ? Image(
                        image: icons!, color: iconcolor, height: 20, width: 20)
                    : Icon(iconData ?? Icons.settings_rounded,
                        color: iconcolor, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            text,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: CodeLockColor.white,
                            ),
                          ),
                        ),
                        if (badgeText != null && trailingWidget != null) ...[
                          const SizedBox(width: 8),
                          _buildBadge(),
                        ],
                      ],
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: CodeLockColor.infoText,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (trailingWidget != null)
                trailingWidget!
              else ...[
                if (badgeText != null) ...[
                  _buildBadge(),
                  const SizedBox(width: 4),
                ],
                Icon(
                  Icons.chevron_right_rounded,
                  color: CodeLockColor.white.withValues(alpha: 0.4),
                  size: 22,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
