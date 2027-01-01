import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:code_lock/app/modules/theme/widgets/theme_card.dart';

ThemeController get _tc => ThemeController.instance;

/// The size of the text.
class TextScaleCard extends StatelessWidget {
  const TextScaleCard({
    Key? key,
    required this.accent,
    required this.onAccent,
  }) : super(key: key);

  final Color accent;
  final Color onAccent;

  @override
  Widget build(BuildContext context) {
    final double scale = _tc.textScale.value;
    const presets = [
      _TextScalePresetItem(label: 'Compact', scale: 0.85),
      _TextScalePresetItem(label: 'Normal', scale: 1.00),
      _TextScalePresetItem(label: 'Medium', scale: 1.15),
      _TextScalePresetItem(label: 'Large', scale: 1.30),
    ];

    return ThemeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'A',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.infoText,
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: accent,
                    inactiveTrackColor:
                        CodeLockColor.white.withValues(alpha: 0.14),
                    thumbColor: accent,
                    overlayColor: accent.withValues(alpha: 0.2),
                    trackHeight: 4.5,
                  ),
                  child: Slider(
                    value: scale,
                    min: ThemeController.minTextScale,
                    max: ThemeController.maxTextScale,
                    divisions: 9,
                    onChanged: (val) {
                      _tc.setTextScale(val, persist: false);
                    },
                    onChangeEnd: (val) {
                      HapticFeedback.selectionClick();
                      _tc.setTextScale(val, persist: true);
                    },
                  ),
                ),
              ),
              Text(
                'A',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: CodeLockColor.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: presets.map((p) {
              final bool selected = (scale - p.scale).abs() < 0.025;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    detectOnTap();
                    HapticFeedback.selectionClick();
                    _tc.setTextScale(p.scale);
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? accent : accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color:
                            selected ? accent : accent.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          p.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: selected ? onAccent : CodeLockColor.white,
                          ),
                        ),
                        Text(
                          '${(p.scale * 100).round()}%',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? onAccent.withValues(alpha: 0.85)
                                : CodeLockColor.infoText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _TextScalePresetItem {
  final String label;
  final double scale;

  const _TextScalePresetItem({
    required this.label,
    required this.scale,
  });
}
