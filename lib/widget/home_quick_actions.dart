import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/services/shortcut_service.dart';
import 'package:code_lock/services/vault_assistant_service.dart';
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

/// Shows what the offline assistant can do, and opens it.
class HomeAssistantCard extends StatelessWidget {
  const HomeAssistantCard({Key? key, required this.onAsk}) : super(key: key);

  /// Receives an [AssistantSuggestion] to answer at once, or an
  /// [AssistantStart].
  final ValueChanged<Object> onAsk;

  static const _questions = [
    AssistantSuggestion('How safe is my vault?', AssistantTopic.health),
    AssistantSuggestion('What is expiring soon?', AssistantTopic.expiring),
    AssistantSuggestion('Is my backup up to date?', AssistantTopic.backup),
  ];

  @override
  Widget build(BuildContext context) {
    final accent = CodeLockColor.accentVibrant;
    return Material(
      color: Color.alphaBlend(
          accent.withValues(alpha: 0.10), CodeLockColor.cardGradientStart),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: accent.withValues(alpha: 0.45), width: 1.2),
      ),
      child: InkWell(
        key: const Key('home_assistant_card'),
        onTap: () => onAsk(AssistantStart.type),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: CodeLockColor.accentGradientEnd,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.question_answer_rounded,
                          size: 23, color: Colors.white),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Vault Assistant',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: CodeLockColor.white,
                            ),
                          ),
                          Text(
                            'Finds your records by name and adds new ones',
                            style: TextStyle(
                                fontSize: 13, color: CodeLockColor.infoText),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 14),
                padding: const EdgeInsets.only(left: 14, right: 2),
                decoration: BoxDecoration(
                  color: CodeLockColor.cardGradientStart,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: CodeLockColor.glassBorder),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Ask, or add a record',
                        style: TextStyle(
                            fontSize: 14, color: CodeLockColor.infoText),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Read a card or document',
                      onPressed: () => onAsk(AssistantStart.photo),
                      icon: Icon(Icons.photo_camera_outlined,
                          size: 22, color: accent),
                    ),
                    IconButton(
                      tooltip: 'Ask by voice',
                      onPressed: () => onAsk(AssistantStart.voice),
                      icon: Icon(Icons.mic_none_rounded,
                          size: 23, color: accent),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  children: [
                    for (final question in _questions)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ActionChip(
                          label: Text(
                            question.label,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: CodeLockColor.white,
                            ),
                          ),
                          backgroundColor: CodeLockColor.cardGradientStart,
                          side: BorderSide(color: CodeLockColor.glassBorder),
                          shape: const StadiumBorder(),
                          onPressed: () => onAsk(question),
                        ),
                      ),
                  ],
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
