import 'package:code_lock/premium/module_access.dart';
import 'package:code_lock/premium/module_gate.dart';
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/models/get_database/get_description.dart';
import 'package:code_lock/models/get_database/get_titles.dart';
import 'package:code_lock/models/insert_database/description_insert.dart';
import 'package:code_lock/models/insert_database/title_insert.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:code_lock/widget/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../home_screen/home_screen_controller.dart' hide Status;

class BusinessType {
  final String name;
  final String subtitle;
  final IconData icon;
  final List<QuickTemplateField> fields;

  const BusinessType(this.name, this.subtitle, this.icon, this.fields);
}

/// Business papers, kept as ordinary records in one "Business" category, so
/// they are encrypted, searched and backed up like everything else.
class BusinessVault {
  /// Fields a record gets when it is added from the category itself.
  static const QuickTemplatePreset category = QuickTemplatePreset(
    id: 'business',
    title: 'Business',
    subtitle: 'GST, licences and digital signature',
    categoryName: 'Business',
    imgId: 'i8',
    matchKeywords: ['business'],
    icon: Icons.storefront_rounded,
    fields: [
      QuickTemplateField(name: 'Registration Number', fieldType: 1),
      QuickTemplateField(name: 'Valid To', fieldType: 6),
      QuickTemplateField(name: 'Portal User Name', fieldType: 1),
      QuickTemplateField(name: 'Portal Password', fieldType: 2),
      QuickTemplateField(name: 'Notes', fieldType: 10),
    ],
  );

  static const List<BusinessType> types = [
    BusinessType('Digital signature', 'Certificate dates and token password',
        Icons.draw_outlined, [
      QuickTemplateField(name: 'Name On Certificate', fieldType: 1),
      QuickTemplateField(name: 'Issued By', fieldType: 1),
      // Not "Valid From": the expiry check would read it as an end date.
      QuickTemplateField(name: 'Start Date', fieldType: 6),
      QuickTemplateField(name: 'Valid To', fieldType: 6),
      QuickTemplateField(name: 'USB Token Password', fieldType: 2),
    ]),
    BusinessType('GST registration', 'Number and portal login',
        Icons.receipt_long_outlined, [
      QuickTemplateField(name: 'GSTIN', fieldType: 1),
      QuickTemplateField(name: 'Business Name', fieldType: 1),
      QuickTemplateField(name: 'Portal User Name', fieldType: 1),
      QuickTemplateField(name: 'Portal Password', fieldType: 2),
    ]),
    BusinessType('Licence', 'Shop, trade, food or other licence',
        Icons.workspace_premium_outlined, [
      QuickTemplateField(name: 'Licence Number', fieldType: 1),
      QuickTemplateField(name: 'Issued By', fieldType: 1),
      QuickTemplateField(name: 'Valid To', fieldType: 6),
    ]),
    BusinessType('Business bank account', 'Current account details',
        Icons.account_balance_outlined, [
      QuickTemplateField(name: 'Account Number', fieldType: 0),
      QuickTemplateField(name: 'IFSC Code', fieldType: 1),
      QuickTemplateField(name: 'Bank Helpline', fieldType: 4),
    ]),
    BusinessType('Monthly date', 'A date you set, such as a GST return',
        Icons.event_repeat_rounded, [
      QuickTemplateField(
          name: VaultInsightsService.monthlyDueDayField, fieldType: 0),
      QuickTemplateField(name: 'Notes', fieldType: 10),
    ]),
  ];

  static List<TitleModel> records(HomeScreenController vault) {
    final match =
        VaultInsightsService.findMatchingCategory(category, vault.catMainTable);
    if (match == null) return const [];
    return vault.titles.where((t) => t.catId == match.catId).toList();
  }

  /// The end date, or next monthly date, of a record.
  static DateTime? dateOf(
      String? titleId, List<DescriptionModel> descriptions, DateTime now) {
    for (final field in descriptions) {
      if (field.titleId != titleId) continue;
      final name = (field.subName ?? '').toLowerCase();
      final value = (field.value?.text ?? '').trim();
      if (name == VaultInsightsService.monthlyDueDayField.toLowerCase()) {
        final next = VaultInsightsService.nextMonthlyDate(value, now);
        if (next != null) return next;
      } else if (name.contains('valid') || name.contains('expir')) {
        final date = VaultInsightsService.parseFlexibleDate(value);
        if (date != null) return date;
      }
    }
    return null;
  }

