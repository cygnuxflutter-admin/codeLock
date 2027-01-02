import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

ThemeController get _tc => ThemeController.instance;

/// The fonts, each shown in its own letters.
class FontStyleGrid extends StatelessWidget {
  const FontStyleGrid({
    Key? key,
    required this.accent,
  }) : super(key: key);

  final Color accent;

  @override
  Widget build(BuildContext context) {
    const options = AppFontStyleOption.values;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 660
            ? 4
            : (constraints.maxWidth >= 460 ? 3 : 2);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: options.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            // The app's own text size makes the lines in a card taller.
            mainAxisExtent: 40 + MediaQuery.textScalerOf(context).scale(78),
          ),
          itemBuilder: (context, index) {
            final option = options[index];
            final bool selected = _tc.fontStyle.value == option;
            final String? family = ThemeController.fontFamilyFor(option);
            final List<String>? fallback =
                ThemeController.fontFallbackFor(option);

            return GestureDetector(
              onTap: () {
                detectOnTap();
                HapticFeedback.selectionClick();
                _tc.setFontStyle(option);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      CodeLockColor.cardGradientStart,
                      CodeLockColor.cardGradientEnd,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected ? accent : CodeLockColor.glassBorder,
                    width: selected ? 1.8 : 1.2,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : [],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Aa Bb 123',
                              style: TextStyle(
                                fontFamily: family,
                                fontFamilyFallback: fallback,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: selected ? accent : CodeLockColor.white,
                              ),
                            ),
                          ),
                        ),
                        if (selected) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.check_circle_rounded,
                              size: 18, color: accent),
                        ],
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ThemeController.fontStyleLabel(option),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: family,
                            fontFamilyFallback: fallback,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: CodeLockColor.white,
                          ),
                        ),
                        Text(
                          ThemeController.fontStyleSubtitle(option),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: CodeLockColor.infoText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
