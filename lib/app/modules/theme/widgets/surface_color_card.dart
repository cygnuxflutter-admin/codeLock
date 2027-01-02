import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/app/modules/theme/widgets/theme_card.dart';
import 'package:code_lock/app/modules/theme/widgets/color_choices.dart';

ThemeController get _tc => ThemeController.instance;

/// The colors of the page and of the cards on it.
class SurfaceColorCard extends StatelessWidget {
  const SurfaceColorCard({
    Key? key,
    required this.accent,
  }) : super(key: key);

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final Color? activeBg = _tc.customBgColor.value;
    final Color? activeCard = _tc.customCardColor.value;

    return ThemeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Background Color Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                  child: Text(
                'Screen Background',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.white,
                ),
              )),
              const SizedBox(width: 8),
              Text(
                activeBg == null
                    ? 'Auto (${_tc.modeSummary})'
                    : ThemeController.colorToHex(activeBg),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: CodeLockColor.infoText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ColorChoices(
            accent: accent,
            chosen: activeBg,
            presets: ThemeController.backgroundPresets,
            isPresetLocked: _tc.isBgPresetLocked,
            pickerTitle: 'Custom Background Color',
            pickerStart: CodeLockColor.bgGradientStart,
            onChange: _tc.setCustomBgColor,
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              color: CodeLockColor.glassBorder,
              height: 1,
            ),
          ),

          // Card Surface Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                  child: Text(
                'Card & Panel Surface',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.white,
                ),
              )),
              const SizedBox(width: 8),
              Text(
                activeCard == null
                    ? 'Auto (${_tc.modeSummary})'
                    : ThemeController.colorToHex(activeCard),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: CodeLockColor.infoText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ColorChoices(
            accent: accent,
            chosen: activeCard,
            presets: ThemeController.cardPresets,
            isPresetLocked: _tc.isCardPresetLocked,
            pickerTitle: 'Custom Card Surface Color',
            pickerStart: CodeLockColor.cardGradientStart,
            onChange: _tc.setCustomCardColor,
          ),
        ],
      ),
    );
  }
}