  static int daysUntil(DateTime date, DateTime now) =>
      DateTime.utc(date.year, date.month, date.day)
          .difference(DateTime.utc(now.year, now.month, now.day))
          .inDays;

  static String daysLabel(int days) {
    if (days < 0) return 'Expired';
    if (days == 0) return 'Today';
    return days == 1 ? '1 day' : '$days days';
  }
}

class BusinessVaultScreen extends StatefulWidget {
  const BusinessVaultScreen({Key? key}) : super(key: key);

  @override
  State<BusinessVaultScreen> createState() => _BusinessVaultScreenState();
}

class _BusinessVaultScreenState extends State<BusinessVaultScreen> {
  final HomeScreenController _vault = Get.find<HomeScreenController>();

  Future<void> _refresh() async {
    await _vault.getCatMainData();
    await _vault.getTitleData();
    if (mounted) setState(() {});
  }

  void _add() {
    detectOnTap();
    openModule(context, AppModule.business, onAllowed: _chooseType);
  }

  Future<void> _chooseType() async {
    final type = await showModalBottomSheet<BusinessType>(
      context: context,
      isScrollControlled: true,
      backgroundColor: CodeLockColor.bgGradientStart,
      builder: (sheet) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: SettingsGroup(
            title: 'What do you want to add?',
            children: [
              for (final type in BusinessVault.types)
                SafetyRow(
                  icon: type.icon,
                  title: type.name,
                  subtitle: type.subtitle,
                  onTap: () => Navigator.pop(sheet, type),
                ),
            ],
          ),
        ),
      ),
    );
    if (type == null) return;
    await Get.to(() => BusinessAddScreen(type: type));
    await _refresh();
  }

  Future<void> _open(TitleModel title) async {
    detectOnTap();
    await Get.toNamed(
      AppRoutes.DescriptionScreen,
      arguments: {
        'titleId': title.titleId,
        'titleName': title.titleName,
        'catId': title.catId,
        'catName': _vault.categoryNameFor(title.catId),
        'imgId': _vault.categoryImgIdFor(title.catId),
        'isEditMode': false,
      },
    );
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dated = <MapEntry<TitleModel, DateTime>>[];
    final undated = <TitleModel>[];
    for (final record in BusinessVault.records(_vault)) {
      final date =
          BusinessVault.dateOf(record.titleId, _vault.descriptions, now);
      if (date == null) {
        undated.add(record);
      } else {
        dated.add(MapEntry(record, date));
      }
    }
    dated.sort((a, b) => a.value.compareTo(b.value));
    int days(MapEntry<TitleModel, DateTime> e) =>
        BusinessVault.daysUntil(e.value, now);
    final soon = dated.where((e) => days(e) <= 30).toList();
    final later = dated.where((e) => days(e) > 30).toList();

    Widget row(TitleModel title, [DateTime? date]) {
      final left = date == null ? 0 : BusinessVault.daysUntil(date, now);
      return SafetyRow(
        icon: date == null ? Icons.description_outlined : Icons.event_outlined,
        title: title.titleName ?? 'Untitled record',
        subtitle: date == null ? null : DateFormat('d MMM yyyy').format(date),
        trailing: date == null || left > 30
            ? null
            : SafetyTag(BusinessVault.daysLabel(left),
                color: left <= 7
                    ? CodeLockColor.accentRose
                    : CodeLockColor.accentAmber),
        onTap: () => _open(title),
      );
    }

    final isEmpty = dated.isEmpty && undated.isEmpty;
    return SettingsScaffold(
      title: 'Business vault',
      onBack: safetyBack,
      children: [
        SafetyHeading(
          isEmpty
              ? 'Keep your business papers together'
              : soon.isEmpty
                  ? 'Nothing due in the next 30 days'
                  : '${soon.length} due in the next 30 days',
          text: isEmpty
              ? 'Save your GST login, licences and digital signature, and see '
                  'their end dates on Home.'
              : null,
        ),
        if (soon.isNotEmpty)
          SettingsGroup(
              title: 'Next 30 days',
              children: [for (final e in soon) row(e.key, e.value)]),
        if (later.isNotEmpty)
          SettingsGroup(
              title: 'Later',
              children: [for (final e in later) row(e.key, e.value)]),
        if (undated.isNotEmpty)
          SettingsGroup(
              title: 'No end date',
              children: [for (final title in undated) row(title)]),
        SafetyButton('Add a record',
            key: const Key('business_add'), onPressed: _add),
        const SafetyNote(
          'CodeLock does not know government due dates. It uses the dates you '
          'enter, so check them on the GST portal.',
        ),
        const SafetyNativeAd('business_vault_screen'),
      ],
    );
  }
}

