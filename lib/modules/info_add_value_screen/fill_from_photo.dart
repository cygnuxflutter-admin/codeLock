import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/modules/info_add_value_screen/Info_add_value_screen_controller.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:code_lock/modules/safety/scam_guard.dart';
import 'package:code_lock/services/phone_input_service.dart';
import 'package:code_lock/services/record_drafter.dart';
import 'package:code_lock/services/record_reader.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Asks for a photo and reads it. Null when the user stopped, or when there was
/// nothing to read, which it tells the user itself.
Future<List<TextLine>?> readTextFromPhoto(BuildContext context) async {
  detectOnTap();
  final fromCamera = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: CodeLockColor.cardGradientStart,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SafetyHeading(
              'Read a card or document',
              text: 'The text is read on this phone, in English and Hindi. '
                  'CodeLock then deletes its copy of the photo.',
            ),
            SafetyButton('Take a photo',
                onPressed: () => Navigator.pop(context, true)),
            SafetyButton('Choose a photo',
                isPrimary: false,
                onPressed: () => Navigator.pop(context, false)),
          ],
        ),
      ),
    ),
  );
  if (fromCamera == null) return null;

  String? problem;
  List<TextLine>? lines;
  try {
    lines = await PhoneInputService.instance.readPhoto(fromCamera: fromCamera);
    if (lines != null && lines.isEmpty) {
      lines = null;
      problem = 'No text was found. Hold the phone straight above the card, '
          'in good light.';
    }
  } on LockedTooLong {
    problem = 'CodeLock was locked, so the photo was not used. Please try '
        'again.';
  } catch (_) {
    problem = 'The photo could not be read. Please try another one.';
  }
  detectOnTap();
  if (problem != null && context.mounted) showSafetyMessage(context, problem);
  return lines;
}

/// On the add screen: fills the form from a photo and shows what was read.
class FillFromPhoto extends StatelessWidget {
  const FillFromPhoto({Key? key, required this.controller}) : super(key: key);

  final InfoAddValueScreenController controller;

  Future<void> _read(BuildContext context) async {
    final lines = await readTextFromPhoto(context);
    if (lines == null) return;
    controller.fillFrom(RecordPrefill(
        RecordReader(lines).kind?.name ?? '', lines,
        isPhoto: true));
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Obx(() {
        final filled = controller.filledCount.value;
        final lines = controller.photoText;
        return Column(
          children: [
            SafetyButton('Fill from a photo',
                key: const Key('fill_from_photo'),
                isPrimary: false,
                onPressed: () => _read(context)),
            if (filled != null)
              SafetyNote(
                filled == 0
                    ? 'No field could be filled for sure. Type the values, or '
                        'copy them from the text below.'
                    : '$filled ${filled == 1 ? 'field was' : 'fields were'} '
                        'filled for you. Check every value before you save.',
                icon: Icons.fact_check_outlined,
              ),
            if (controller.hasNoFieldForSecret.value)
              const SafetyNote(
                'The password or code you typed does not fit a field here, so '
                'it was left out.',
                icon: Icons.info_outline_rounded,
              ),
            if (lines.isNotEmpty)
              Theme(
                data: Theme.of(context)
                    .copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  key: ValueKey('photo_text_$filled'),
                  initiallyExpanded: filled == 0,
                  tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                  iconColor: CodeLockColor.accentVibrant,
                  collapsedIconColor: CodeLockColor.infoText,
                  title: Text(
                    'Text on the photo',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: CodeLockColor.white,
                    ),
                  ),
                  children: [
                    for (final line in lines)
                      ListTile(
                        dense: true,
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 4),
                        title: Text(
                          line.text,
                          style: TextStyle(
                              fontSize: 14, color: CodeLockColor.white),
                        ),
                        trailing: IconButton(
                          tooltip: 'Copy ${line.text}',
                          icon: Icon(Icons.copy_rounded,
                              size: 19, color: CodeLockColor.infoText),
                          onPressed: () {
                            detectOnTap();
                            ScamGuard.copy(context,
                                text: line.text, label: 'Text');
                          },
                        ),
                      ),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }
}
