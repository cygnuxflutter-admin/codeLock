import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:flutter/material.dart';

/// What the user agrees to before the assistant answers or changes anything.
class AssistantAgreement extends StatelessWidget {
  const AssistantAgreement(
      {Key? key, required this.onAllow, required this.onNotNow})
      : super(key: key);

  final VoidCallback onAllow;
  final VoidCallback onNotNow;

  static bool get isAllowed => LocalData.getFlag(SharedKey.assistantAllowed);

  static Future<void> set(bool isAllowed) async {
    await LocalData.setFlag(SharedKey.assistantAllowed, isAllowed);
    changes.value++;
  }

  static final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// Every line describes what the code does. Change both together.
  static const _points = [
    [
      Icons.wifi_off_rounded,
      'It works offline',
      'It follows fixed rules on this phone. What you type and its answers are '
          'not saved or sent.',
    ],
    [
      Icons.search_rounded,
      'It reads your vault',
      'It looks through your records to find what you ask for and to check your '
          'passwords.',
    ],
    [
      Icons.edit_note_rounded,
      'It can add, change and delete records',
      'It can change settings too. It shows what will happen first, and nothing '
          'happens until you tap. It deletes one record at a time. Turning a '
          'protection off needs your passcode.',
    ],
    [
      Icons.fact_check_outlined,
      'Check before you save',
      'It can misunderstand you, so read every value it fills in.',
    ],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            children: [
              const SafetyHeading('Use the Vault Assistant?'),
              for (final point in _points)
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 0, 4, 18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(point[0] as IconData,
                          size: 22, color: CodeLockColor.accentVibrant),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              point[1] as String,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                                color: CodeLockColor.white,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              point[2] as String,
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.4,
                                color: CodeLockColor.infoText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              Text(
                'You can turn it off in Settings at any time.',
                style: TextStyle(fontSize: 13.5, color: CodeLockColor.infoText),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            children: [
              SafetyButton('Allow',
                  key: const Key('assistant_allow'), onPressed: onAllow),
              SafetyButton('Not now',
                  key: const Key('assistant_not_now'),
                  isPrimary: false,
                  onPressed: onNotNow),
            ],
          ),
        ),
      ],
    );
  }
}
