import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart'
    hide Status;
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/modules/safety/scam_guard.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/vault/lost_phone_plan.dart';
import 'package:code_lock/app/data/services/assistant/vault_assistant_service.dart';
import 'package:code_lock/app/core/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Settings of the big-text home screen. The vault and lock are the same.
class SimpleMode {
  static bool get isOn => LocalData.getFlag(SharedKey.simpleMode);
  static bool get isVeryBig => LocalData.getFlag(SharedKey.simpleVeryBig);
  static bool get hidesEdit =>
      LocalData.getFlag(SharedKey.simpleHideEdit, orElse: true);

  /// Simple mode is on, and it hides Edit and Delete.
  static bool get blocksEdit => isOn && hidesEdit;
  static bool get _warns =>
      LocalData.getFlag(SharedKey.simpleScamWarning, orElse: true);

  /// In simple mode passwords ask the scam question too, not only PINs.
  static bool get warnsForPasswords => isOn && _warns;

  static double get textScale => isVeryBig ? 1.5 : 1.25;

  static Future<void> set(bool isOn) async {
    await LocalData.setFlag(SharedKey.simpleMode, isOn);
    Get.offAllNamed(AppRoutes.HomeScreen);
  }
}

class SimpleModeSetupScreen extends StatefulWidget {
  const SimpleModeSetupScreen({Key? key}) : super(key: key);

  @override
  State<SimpleModeSetupScreen> createState() => _SimpleModeSetupScreenState();
}

class _SimpleModeSetupScreenState extends State<SimpleModeSetupScreen> {
  Future<void> _set(String key, bool value) async {
    detectOnTap();
    await LocalData.setFlag(key, value);
    if (mounted) setState(() {});
  }

  Widget _size(String title, bool isVeryBig, double fontSize) {
    final isSelected = SimpleMode.isVeryBig == isVeryBig;
    return SafetyRow(
      title: title,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Aa',
              style: TextStyle(
                  fontSize: fontSize,
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.white)),
          const SizedBox(width: 12),
          Icon(
            isSelected
                ? Icons.radio_button_checked_rounded
                : Icons.radio_button_off_rounded,
            semanticLabel: isSelected ? 'Selected' : null,
            color: isSelected
                ? CodeLockColor.accentVibrant
                : CodeLockColor.infoText,
          ),
        ],
      ),
      onTap: () => _set(SharedKey.simpleVeryBig, isVeryBig),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: 'Simple mode',
      onBack: safetyBack,
      bottomBar: const SafetyBanner('simple_mode_setup_screen'),
      children: [
        const SafetyHeading(
          'Easier for parents and grandparents',
          text: 'Same vault and same passcode, with bigger text and only the '
              'buttons they need.',
        ),
        SettingsGroup(
          title: 'Text size',
          children: [_size('Big', false, 19), _size('Very big', true, 25)],
        ),
        SettingsGroup(
          title: 'Keep these safe',
          children: [
            SafetyRow(
              title: 'Hide Delete and Edit',
              subtitle: 'So nothing is removed by mistake',
              isTicked: SimpleMode.hidesEdit,
              onTap: () =>
                  _set(SharedKey.simpleHideEdit, !SimpleMode.hidesEdit),
            ),
            SafetyRow(
              title: 'Show a scam warning before copying a password',
              subtitle: 'PINs and CVVs always show it',
              isTicked: SimpleMode._warns,
              onTap: () =>
                  _set(SharedKey.simpleScamWarning, !SimpleMode._warns),
            ),
          ],
        ),
        const SafetyNote(
            'You can go back to normal mode any time, by unlocking again.'),
        SafetyButton(
          'Turn on simple mode',
          key: const Key('simple_mode_on'),
          onPressed: () {
            detectOnTap();
            SimpleMode.set(true);
          },
        ),
      ],
    );
  }
}

/// Bigger text for everything below it.
class _BigText extends StatelessWidget {
  const _BigText({Key? key, required this.child}) : super(key: key);

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(SimpleMode.textScale)),
        child: child,
      );
}