class BusinessAddScreen extends StatefulWidget {
  const BusinessAddScreen({Key? key, required this.type}) : super(key: key);

  final BusinessType type;

  @override
  State<BusinessAddScreen> createState() => _BusinessAddScreenState();
}

class _BusinessAddScreenState extends State<BusinessAddScreen> {
  late final TextEditingController _name = TextEditingController(
      text:
          widget.type.name == 'Monthly date' ? 'GST Return' : widget.type.name);
  late final List<TextEditingController> _values = [
    for (final _ in widget.type.fields) TextEditingController(),
  ];
  bool _isSaving = false;

  @override
  void dispose() {
    _name.dispose();
    for (final value in _values) {
      value.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller) async {
    detectOnTap();
    final picked = await showDatePicker(
      context: context,
      initialDate: VaultInsightsService.parseFlexibleDate(controller.text) ??
          DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2101),
    );
    if (picked != null) {
      controller.text = DateFormat('dd-MMM-yyyy').format(picked);
    }
  }

  static TextInputType? _keyboard(int type) {
    if (type == 0) return TextInputType.number;
    if (type == 4) return TextInputType.phone;
    return null;
  }

  Future<void> _save() async {
    detectOnTap();
    final name = _name.text.trim();
    if (name.isEmpty || _values.every((v) => v.text.trim().isEmpty)) {
      showSafetyMessage(context, 'Enter a name and at least one detail.');
      return;
    }
    for (int i = 0; i < _values.length; i++) {
      if (widget.type.fields[i].name ==
              VaultInsightsService.monthlyDueDayField &&
          VaultInsightsService.nextMonthlyDate(
                  _values[i].text, DateTime.now()) ==
              null) {
        showSafetyMessage(context, 'Enter a day from 1 to 31.');
        return;
      }
    }
    setState(() => _isSaving = true);
    try {
      final vault = Get.find<HomeScreenController>();
      final catId = await vault.ensureCategoryForTemplate(
          BusinessVault.category,
          needsFields: false);
      final base = DateTime.now().microsecondsSinceEpoch;
      final title = TitleData(
          catId: catId!, titleId: 'F_$base', titleName: name, openedCount: 0);
      await title.insertTitleData();
      for (int i = 0; i < _values.length; i++) {
        await DescriptionData(
          catId: catId,
          subId: 'F_${base}_f$i',
          subName: widget.type.fields[i].name,
          subFieldType: '${widget.type.fields[i].fieldType}',
          titleId: title.titleId,
          titleName: name,
          valueId: 'F_${base}_$i',
          value: _values[i].text.trim(),
        ).insertDescriptionData();
      }
      await ModuleAccess.use(AppModule.business, ids: [title.titleId]);
      await vault.getTitleData();
      Get.back();
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      showSafetyMessage(context, 'Could not save. Try again.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final fields = widget.type.fields;
    final hasDate = fields.any((f) =>
        f.name == 'Valid To' ||
        f.name == VaultInsightsService.monthlyDueDayField);
    return SettingsScaffold(
      title: widget.type.name,
      onBack: safetyBack,
      children: [
        SafetyField(label: 'Name of this record', controller: _name),
        const NameNotEncryptedNote(),
        for (int i = 0; i < fields.length; i++)
          SafetyField(
            key: Key('business_field_$i'),
            label: fields[i].name,
            controller: _values[i],
            keyboardType: _keyboard(fields[i].fieldType),
            hint: fields[i].name == VaultInsightsService.monthlyDueDayField
                ? 'Day of the month, 1 to 31'
                : null,
            isSecret: fields[i].fieldType == 2,
            onTap:
                fields[i].fieldType == 6 ? () => _pickDate(_values[i]) : null,
          ),
        if (hasDate)
          SafetyNote(
            fields.any((f) => f.name == 'Valid To')
                ? 'Home shows a reminder from '
                    '${VaultInsightsService.expiryLookaheadDays} days before '
                    'the end date, when you open the app.'
                : 'Home shows a reminder from '
                    '${VaultInsightsService.monthlyLookaheadDays} days before, '
                    'when you open the app.',
            icon: Icons.notifications_none_rounded,
          ),
        SafetyButton('Save',
            key: const Key('business_save'),
            onPressed: _isSaving ? null : _save),
      ],
    );
  }
}
