import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';

ThemeController get _tc => ThemeController.instance;

/// How a record looks with the chosen theme.
class ThemePreview extends StatelessWidget {
  const ThemePreview({
    Key? key,
    required this.accent,
  }) : super(key: key);

  final Color accent;

  @override
  Widget build(BuildContext context) {
    final String? family = _tc.resolvedFontFamily;
    final List<String>? fallback = _tc.resolvedFontFallback;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            CodeLockColor.bgGradientStart,
            CodeLockColor.bgGradientEnd,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accent.withValues(alpha: 0.35),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.visibility_rounded, size: 13, color: accent),
                    const SizedBox(width: 5),
                    Text(
                      'Live preview',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: accent,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${_tc.modeSummary} • ${_tc.fontLabel} • ${_tc.textScalePercentLabel}',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: CodeLockColor.infoText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Simulated Vault Item Card inside Preview
          Container(
            padding: const EdgeInsets.all(14),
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
                color: CodeLockColor.glassBorder,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        CodeLockColor.accentGradientStart,
                        CodeLockColor.accentGradientEnd,
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.account_balance_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personal Bank Vault',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: family,
                          fontFamilyFallback: fallback,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: CodeLockColor.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '4 records',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: family,
                          fontFamilyFallback: fallback,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: CodeLockColor.infoText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        CodeLockColor.accentGradientStart,
                        CodeLockColor.accentGradientEnd,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Unlock',
                    style: TextStyle(
                      fontFamily: family,
                      fontFamilyFallback: fallback,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _tc.onAccentGradientColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
