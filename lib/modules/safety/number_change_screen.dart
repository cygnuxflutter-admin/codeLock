import 'package:code_lock/premium/module_access.dart';
import 'package:code_lock/premium/module_gate.dart';
import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:code_lock/services/number_change_service.dart';
import 'package:code_lock/widget/settings_group.dart';
import 'package:code_lock/app_routes.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../home_screen/home_screen_controller.dart' hide Status;

/// Step 1: the old and the new number.
class NumberChangeScreen extends StatefulWidget {
  const NumberChangeScreen({Key? key}) : super(key: key);

  @override
  State<NumberChangeScreen> createState() => _NumberChangeScreenState();
}

class _NumberChangeScreenState extends State<NumberChangeScreen> {
  final NumberChange? _saved = NumberChange.load();
  late final TextEditingController _old =
      TextEditingController(text: _saved?.oldNumber ?? '');
  late final TextEditingController _new =
      TextEditingController(text: _saved?.newNumber ?? '');

  @override
  void dispose() {
    _old.dispose();
    _new.dispose();
    super.dispose();
  }

  Future<void> _find() async {
    detectOnTap();
    FocusScope.of(context).unfocus();
    if (!NumberChange.isUsable(_old.text) ||
        !NumberChange.isUsable(_new.text)) {
      showSafetyMessage(context, 'Enter both numbers in full.');
      return;
    }
    if (NumberChange.localDigits(_old.text) ==
        NumberChange.localDigits(_new.text)) {
      showSafetyMessage(context, 'The two numbers are the same.');
      return;
    }
    final isSame =
        _saved?.oldNumber == _old.text && _saved?.newNumber == _new.text;
    final change = NumberChange(
      oldNumber: _old.text,
      newNumber: _new.text,
      done: isSame ? _saved!.done : null,
    );
    await change.save();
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
          controller: _old,
          keyboardType: TextInputType.phone,
        ),
        SafetyField(
          key: const Key('new_number'),
          label: 'New number',
          controller: _new,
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

class _NumberListScreenState extends State<NumberListScreen> {
  final HomeScreenController _vault = Get.find<HomeScreenController>();
  late final List<NumberHit> _hits =
      widget.change.find(_vault.titles, _vault.descriptions);
  late final int _unknown = NumberChange.withoutNumber(
          _vault.titles, _vault.descriptions, _vault.categoryNameFor)
      .length;

  @override
  Widget build(BuildContext context) {
    final change = widget.change;
    final doneCount = _hits.where((h) => change.done.contains(h.id)).length;
    return SettingsScaffold(
      title: 'Accounts to update',
      onBack: safetyBack,
      bottomBar: const SafetyBanner('number_list_screen'),
      children: [
        SafetyHeading(
          _hits.isEmpty
              ? 'No record has this number'
              : '$doneCount of ${_hits.length} done',
          text: _hits.isEmpty
              ? 'CodeLock can only find a number that is saved in a record.'
              : 'Change the number at each bank, app or website. Then tick it '
                  'here.',
        ),
        if (_hits.isNotEmpty)
          SettingsGroup(
            children: [
              for (final hit in _hits)
                SafetyRow(
                  title: hit.title.titleName ?? 'Untitled record',
                  subtitle: hit.fieldNames,
                  isTicked: change.done.contains(hit.id),
                  onTap: () {
                    detectOnTap();
                    setState(() {
                      if (!change.done.remove(hit.id)) change.done.add(hit.id);
                    });
                    change.save();
                  },
                ),
            ],
          ),
        if (_unknown > 0)
          SafetyNote(
            '$_unknown bank and card ${_unknown == 1 ? 'record has' : 'records have'} '
            'no phone number saved. CodeLock cannot tell if they use the old '
            'one, so check them yourself.',
            color: CodeLockColor.accentAmber,
          ),
        const SafetyNote('Other accounts may use this number too, such as your '
            'ID documents and shopping apps.'),
        if (_hits.isNotEmpty)
          SafetyButton(
            'Next: update my records',
            key: const Key('number_next'),
            onPressed: () {
              detectOnTap();
              openModule(context, AppModule.numberChange,
                  onAllowed: () => Get.to(
                      () => NumberUpdateScreen(change: change, hits: _hits)));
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

class _NumberUpdateScreenState extends State<NumberUpdateScreen> {
  bool _isSaving = false;

  void _leave() => Get.until((route) =>
      route.settings.name == AppRoutes.SafetyToolsScreen || route.isFirst);

  Future<void> _apply() async {
    detectOnTap();
    setState(() => _isSaving = true);
    final vault = Get.find<HomeScreenController>();
    try {
      final count = await widget.change.apply(widget.hits, AppDataBase());
      await ModuleAccess.use(AppModule.numberChange);
      await NumberChange.clear();
      await vault.getTitleData();
      if (!mounted) return;
      showSafetyMessage(context,
          'New number saved in $count ${count == 1 ? 'record' : 'records'}.');
      _leave();
    } catch (_) {
      await vault.getTitleData();
      if (!mounted) return;
      setState(() => _isSaving = false);
      showSafetyMessage(context,
          'Not every record could be changed. Go back and search again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final change = widget.change;
    final changing =
        widget.hits.where((h) => h.replaceable.isNotEmpty).toList();
    final kept = widget.hits
        .where((h) => h.replaceable.length < h.fields.length)
        .map((h) => h.title.titleName ?? 'Untitled record')
        .toList();
    final open = widget.hits.where((h) => !change.done.contains(h.id)).length;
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
            onPressed: _isSaving ? null : _apply,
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
