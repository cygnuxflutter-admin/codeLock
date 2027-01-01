import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/app/modules/theme/widgets/theme_card.dart';
import 'package:code_lock/app/modules/theme/widgets/color_choices.dart';

ThemeController get _tc => ThemeController.instance;

/// The color of the text, and whether it can be read well.
class TextColorCard extends StatelessWidget {
  const TextColorCard({
    Key? key,
    required this.accent,
  }) : super(key: key);

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final Color? activeText = _tc.customTextColor.value;
    final double contrast = _tc.minActiveTextContrast;
    final bool goodContrast = contrast >= 4.5;

    return ThemeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeText == null
                          ? 'Auto Contrast (Recommended)'
                          : 'Custom (${ThemeController.colorToHex(activeText)})',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: CodeLockColor.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Contrast ${contrast.toStringAsFixed(1)}:1 ${goodContrast ? "• Crisp & readable" : "• Low contrast warning"}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: goodContrast
                            ? CodeLockColor.accentVibrant
                            : CodeLockColor.accentAmber,
                      ),
                    ),
                  ],
                ),
              ),
              if (!goodContrast && activeText != null)
                TextButton(
                  onPressed: () {
                    detectOnTap();
                    _tc.setCustomTextColor(null);
                  },
                  child: Text(
                    'Auto Fix',
                    style: TextStyle(
                      color: CodeLockColor.accentAmber,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          ColorChoices(
            accent: accent,
            chosen: activeText,
            presets: ThemeController.textPresets,
            isPresetLocked: _tc.isTextPresetLocked,
            pickerTitle: 'Custom Text Color',
            pickerStart: CodeLockColor.white,
            onChange: _tc.setCustomTextColor,
          ),
        ],
      ),
    );
  }
}
