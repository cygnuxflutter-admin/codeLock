import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/vault/shortcut_service.dart';
import 'package:flutter/material.dart';

/// The four things people open the vault to do, one tap from the top.
class HomeQuickActions extends StatelessWidget {
  const HomeQuickActions({Key? key, required this.onAction}) : super(key: key);

  /// Receives one of the [ShortcutAction] ids, the same ones the launcher
  /// shortcuts and the home screen widget use.
  final ValueChanged<String> onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _action('home_quick_add_button', Icons.add_rounded, 'Add',
            ShortcutAction.quickAdd,
            primary: true),
        _action('home_quick_generate_button', Icons.password_rounded,
            'Generate', ShortcutAction.passwordGen),
        _action('home_quick_2fa_button', Icons.timer_outlined, '2FA codes',
            ShortcutAction.live2fa),
        _action('home_quick_ids_button', Icons.badge_outlined, 'Quick IDs',
            ShortcutAction.quickIds),
      ],
    );
  }

  Widget _action(String key, IconData icon, String label, String action,
      {bool primary = false}) {
    return Expanded(
      child: InkWell(
        key: Key(key),
        onTap: () => onAction(action),
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: primary
                      ? CodeLockColor.accentGradientEnd
                      : CodeLockColor.glassBg,
                  borderRadius: BorderRadius.circular(16),
                  border: primary
                      ? null
                      : Border.all(color: CodeLockColor.glassBorder),
                ),
                child: Icon(
                  icon,
                  size: 24,
                  color: primary ? Colors.white : CodeLockColor.white,
                ),
              ),
              const SizedBox(height: 7),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: CodeLockColor.infoText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the safety tools from the home screen.
class HomeSafetyCard extends StatelessWidget {
  const HomeSafetyCard({Key? key, required this.onTap}) : super(key: key);

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CodeLockColor.cardGradientStart,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: CodeLockColor.glassBorder),
      ),
      child: InkWell(
        key: const Key('home_safety_card'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(Icons.health_and_safety_outlined,
                  size: 22, color: CodeLockColor.accentVibrant),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Safety tools',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: CodeLockColor.white,
                      ),
                    ),
                    Text(
                      'Scam guard, backup test and more',
                      style: TextStyle(
                          fontSize: 12.5, color: CodeLockColor.infoText),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  size: 22, color: CodeLockColor.white.withValues(alpha: 0.4)),
            ],
          ),
        ),
      ),
    );
  }
}
