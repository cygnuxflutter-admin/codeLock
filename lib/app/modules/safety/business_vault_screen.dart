import 'package:code_lock/app/core/utils/owns_controller.dart';
import 'package:code_lock/app/modules/safety/business_vault_controller.dart';
import 'package:code_lock/app/data/services/vault/business_vault.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/modules/premium/module_gate.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:code_lock/app/core/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

class BusinessVaultScreen extends StatefulWidget {
  const BusinessVaultScreen({Key? key}) : super(key: key);

  @override
  State<BusinessVaultScreen> createState() => _BusinessVaultScreenState();
}

class _BusinessVaultScreenState extends State<BusinessVaultScreen>
    with OwnsController<BusinessVaultScreen, BusinessVaultController> {
  @override
  BusinessVaultController createController() => BusinessVaultController();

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
    await controller.refreshRecords();
  }

  Future<void> _open(TitleModel title) async {
    detectOnTap();
    await Get.toNamed(
      AppRoutes.DescriptionScreen,
      arguments: {
        'titleId': title.titleId,
        'titleName': title.titleName,
        'catId': title.catId,
        'catName': controller.vault.categoryNameFor(title.catId),
        'imgId': controller.vault.categoryImgIdFor(title.catId),
        'isEditMode': false,
      },
    );
    await controller.refreshRecords();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final due = controller.recordsByDate(now);
    final soon = due.soon, later = due.later, undated = due.undated;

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

    final isEmpty = soon.isEmpty && later.isEmpty && undated.isEmpty;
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

class _BusinessAddScreenState extends State<BusinessAddScreen>
    with OwnsController<BusinessAddScreen, BusinessAddController> {
  @override
  BusinessAddController createController() =>
      BusinessAddController(widget.type);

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
    final problem = await controller.save();
    if (!mounted) return;
    problem == null ? Get.back() : showSafetyMessage(context, problem);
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
        SafetyField(label: 'Name of this record', controller: controller.name),
        const NameNotEncryptedNote(),
        for (int i = 0; i < fields.length; i++)
          SafetyField(
            key: Key('business_field_$i'),
            label: fields[i].name,
            controller: controller.values[i],
            keyboardType: _keyboard(fields[i].fieldType),
            hint: fields[i].name == VaultInsightsService.monthlyDueDayField
                ? 'Day of the month, 1 to 31'
                : null,
            isSecret: fields[i].fieldType == 2,
            onTap: fields[i].fieldType == 6
                ? () => _pickDate(controller.values[i])
                : null,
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
            onPressed: controller.isSaving ? null : _save),
      ],
    );
  }
}