class _BigButton extends StatelessWidget {
  const _BigButton({
    Key? key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  }) : super(key: key);

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? CodeLockColor.accentVibrant;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: color == null
            ? CodeLockColor.cardGradientStart
            : tint.withValues(alpha: 0.12),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: CodeLockColor.glassBorder),
        ),
        child: InkWell(
          onTap: () {
            detectOnTap();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            child: Row(
              children: [
                Icon(icon, size: 34, color: tint),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: CodeLockColor.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Widget _bigPage({
  required List<Widget> children,
}) =>
    Scaffold(
      backgroundColor: CodeLockColor.bgGradientStart,
      body: SafeArea(
        child: _BigText(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
                children: children,
              ),
            ),
          ),
        ),
      ),
    );

/// Replaces the normal home screen while simple mode is on.
class SimpleHomeScreen extends StatefulWidget {
  const SimpleHomeScreen({Key? key}) : super(key: key);

  @override
  State<SimpleHomeScreen> createState() => _SimpleHomeScreenState();
}

class _SimpleHomeScreenState extends State<SimpleHomeScreen> {
  final HomeScreenController _vault = Get.find<HomeScreenController>();
  final TextEditingController _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Map<AccountKind?, List<TitleModel>> _groups() {
    final kinds = {
      for (final item in LostPhonePlan.itemsFrom(
        titles: _vault.titles,
        descriptions: _vault.descriptions,
        categoryNameFor: _vault.categoryNameFor,
      ))
        item.titleId: item.kind,
    };
    final groups = <AccountKind?, List<TitleModel>>{};
    for (final title in _vault.titles) {
      groups.putIfAbsent(kinds[title.titleId], () => []).add(title);
    }
    return groups;
  }

  void _openList(String title, List<TitleModel> records) =>
      Get.to(() => SimpleListScreen(title: title, records: records));

  Future<void> _backToNormal() async {
    if (await MasterPassword.ask()) await SimpleMode.set(false);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      _vault.insights.value;
      final groups = _groups();
      final query = _search.text.trim();
      final found = _vault.searchTitles(query);
      final banks = [
        ...?groups[AccountKind.bank],
        ...?groups[AccountKind.upi],
      ];
      final cards = groups[AccountKind.card] ?? const [];
      final passwords = [
        ...?groups[AccountKind.email],
        ...?groups[AccountKind.login],
      ];
      final others = groups[null] ?? const [];
      return _bigPage(
        children: [
          Text(
            'What do you need?',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: CodeLockColor.white,
            ),
          ),
          SafetyField(
            key: const Key('simple_search'),
            label: 'Type a name to search',
            controller: _search
              ..removeListener(_onSearch)
              ..addListener(_onSearch),
          ),
          if (query.isNotEmpty) ...[
            if (found.isEmpty)
              const SafetyNote('Nothing saved with that name.'),
            for (final title in found) _RecordButton(title: title),
          ] else ...[
            _BigButton(
              icon: Icons.account_balance_rounded,
              label: 'My banks',
              onTap: () => _openList('My banks', banks),
            ),
            _BigButton(
              icon: Icons.credit_card_rounded,
              label: 'My cards',
              onTap: () => _openList('My cards', cards),
            ),
            _BigButton(
              icon: Icons.password_rounded,
              label: 'My passwords',
              onTap: () => _openList('My passwords', passwords),
            ),
            if (others.isNotEmpty)
              _BigButton(
                icon: Icons.folder_rounded,
                label: 'Other records',
                onTap: () => _openList('Other records', others),
              ),
            _BigButton(
              icon: Icons.phone_in_talk_rounded,
              label: 'Is someone asking for a PIN?',
              color: CodeLockColor.accentRose,
              onTap: () =>
                  Get.to(() => const _BigText(child: ScamCheckScreen())),
            ),
            const SizedBox(height: 12),
            TextButton(
              key: const Key('simple_mode_off'),
              onPressed: _backToNormal,
              child: Text(
                'Back to normal mode',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: CodeLockColor.accentVibrant,
                ),
              ),
            ),
          ],
        ],
      );
    });
  }

  void _onSearch() => setState(() {});
}

class _RecordButton extends StatelessWidget {
  const _RecordButton({Key? key, required this.title}) : super(key: key);

  final TitleModel title;

