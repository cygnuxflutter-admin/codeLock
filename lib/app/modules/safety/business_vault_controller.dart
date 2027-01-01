import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/models/description_insert.dart';
import 'package:code_lock/app/data/models/title_insert.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/data/services/vault/business_vault.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Business records, nearest end date first.
class BusinessRecords {
  /// Ends within 30 days, or has ended already.
  final List<MapEntry<TitleModel, DateTime>> soon = [];
  final List<MapEntry<TitleModel, DateTime>> later = [];
  final List<TitleModel> undated = [];
}

class BusinessVaultController extends GetxController {
  final HomeScreenController vault = Get.find<HomeScreenController>();

  Future<void> refreshRecords() async {
    await vault.getCatMainData();
    await vault.getTitleData();
    update();
  }

  BusinessRecords recordsByDate(DateTime now) {
    final found = BusinessRecords();
    for (final record
        in BusinessVault.records(vault.titles, vault.catMainTable)) {
      final date =
          BusinessVault.dateOf(record.titleId, vault.descriptions, now);
      if (date == null) {
        found.undated.add(record);
      } else {
        (BusinessVault.daysUntil(date, now) <= 30 ? found.soon : found.later)
            .add(MapEntry(record, date));
      }
    }
    found.soon.sort((a, b) => a.value.compareTo(b.value));
    found.later.sort((a, b) => a.value.compareTo(b.value));
    return found;
  }
}

/// The form for one new business record.
class BusinessAddController extends GetxController {
  BusinessAddController(this.type);

  final BusinessType type;

  late final TextEditingController name = TextEditingController(
      text: type.name == 'Monthly date' ? 'GST Return' : type.name);
  late final List<TextEditingController> values = [
    for (final _ in type.fields) TextEditingController(),
  ];
  bool isSaving = false;

  @override
  void onClose() {
    name.dispose();
    for (final value in values) {
      value.dispose();
    }
    super.onClose();
  }

  String? get _problem {
    if (name.text.trim().isEmpty ||
        values.every((v) => v.text.trim().isEmpty)) {
      return 'Enter a name and at least one detail.';
    }
    for (int i = 0; i < values.length; i++) {
      if (type.fields[i].name == VaultInsightsService.monthlyDueDayField &&
          VaultInsightsService.nextMonthlyDate(
                  values[i].text, DateTime.now()) ==
              null) {
        return 'Enter a day from 1 to 31.';
      }
    }
    return null;
  }

  /// Gives back what is wrong, or null once the record is saved.
  Future<String?> save() async {
    final problem = _problem;
    if (problem != null) return problem;
    isSaving = true;
    update();
    try {
      await _insert();
      return null;
    } catch (_) {
      isSaving = false;
      update();
      return 'Could not save. Try again.';
    }
  }

  Future<void> _insert() async {
    // Read now: the form may close before the last value is stored.
    final titleName = name.text.trim();
    final texts = [for (final value in values) value.text.trim()];
    final vault = Get.find<HomeScreenController>();
    final catId = await vault.ensureCategoryForTemplate(BusinessVault.category,
        needsFields: false);
    final base = DateTime.now().microsecondsSinceEpoch;
    final title = TitleData(
        catId: catId!,
        titleId: 'F_$base',
        titleName: titleName,
        openedCount: 0);
    await title.insertTitleData();
    for (int i = 0; i < texts.length; i++) {
      await DescriptionData(
        catId: catId,
        subId: 'F_${base}_f$i',
        subName: type.fields[i].name,
        subFieldType: '${type.fields[i].fieldType}',
        titleId: title.titleId,
        titleName: titleName,
        valueId: 'F_${base}_$i',
        value: texts[i],
      ).insertDescriptionData();
    }
    await ModuleAccess.use(AppModule.business, ids: [title.titleId]);
    await vault.getTitleData();
  }
}
