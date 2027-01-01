import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/data/services/vault/number_change_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Step 1: the old and the new number.
class NumberChangeController extends GetxController {
  final NumberChange? _saved = NumberChange.load();
  late final TextEditingController oldNumber =
      TextEditingController(text: _saved?.oldNumber ?? '');
  late final TextEditingController newNumber =
      TextEditingController(text: _saved?.newNumber ?? '');

  @override
  void onClose() {
    oldNumber.dispose();
    newNumber.dispose();
    super.onClose();
  }

  /// What is wrong with the two numbers, or null.
  String? get problem {
    if (!NumberChange.isUsable(oldNumber.text) ||
        !NumberChange.isUsable(newNumber.text)) {
      return 'Enter both numbers in full.';
    }
    return NumberChange.localDigits(oldNumber.text) ==
            NumberChange.localDigits(newNumber.text)
        ? 'The two numbers are the same.'
        : null;
  }

  /// Keeps the ticks of earlier, as long as the numbers are the same.
  Future<NumberChange> start() async {
    final isSame = _saved?.oldNumber == oldNumber.text &&
        _saved?.newNumber == newNumber.text;
    final change = NumberChange(
      oldNumber: oldNumber.text,
      newNumber: newNumber.text,
      done: isSame ? _saved!.done : null,
    );
    await change.save();
    return change;
  }
}

/// Step 2: the records with the old number, and which are done.
class NumberListController extends GetxController {
  NumberListController(this.change);

  final NumberChange change;
  final HomeScreenController _vault = Get.find<HomeScreenController>();

  late final List<NumberHit> hits =
      change.find(_vault.titles, _vault.descriptions);
  late final int unknownCount = NumberChange.withoutNumber(
          _vault.titles, _vault.descriptions, _vault.categoryNameFor)
      .length;

  int get doneCount => hits.where((h) => change.done.contains(h.id)).length;

  void toggle(NumberHit hit) {
    if (!change.done.remove(hit.id)) change.done.add(hit.id);
    update();
    change.save();
  }
}

/// Step 3: changes the number in the saved records.
class NumberUpdateController extends GetxController {
  NumberUpdateController(this.change, this.hits);

  final NumberChange change;
  final List<NumberHit> hits;
  bool isSaving = false;

  List<NumberHit> get changing =>
      hits.where((h) => h.replaceable.isNotEmpty).toList();

  /// Records with a field that is left alone, such as a UPI ID.
  List<String> get keptNames => hits
      .where((h) => h.replaceable.length < h.fields.length)
      .map((h) => h.title.titleName ?? 'Untitled record')
      .toList();

  int get openCount => hits.where((h) => !change.done.contains(h.id)).length;

  /// Gives back how many records were changed, or null when it did not work.
  Future<int?> apply() async {
    isSaving = true;
    update();
    final vault = Get.find<HomeScreenController>();
    try {
      final count = await change.apply(hits, AppDataBase());
      await ModuleAccess.use(AppModule.numberChange);
      await NumberChange.clear();
      await vault.getTitleData();
      return count;
    } catch (_) {
      await vault.getTitleData();
      isSaving = false;
      update();
      return null;
    }
  }
}
