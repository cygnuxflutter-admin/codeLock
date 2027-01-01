import 'package:code_lock/app/modules/home/home_screen_controller.dart'
    hide Status;
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// One field in the form of a category.
class CategoryField {
  CategoryField({
    this.subId,
    String name = '',
    this.kind = 0,
    this.isMandatory = 0,
  }) : name = TextEditingController(text: name);

  /// Its id in the database, or null for a field that is not saved yet.
  final String? subId;
  final TextEditingController name;

  /// The position in `CategoryChoices.fieldKinds`.
  int kind;
  final int isMandatory;

  bool get isNew => subId == null;
}

/// What adding and editing a category have in common.
abstract class CategoryFormController extends GetxController {
  final TextEditingController groupName = TextEditingController();

  /// The position of the chosen picture in `CategoryChoices.images`.
  final RxInt Index = 0.obs;

  final List<CategoryField> fields = [];
  bool isSaving = false;

  Iterable<CategoryField> get newFields => fields.where((f) => f.isNew);

  void addField(String name, int kind) {
    fields.add(CategoryField(name: name, kind: kind));
    update();
  }

  void removeField(CategoryField field) {
    fields.remove(field);
    update();
  }

  /// Writes the category to the database.
  Future<void> write();

  /// False when a save is already running.
  Future<bool> save() async {
    if (isSaving) return false;
    isSaving = true;
    update();
    try {
      await write();
      if (Get.isRegistered<HomeScreenController>()) {
        final home = Get.find<HomeScreenController>();
        await home.getCatMainData();
        await home.getTitleData();
      }
      return true;
    } finally {
      isSaving = false;
      update();
    }
  }
}
