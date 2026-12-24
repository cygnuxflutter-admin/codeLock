import 'package:code_lock/modules/info_add_value_screen/Info_add_value_screen_controller.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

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
