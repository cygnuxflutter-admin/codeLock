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
