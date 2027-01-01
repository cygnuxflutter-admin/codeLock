import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:code_lock/app/modules/theme/widgets/theme_card.dart';

ThemeController get _tc => ThemeController.instance;

/// Light, dark, or as the phone has it.
class ThemeModeSelector extends StatelessWidget {
  // Not const: it has to be drawn again after each change.
  // ignore: prefer_const_constructors_in_immutables
  ThemeModeSelector({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    const options = [
      _ThemeModeItem(
        mode: AppThemeModeOption.light,
        label: 'Light',
        icon: Icons.light_mode_rounded,
      ),
      _ThemeModeItem(
        mode: AppThemeModeOption.dark,
        label: 'Dark',
        icon: Icons.dark_mode_rounded,
      ),
      _ThemeModeItem(
        mode: AppThemeModeOption.system,
        label: 'System',
        icon: Icons.brightness_auto_rounded,
      ),
    ];

    return ThemeCard(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: options.map((opt) {
          final bool selected = _tc.themeMode.value == opt.mode;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                detectOnTap();
                HapticFeedback.selectionClick();
                _tc.setThemeMode(opt.mode);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          colors: [
                            CodeLockColor.accentGradientStart,
                            CodeLockColor.accentGradientEnd,
                          ],
                        )
                      : null,
                  color: selected ? null : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      opt.icon,
                      size: 20,
                      color: selected
                          ? _tc.onAccentGradientColor
                          : CodeLockColor.white,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      opt.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
                        color: selected
                            ? _tc.onAccentGradientColor
                            : CodeLockColor.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _ThemeModeItem {
  final AppThemeModeOption mode;
  final String label;
  final IconData icon;

  const _ThemeModeItem({
    required this.mode,
    required this.label,
    required this.icon,
  });
}
