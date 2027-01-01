import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

/// First onboarding visual: the brand mark with the kinds of record the vault
/// holds. Static, so it costs nothing while the page is open.
class OnboardingSecurityVisual extends StatelessWidget {
  const OnboardingSecurityVisual({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 280,
        height: 280,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 216,
              height: 216,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: CodeLockColor.accentVibrant.withValues(alpha: 0.08),
              ),
            ),
            Image.asset(
              'assets/AppIcon/logo_transparent.png',
              width: 132,
              height: 132,
              fit: BoxFit.contain,
              semanticLabel: 'CodeLock',
            ),
            _tile(const Alignment(-0.92, -0.62), Icons.key_rounded),
            _tile(const Alignment(0.92, -0.62), Icons.credit_card_rounded),
            _tile(const Alignment(-0.92, 0.62), Icons.badge_outlined),
            _tile(const Alignment(0.92, 0.62), Icons.timer_outlined),
          ],
        ),
      ),
    );
  }

  Widget _tile(Alignment alignment, IconData icon) {
    return Align(
      alignment: alignment,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: CodeLockColor.cardGradientStart,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
        ),
        child: Icon(icon, size: 24, color: CodeLockColor.accentVibrant),
      ),
    );
  }
}
