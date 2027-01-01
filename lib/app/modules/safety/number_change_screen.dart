import 'package:code_lock/app/core/utils/owns_controller.dart';
import 'package:code_lock/app/modules/safety/number_change_controller.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/modules/premium/module_gate.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/data/services/vault/number_change_service.dart';
import 'package:code_lock/app/core/widgets/settings_group.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Step 1: the old and the new number.
class NumberChangeScreen extends StatefulWidget {
  const NumberChangeScreen({Key? key}) : super(key: key);

  @override
  State<NumberChangeScreen> createState() => _NumberChangeScreenState();
}

class _NumberChangeScreenState extends State<NumberChangeScreen>
    with OwnsController<NumberChangeScreen, NumberChangeController> {
  @override
  NumberChangeController createController() => NumberChangeController();

  Future<void> _find() async {
    detectOnTap();
    FocusScope.of(context).unfocus();
    final problem = controller.problem;
    if (problem != null) {
      showSafetyMessage(context, problem);
      return;
    }
    final change = await controller.start();
    Get.to(() => NumberListScreen(change: change));
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: 'Changing my number',
      onBack: safetyBack,
      bottomBar: const SafetyBanner('number_change_screen'),
      children: [
        const SafetyHeading(
          'Move your accounts before the old SIM stops',
          text: 'CodeLock looks through your records for the old number. The '
              'search happens on this phone.',
        ),
        SafetyField(
          key: const Key('old_number'),
          label: 'Old number',
          controller: controller.oldNumber,
          keyboardType: TextInputType.phone,
        ),
        SafetyField(
          key: const Key('new_number'),
          label: 'New number',
          controller: controller.newNumber,
          keyboardType: TextInputType.phone,
        ),
        SafetyNote(
          'Keep the old SIM active until every account is done. Many sites '
          'send an OTP to the old number first.',
          icon: Icons.sim_card_outlined,
          color: CodeLockColor.accentAmber,
        ),
        SafetyButton('Find my accounts',
            key: const Key('number_find'), onPressed: _find),
      ],
    );
  }
}

/// Step 2: tick off each account, then update the saved records.
class NumberListScreen extends StatefulWidget {
  const NumberListScreen({Key? key, required this.change}) : super(key: key);

  final NumberChange change;

  @override
  State<NumberListScreen> createState() => _NumberListScreenState();
}

class _NumberListScreenState extends State<NumberListScreen>
    with OwnsController<NumberListScreen, NumberListController> {
  @override
  NumberListController createController() =>
      NumberListController(widget.change);

  @override
  Widget build(BuildContext context) {
    final change = widget.change;
    final doneCount = controller.doneCount;
    return SettingsScaffold(
      title: 'Accounts to update',
      onBack: safetyBack,
      bottomBar: const SafetyBanner('number_list_screen'),
      children: [
        SafetyHeading(
          controller.hits.isEmpty
              ? 'No record has this number'
              : '$doneCount of ${controller.hits.length} done',
          text: controller.hits.isEmpty
              ? 'CodeLock can only find a number that is saved in a record.'
              : 'Change the number at each bank, app or website. Then tick it '
                  'here.',
        ),
        if (controller.hits.isNotEmpty)
          SettingsGroup(
            children: [
              for (final hit in controller.hits)
                SafetyRow(
                  title: hit.title.titleName ?? 'Untitled record',
                  subtitle: hit.fieldNames,
                  isTicked: change.done.contains(hit.id),
                  onTap: () {
                    detectOnTap();
                    controller.toggle(hit);
                  },
                ),
            ],
          ),
        if (controller.unknownCount > 0)
          SafetyNote(
            '${controller.unknownCount} bank and card ${controller.unknownCount == 1 ? 'record has' : 'records have'} '
            'no phone number saved. CodeLock cannot tell if they use the old '
            'one, so check them yourself.',
            color: CodeLockColor.accentAmber,
          ),
        const SafetyNote('Other accounts may use this number too, such as your '
            'ID documents and shopping apps.'),
        if (controller.hits.isNotEmpty)
          SafetyButton(
            'Next: update my records',
            key: const Key('number_next'),
            onPressed: () {
              detectOnTap();
              openModule(context, AppModule.numberChange,
                  onAllowed: () => Get.to(() => NumberUpdateScreen(
                      change: change, hits: controller.hits)));
            },
          ),
      ],
    );
  }
}

/// Step 3: change the number inside CodeLock, after showing exactly where.
class NumberUpdateScreen extends StatefulWidget {
  const NumberUpdateScreen({Key? key, required this.change, required this.hits})
      : super(key: key);

  final NumberChange change;
  final List<NumberHit> hits;

  @override
  State<NumberUpdateScreen> createState() => _NumberUpdateScreenState();
}

class _NumberUpdateScreenState extends State<NumberUpdateScreen>
    with OwnsController<NumberUpdateScreen, NumberUpdateController> {
  @override
  NumberUpdateController createController() =>
      NumberUpdateController(widget.change, widget.hits);

  void _leave() => Get.until((route) =>
      route.settings.name == AppRoutes.SafetyToolsScreen || route.isFirst);

  Future<void> _apply() async {
    detectOnTap();
    final count = await controller.apply();
    if (!mounted) return;
    showSafetyMessage(
        context,
        count == null
            ? 'Not every record could be changed. Go back and search again.'
            : 'New number saved in $count ${count == 1 ? 'record' : 'records'}.');
    if (count != null) _leave();
  }

  @override
  Widget build(BuildContext context) {
    final change = widget.change;
    final changing = controller.changing;
    final kept = controller.keptNames;
    final open = controller.openCount;
    return SettingsScaffold(
      title: 'Update your records',
      onBack: safetyBack,
      children: [
        SafetyHeading(
          open == 0
              ? 'Every account is ticked'
              : '$open ${open == 1 ? 'account is' : 'accounts are'} not '
                  'ticked yet',
          text: 'Change the number inside CodeLock too, so your records stay '
              'right.',
        ),
        SettingsGroup(
          children: [
            SafetyRow(title: 'Old number', subtitle: change.oldNumber),
            SafetyRow(title: 'New number', subtitle: change.newNumber),
          ],
        ),
        if (changing.isNotEmpty)
          SettingsGroup(
            title: 'What will change',
            children: [
              for (final hit in changing)
                for (final field in hit.replaceable)
                  SafetyRow(
                    title: '${hit.title.titleName}, ${field.subName}',
                    subtitle: '${field.value!.text}\n'
                        'becomes ${change.replaceIn(field.value!.text)}',
                  ),
            ],
          ),
        if (kept.isNotEmpty)
          SafetyNote(
            'Not changed: a UPI ID, account number or card number in '
            '${kept.join(', ')}. Check it and edit it yourself if needed.',
            color: CodeLockColor.accentAmber,
          ),
        const SafetyNote(
          'This changes only your CodeLock records. It does not change the '
          'number at your bank or any website.',
        ),
        if (changing.isNotEmpty)
          SafetyButton(
            'Change number in ${changing.length} '
            '${changing.length == 1 ? 'record' : 'records'}',
            key: const Key('number_apply'),
            onPressed: controller.isSaving ? null : _apply,
          ),
        SafetyButton(
          'Leave records as they are',
          isPrimary: false,
          onPressed: () {
            detectOnTap();
            _leave();
          },
        ),
      ],
    );
  }
}
