import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:code_lock/app/modules/theme/pro_themes.dart';
import 'package:code_lock/app/modules/theme/widgets/theme_card.dart';
import 'package:code_lock/app/modules/theme/widgets/color_choices.dart';

ThemeController get _tc => ThemeController.instance;

/// The color of buttons and icons.
class AccentColorCard extends StatelessWidget {
  const AccentColorCard({
    Key? key,
    required this.activeAccent,
  }) : super(key: key);

  final Color activeAccent;

  @override
  Widget build(BuildContext context) {
    final bool isPreset = ThemeController.accentPresets.any(
      (p) => p.color.toARGB32() == _tc.accentColor.value.toARGB32(),
    );

    return ThemeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Highlights buttons, active icons & security badges',
            style: TextStyle(
              fontSize: 12.5,
              color: CodeLockColor.infoText,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              ...ThemeController.accentPresets.asMap().entries.map((entry) {
                final int idx = entry.key;
                final preset = entry.value;
                final bool locked =
                    ProThemes.isGated && _tc.isAccentPresetLocked(idx);
                final bool selected =
                    preset.color.toARGB32() == _tc.accentColor.value.toARGB32();
                final checkColor =
                    ThemeData.estimateBrightnessForColor(preset.color) ==
                            Brightness.dark
                        ? Colors.white
                        : const Color(0xFF0F172A);
                return Tooltip(
                  message: locked ? '${preset.name} (Pro)' : preset.name,
                  child: GestureDetector(
                    onTap: () {
                      detectOnTap();
                      HapticFeedback.selectionClick();
                      ProThemes.use(context,
                          isLocked: locked,
                          action: () => _tc.setAccentColor(preset.color));
                    },
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: preset.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? CodeLockColor.white
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color:
                                          preset.color.withValues(alpha: 0.45),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : [],
                          ),
                          child: selected
                              ? Icon(Icons.check_rounded,
                                  color: checkColor, size: 20)
                              : null,
                        ),
                        if (locked)
                          Positioned(
                            key: Key('accent_lock_$idx'),
                            right: -2,
                            bottom: -2,
                            child: const _SmallLock(),
                          ),
                      ],
                    ),
                  ),
                );
              }),
              // Custom Spectrum Picker Button
              Tooltip(
                message: ProThemes.isPickerLocked
                    ? 'Custom Color Picker (Pro)'
                    : 'Custom Color Picker',
                child: GestureDetector(
                  onTap: () {
                    pickThemeColor(
                      context,
                      title: 'Custom Accent Color',
                      initialColor: activeAccent,
                      presets: ThemeController.accentPresets,
                      onPick: _tc.setAccentColor,
                    );
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const SweepGradient(
                            colors: [
                              Color(0xFFFF0000),
                              Color(0xFFFFFF00),
                              Color(0xFF00FF00),
                              Color(0xFF00FFFF),
                              Color(0xFF0000FF),
                              Color(0xFFFF00FF),
                              Color(0xFFFF0000),
                            ],
                          ),
                          border: Border.all(
                            color: !isPreset
                                ? CodeLockColor.white
                                : CodeLockColor.glassBorder,
                            width: !isPreset ? 2.5 : 1.5,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: !isPreset
                                  ? activeAccent
                                  : (CodeLockColor.isDark
                                      ? const Color(0xFF131B2E)
                                      : Colors.white),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.colorize_rounded,
                              size: 14,
                              color: !isPreset
                                  ? _tc.onAccentColor
                                  : CodeLockColor.white,
                            ),
                          ),
                        ),
                      ),
                      if (ProThemes.isPickerLocked)
                        Positioned(
                          key: const Key('accent_custom_lock'),
                          right: -2,
                          bottom: -2,
                          child: const _SmallLock(),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SmallLock extends StatelessWidget {
  const _SmallLock({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 17,
      height: 17,
      decoration: BoxDecoration(
        color: CodeLockColor.isDark ? const Color(0xFF0F172A) : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(
          color: CodeLockColor.glassBorder,
          width: 1,
        ),
      ),
      child: Icon(
        Icons.lock_rounded,
        size: 10,
        color: CodeLockColor.white,
      ),
    );
  }
}
