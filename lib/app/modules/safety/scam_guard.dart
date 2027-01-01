import 'package:code_lock/app/core/values/app_urls.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/utils/field_validation_helper.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/modules/safety/simple_mode.dart';
import 'package:code_lock/app/data/services/security/clipboard_service.dart';
import 'package:code_lock/app/core/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Puts a pause before a PIN or CVV is copied.
///
/// It cannot tell whether a call is going on, so it asks every time.
class ScamGuard {
  static final RegExp _pinWord = RegExp(r'\b(pin|mpin|tpin|upi pin)\b');
  static final RegExp _postalCode = RegExp(r'\bpin\s*code\b|\bpincode\b');

  /// Whether copying a field named [label] asks first.
  static bool needsWarning(String label) {
    final name = label.trim().toLowerCase();
    if (_postalCode.hasMatch(name)) return false;
    if (FieldValidationHelper.isCvvField(name) ||
        FieldValidationHelper.isPinField(name) ||
        _pinWord.hasMatch(name)) {
      return true;
    }
    return SimpleMode.warnsForPasswords && name.contains('password');
  }

  /// Copies like [ClipboardService], after the scam question where it applies.
  static Future<void> copy(
    BuildContext context, {
    required String text,
    String label = 'Item',
  }) async {
    if (text.isEmpty) return;
    if (needsWarning(label)) {
      final shouldCopy = await _ask(context, label);
      if (!shouldCopy || !context.mounted) return;
    }
    await ClipboardService.instance
        .copyWithAutoClear(context, text: text, label: label);
  }

  static Future<bool> _ask(BuildContext context, String label) async {
    final answer = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CodeLockColor.bgGradientStart,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.phone_in_talk_rounded,
                  size: 34, color: CodeLockColor.accentAmber),
              const SizedBox(height: 4),
              const SafetyHeading(
                'Is someone on the phone asking for this?',
                text: 'A real bank never asks for your PIN, CVV or OTP. Not on '
                    'a call, not in a message.',
              ),
              SafetyButton(
                'Yes, someone is asking',
                key: const Key('scam_yes'),
                color: CodeLockColor.accentRose,
                onPressed: () => Navigator.pop(sheet, 'scam'),
              ),
              SafetyButton(
                'No, copy my $label',
                key: const Key('scam_copy'),
                isPrimary: false,
                onPressed: () => Navigator.pop(sheet, 'copy'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(sheet),
                child: Text('Do not copy',
                    style: TextStyle(color: CodeLockColor.infoText)),
              ),
            ],
          ),
        ),
      ),
    );
    if (answer == 'scam') Get.to(() => const ScamCheckScreen());
    return answer == 'copy';
  }
}

/// Warning signs to tick while someone is on the phone.
class ScamCheckScreen extends StatefulWidget {
  const ScamCheckScreen({Key? key}) : super(key: key);

  @override
  State<ScamCheckScreen> createState() => _ScamCheckScreenState();
}

class _ScamCheckScreenState extends State<ScamCheckScreen> {
  static const List<String> _signs = [
    'Asked for a PIN, OTP or CVV',
    'Said your account will be blocked today',
    'Told you to install a screen sharing app',
    'Said you must enter a PIN to receive money',
    'Said they are police and you are under arrest on video',
    'Told you not to tell your family',
  ];

  final Set<int> _ticked = {};

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: 'Scam guard',
      onBack: safetyBack,
      children: [
        const SafetyHeading(
          'Is this a scam?',
          text: 'Tick everything the caller has said or asked. Even one is '
              'enough to hang up.',
        ),
        SettingsGroup(
          children: [
            for (int i = 0; i < _signs.length; i++)
              SafetyRow(
                title: _signs[i],
                isTicked: _ticked.contains(i),
                onTap: () {
                  detectOnTap();
                  setState(() =>
                      _ticked.contains(i) ? _ticked.remove(i) : _ticked.add(i));
                },
              ),
          ],
        ),
        const SafetyNote(
          'You enter a UPI PIN only to send money. You never need it to '
          'receive money.',
        ),
        if (_ticked.isNotEmpty)
          SafetyButton(
            'See what to do now',
            key: const Key('scam_next'),
            color: CodeLockColor.accentRose,
            onPressed: () {
              detectOnTap();
              Get.to(() => const ScamStopScreen());
            },
          )
        else
          const SafetyButton(
            'None of these',
            isPrimary: false,
            onPressed: safetyBack,
          ),
        const SafetyNote(
          'CodeLock asks this question each time you copy a PIN or CVV. It '
          'cannot see or hear your calls.',
          icon: Icons.phone_locked_outlined,
        ),
      ],
    );
  }
}

class ScamStopScreen extends StatelessWidget {
  const ScamStopScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: 'Hang up now',
      onBack: safetyBack,
      children: [
        SafetyNote(
          'This has the signs of a scam. End the call. You do not have to '
          'explain or say sorry.',
          icon: Icons.phone_disabled_rounded,
          color: CodeLockColor.accentRose,
        ),
        const SettingsGroup(
          title: 'Did you share anything?',
          children: [
            SafetyRow(
              icon: Icons.looks_one_outlined,
              title: 'Call your bank',
              subtitle: 'Use the number on the back of your card, not one the '
                  'caller gave you',
            ),
            SafetyRow(
              icon: Icons.looks_two_outlined,
              title: 'Change your PIN and password',
              subtitle: 'Start with this account',
            ),
            SafetyRow(
              icon: Icons.looks_3_outlined,
              title: 'Remove any app they made you install',
            ),
          ],
        ),
        const SizedBox(height: 12),
        const SafetyHeading(
          'Has money left your account?',
          text: 'Report it as soon as you can. Calling early gives a better '
              'chance of stopping the money.',
        ),
        const IndiaHelplines(),
      ],
    );
  }
}

/// The national cyber crime helpline and website of India.
class IndiaHelplines extends StatelessWidget {
  const IndiaHelplines({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SafetyButton(
          'Call 1930, cyber crime helpline',
          onPressed: () => openOutside(context, 'tel:1930'),
        ),
        SafetyButton(
          'Open cybercrime.gov.in',
          isPrimary: false,
          onPressed: () => openOutside(context, AppUrls.cyberCrime),
        ),
        const SafetyNote(
          '1930 and cybercrime.gov.in are for India. In another country, call '
          'your bank and the local police.',
        ),
      ],
    );
  }
}