  @override
  Widget build(BuildContext context) => _BigButton(
        icon: Icons.lock_outline_rounded,
        label: (title.titleName ?? '').trim().isEmpty
            ? 'Untitled record'
            : title.titleName!.trim(),
        onTap: () => Get.to(() => SimpleRecordScreen(title: title)),
      );
}

Widget _bigBack() => Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: safetyBack,
        icon: Icon(Icons.arrow_back_rounded,
            size: 26, color: CodeLockColor.white),
        label: Text('Back',
            style: TextStyle(fontSize: 17, color: CodeLockColor.white)),
      ),
    );

class SimpleListScreen extends StatelessWidget {
  const SimpleListScreen({Key? key, required this.title, required this.records})
      : super(key: key);

  final String title;
  final List<TitleModel> records;

  @override
  Widget build(BuildContext context) => _bigPage(
        children: [
          _bigBack(),
          SafetyHeading(title),
          if (records.isEmpty) const SafetyNote('Nothing is saved here yet.'),
          for (final record in records) _RecordButton(title: record),
        ],
      );
}

class SimpleRecordScreen extends StatefulWidget {
  const SimpleRecordScreen({Key? key, required this.title}) : super(key: key);

  final TitleModel title;

  @override
  State<SimpleRecordScreen> createState() => _SimpleRecordScreenState();
}

class _SimpleRecordScreenState extends State<SimpleRecordScreen>
    with WidgetsBindingObserver {
  final HomeScreenController _vault = Get.find<HomeScreenController>();
  final Set<int> _shown = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _shown.isNotEmpty) {
      setState(_shown.clear);
    }
  }

  Future<void> _openNormal() async {
    detectOnTap();
    await Get.toNamed(
      AppRoutes.DescriptionScreen,
      arguments: {
        'titleId': widget.title.titleId,
        'titleName': widget.title.titleName,
        'catId': widget.title.catId,
        'catName': _vault.categoryNameFor(widget.title.catId),
        'imgId': _vault.categoryImgIdFor(widget.title.catId),
        'isEditMode': false,
      },
    );
    await _vault.getTitleData();
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final fields = VaultAssistantService.fieldsOf(
        widget.title.titleId, _vault.descriptions);
    final hasMore = _vault.descriptions.any((d) =>
        d.titleId == widget.title.titleId &&
        (d.subFieldType == '5' || d.subFieldType == '11') &&
        !const ['', 'null'].contains((d.value?.text ?? '').trim()));
    return _bigPage(
      children: [
        _bigBack(),
        SafetyHeading(widget.title.titleName ?? 'Record'),
        for (int i = 0; i < fields.length; i++) _field(i, fields[i]),
        if (hasMore)
          const SafetyNote(
              'This record also has a photo or a 2FA code. Go back to normal '
              'mode to see it.'),
        SafetyNote(
          'Never tell anyone your PIN or OTP. Not even the bank.',
          icon: Icons.warning_amber_rounded,
          color: CodeLockColor.accentRose,
        ),
        if (!SimpleMode.hidesEdit)
          SafetyButton('Open to edit',
              isPrimary: false, onPressed: _openNormal),
      ],
    );
  }

  Widget _field(int index, AssistantField field) {
    final isHidden = field.isSensitive && !_shown.contains(index);
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CodeLockColor.cardGradientStart,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: CodeLockColor.glassBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(field.name,
              style: TextStyle(fontSize: 14, color: CodeLockColor.infoText)),
          const SizedBox(height: 4),
          Text(
            isHidden ? '••••••••' : field.value,
            semanticsLabel: isHidden ? 'Hidden' : null,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: CodeLockColor.white,
            ),
          ),
          if (field.isSensitive)
            SafetyButton(
              isHidden ? 'Show' : 'Hide',
              onPressed: () {
                detectOnTap();
                setState(
                    () => isHidden ? _shown.add(index) : _shown.remove(index));
              },
            ),
          SafetyButton(
            'Copy',
            isPrimary: false,
            onPressed: () {
              detectOnTap();
              ScamGuard.copy(context, text: field.value, label: field.name);
            },
          ),
        ],
      ),
    );
  }
}
