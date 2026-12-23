import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/services/shortcut_service.dart';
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
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: CodeLockColor.infoText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the offline assistant and the safety tools from the home screen.
class HomeAssistantCard extends StatelessWidget {
  const HomeAssistantCard({
    Key? key,
    required this.onTap,
    required this.onSafetyTap,
  }) : super(key: key);

  final VoidCallback onTap;
  final VoidCallback onSafetyTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: CodeLockColor.cardGradientStart,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: CodeLockColor.glassBorder),
      ),
      child: Column(
        children: [
          _row(
            'home_assistant_card',
            Icons.chat_bubble_outline_rounded,
            'Ask Vault Assistant',
            'Find a password or check your security, offline',
            onTap,
          ),
          Divider(height: 1, indent: 48, color: CodeLockColor.glassBorder),
          _row(
            'home_safety_card',
            Icons.health_and_safety_outlined,
            'Safety tools',
            'Scam guard, backup test, lost phone plan and more',
            onSafetyTap,
          ),
        ],
      ),
    );
  }

  Widget _row(String key, IconData icon, String title, String subtitle,
      VoidCallback onTap) {
    return InkWell(
      key: Key(key),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(icon, size: 22, color: CodeLockColor.accentVibrant),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: CodeLockColor.white,
                    ),
                  ),
                  Text(
                    subtitle,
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
    );
  }
}
