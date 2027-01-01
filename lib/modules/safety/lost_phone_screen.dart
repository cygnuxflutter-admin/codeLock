import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:code_lock/modules/safety/scam_guard.dart';
import 'package:code_lock/services/lost_phone_plan.dart';
import 'package:code_lock/widget/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

import '../home_screen/home_screen_controller.dart' hide Status;

/// Step 1: choose the accounts to secure first.
class LostPhoneScreen extends StatefulWidget {
  const LostPhoneScreen({Key? key}) : super(key: key);

  @override
  State<LostPhoneScreen> createState() => _LostPhoneScreenState();
}

class _LostPhoneScreenState extends State<LostPhoneScreen> {
  final LostPhonePlan _plan = LostPhonePlan.load();
  late final List<LostPlanItem> _items;
  bool _showsOnline = false;

  @override
  void initState() {
    super.initState();
    final vault = Get.find<HomeScreenController>();
    _items = LostPhonePlan.itemsFrom(
      titles: vault.titles,
      descriptions: vault.descriptions,
      categoryNameFor: vault.categoryNameFor,
    );
  }

  Future<void> _editHelpline(LostPlanItem item) async {
    detectOnTap();
    final input = TextEditingController(text: _plan.helplineFor(item));
    final number = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        backgroundColor: CodeLockColor.bgGradientStart,
        title: Text('Helpline for ${item.name}',
            style: TextStyle(fontSize: 18, color: CodeLockColor.white)),
        content: SafetyField(
          label: 'Phone number',
          hint: 'From the back of your card',
          controller: input,
          keyboardType: TextInputType.phone,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(dialog, input.text.trim()),
              child: const Text('Save')),
        ],
      ),
    );
    if (number == null || !mounted) return;
    setState(() => _plan.helplines[item.titleId] = number);
    await _plan.save();
  }

  @override
  Widget build(BuildContext context) {
    final withoutHelpline = _items
        .where((i) =>
            _plan.includes(i) &&
            i.wantsHelpline &&
            _plan.helplineFor(i).isEmpty)
        .length;
    final hiddenCount = _items
        .where((i) => i.kind == AccountKind.login && !_plan.includes(i))
        .length;
    return SettingsScaffold(
      title: 'Lost phone plan',
      onBack: safetyBack,
      bottomBar: const SafetyBanner('lost_phone_screen'),
      children: [
        const SafetyHeading(
          'If your phone is lost, secure these first',
          text: 'We put them in a sensible order. Untick any you do not need.',
        ),
        if (_items.isEmpty)
          const SafetyNote(
              'No accounts are saved yet. Add your email, bank and card '
              'records first. The plan still has the general steps.')
        else
          SettingsGroup(
            children: [
              for (final item in _items.where((i) =>
                  _showsOnline ||
                  i.kind != AccountKind.login ||
                  _plan.includes(i)))
                SafetyRow(
                  title: item.name,
                  subtitle: _plan.helplineFor(item).isEmpty
                      ? item.reason
                      : '${item.reason}, helpline ${_plan.helplineFor(item)}',
                  isTicked: _plan.includes(item),
                  onTap: () {
                    detectOnTap();
                    setState(() => _plan.toggle(item));
                    _plan.save();
                  },
                  trailing: item.wantsHelpline && _plan.includes(item)
                      ? IconButton(
                          tooltip: 'Helpline for ${item.name}',
                          onPressed: () => _editHelpline(item),
                          icon: Icon(
                            _plan.helplineFor(item).isEmpty
                                ? Icons.add_call
                                : Icons.edit_outlined,
                            size: 21,
                            color: CodeLockColor.accentVibrant,
                          ),
                        )
                      : item.kind == AccountKind.login
                          ? null
                          : SafetyTag(
                              item.isUrgent ? 'Urgent' : 'Soon',
                              color: item.isUrgent
                                  ? CodeLockColor.accentRose
                                  : CodeLockColor.accentAmber,
                            ),
                ),
              if (!_showsOnline && hiddenCount > 0)
                SafetyRow(
                  key: const Key('lost_plan_online'),
                  icon: Icons.add_rounded,
                  title: 'Add other online accounts',
                  subtitle: '$hiddenCount more in your vault',
                  onTap: () {
                    detectOnTap();
                    setState(() => _showsOnline = true);
                  },
                ),
            ],
          ),
        if (withoutHelpline > 0)
          SafetyNote(
            '$withoutHelpline of these '
            '${withoutHelpline == 1 ? 'has' : 'have'} no bank helpline. Tap '
            'the phone button and copy it from the back of your card.',
            icon: Icons.add_call,
            color: CodeLockColor.accentAmber,
          ),
        SafetyButton(
          'Next: save it outside this phone',
          key: const Key('lost_plan_next'),
          onPressed: () {
            detectOnTap();
            Get.to(() => LostPhonePlanScreen(plan: _plan, items: _items));
          },
        ),
      ],
    );
  }
}

/// Step 2: the finished plan, to share and to follow.
class LostPhonePlanScreen extends StatefulWidget {
  const LostPhonePlanScreen({Key? key, required this.plan, required this.items})
      : super(key: key);

  final LostPhonePlan plan;
  final List<LostPlanItem> items;

  @override
  State<LostPhonePlanScreen> createState() => _LostPhonePlanScreenState();
}

class _LostPhonePlanScreenState extends State<LostPhonePlanScreen> {
  final Set<int> _done = {};

  @override
  Widget build(BuildContext context) {
    final steps = widget.plan.steps(widget.items);
    return SettingsScaffold(
      title: 'My lost phone plan',
      onBack: safetyBack,
      children: [
        const SafetyHeading(
          'Save your plan',
          text: 'Keep it somewhere else, because this app goes with the '
              'phone. Share it to someone you trust, or to yourself to print.',
        ),
        SafetyButton(
          'Share the plan',
          key: const Key('lost_plan_share'),
          onPressed: () {
            detectOnTap();
            Share.share(widget.plan.shareText(widget.items),
                subject: 'My lost phone plan');
          },
        ),
        SafetyNote(
          'It has account names, the order and helplines. No passwords, PINs '
          'or card numbers. Anyone who sees it learns which banks you use.',
          icon: Icons.visibility_outlined,
          color: CodeLockColor.accentAmber,
        ),
        SettingsGroup(
          title: 'If the phone is lost, start from the top',
          children: [
            for (int i = 0; i < steps.length; i++)
              SafetyRow(
                title: '${i + 1}. ${steps[i].title}',
                subtitle: steps[i].detail,
                isTicked: _done.contains(i),
                onTap: () {
                  detectOnTap();
                  setState(
                      () => _done.contains(i) ? _done.remove(i) : _done.add(i));
                },
              ),
          ],
        ),
        const SizedBox(height: 12),
        const SafetyHeading('Money already gone?',
            text: 'Report it straight away.'),
        const IndiaHelplines(),
        const SafetyNote(
            'CodeLock cannot lock or find a lost phone from far away.'),
      ],
    );
  }
}
