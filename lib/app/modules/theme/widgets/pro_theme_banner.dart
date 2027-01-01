import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/app/modules/theme/pro_themes.dart';
import 'package:code_lock/app/modules/theme/widgets/theme_card.dart';

ThemeController get _tc => ThemeController.instance;

/// Offers the Pro colors for a video, or says how long they are open.
class ProThemeBanner extends StatelessWidget {
  const ProThemeBanner({
    Key? key,
    required this.accent,
    required this.onAccent,
  }) : super(key: key);

  final Color accent;
  final Color onAccent;

  @override
  Widget build(BuildContext context) {
    final bool unlocked = _tc.isProThemesUnlocked;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: ThemeCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          key: const Key('pro_themes_unlock_card'),
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.3)),
              ),
              child: Icon(
                unlocked
                    ? Icons.verified_rounded
                    : Icons.workspace_premium_rounded,
                size: 20,
                color: accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    unlocked
                        ? 'Pro Theme Studio Active'
                        : 'Pro Themes & Accent Studio',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: CodeLockColor.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    unlocked
                        ? 'All Pro accents & pickers unlocked • ${_tc.proThemesRemainingLabel}'
                        : 'Watch 1 ad to unlock Pro styles & color pickers (7d)',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: CodeLockColor.infoText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (!unlocked)
              ElevatedButton(
                key: const Key('pro_themes_unlock_btn'),
                onPressed: () => ProThemes.ask(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: onAccent,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: const Text(
                  'Unlock',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              )
            else
              Container(
                key: const Key('pro_themes_unlocked_badge'),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Text(
                  _tc.proThemesRemainingLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
