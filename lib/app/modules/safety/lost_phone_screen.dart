import 'package:code_lock/app/core/utils/owns_controller.dart';
import 'package:code_lock/app/modules/safety/lost_phone_controller.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/modules/safety/scam_guard.dart';
import 'package:code_lock/app/data/services/vault/lost_phone_plan.dart';
import 'package:code_lock/app/core/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:share_plus/share_plus.dart';

/// Step 1: choose the accounts to secure first.
class LostPhoneScreen extends StatefulWidget {
  const LostPhoneScreen({Key? key}) : super(key: key);

  @override
  State<LostPhoneScreen> createState() => _LostPhoneScreenState();
}

class _LostPhoneScreenState extends State<LostPhoneScreen>
    with OwnsController<LostPhoneScreen, LostPhoneController> {
  @override
  LostPhoneController createController() => LostPhoneController();

  Future<void> _editHelpline(LostPlanItem item) async {
    detectOnTap();
    final input =
        TextEditingController(text: controller.plan.helplineFor(item));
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
    await controller.setHelpline(item, number);
  }

  @override
  Widget build(BuildContext context) {
    final plan = controller.plan;
    final withoutHelpline = controller.withoutHelpline;
    final hiddenCount = controller.hiddenCount;
    return SettingsScaffold(
      title: 'Lost phone plan',
      onBack: safetyBack,
      bottomBar: const SafetyBanner('lost_phone_screen'),
      children: [
        const SafetyHeading(
          'If your phone is lost, secure these first',
          text: 'We put them in a sensible order. Untick any you do not need.',
        ),
        if (controller.items.isEmpty)
          const SafetyNote(
              'No accounts are saved yet. Add your email, bank and card '
              'records first. The plan still has the general steps.')
        else
          SettingsGroup(
            children: [
              for (final item in controller.shownItems)
                SafetyRow(
                  title: item.name,
                  subtitle: plan.helplineFor(item).isEmpty
                      ? item.reason
                      : '${item.reason}, helpline ${plan.helplineFor(item)}',
                  isTicked: plan.includes(item),
                  onTap: () {
                    detectOnTap();
                    controller.toggle(item);
                  },
                  trailing: item.wantsHelpline && plan.includes(item)
                      ? IconButton(
                          tooltip: 'Helpline for ${item.name}',
                          onPressed: () => _editHelpline(item),
                          icon: Icon(
                            plan.helplineFor(item).isEmpty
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
              if (!controller.showsOnline && hiddenCount > 0)
                SafetyRow(
                  key: const Key('lost_plan_online'),
                  icon: Icons.add_rounded,
                  title: 'Add other online accounts',
                  subtitle: '$hiddenCount more in your vault',
                  onTap: () {
                    detectOnTap();
                    controller.showOnline();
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
            Get.to(
                () => LostPhonePlanScreen(plan: plan, items: controller.items));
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
