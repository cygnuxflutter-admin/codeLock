import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/modules/info_add_value_screen/Info_add_value_screen_controller.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// A field of the form, with a reminder below a password or code that came from
/// a request to the assistant.
class FilledSecretField extends StatelessWidget {
  const FilledSecretField(
      {Key? key, required this.isFilled, required this.child})
      : super(key: key);

  final bool isFilled;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          child,
          if (isFilled)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
              child: Text(
                'Filled from your message. Tap the eye to check it before '
                'saving.',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: CodeLockColor.white,
                ),
              ),
            ),
        ],
      );
}

/// On the add screen: says what the assistant filled in and what it left out.
class PrefillNote extends StatelessWidget {
  const PrefillNote({Key? key, required this.controller}) : super(key: key);

  final InfoAddValueScreenController controller;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Obx(() {
        final filled = controller.filledCount.value;
        return Column(
          children: [
            if (filled > 0)
              SafetyNote(
                '$filled ${filled == 1 ? 'field was' : 'fields were'} '
                'filled for you. Check every value before you save.',
                icon: Icons.fact_check_outlined,
              ),
            if (controller.hasNoFieldForSecret.value)
              const SafetyNote(
                'The password or code you typed does not fit a field here, so '
                'it was left out.',
                icon: Icons.info_outline_rounded,
              ),
          ],
        );
      }),
    );
  }
}
