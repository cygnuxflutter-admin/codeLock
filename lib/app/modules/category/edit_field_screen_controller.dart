import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/models/cat_main_insert.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/data/models/get_subcat.dart';
import 'package:code_lock/app/data/models/sub_cat_insert.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/modules/category/category_choices.dart';
import 'package:code_lock/app/modules/category/category_form_controller.dart';
import 'package:get/get.dart';

/// Changes a category and its fields.
class EditFieldScreenController extends CategoryFormController {
  final AppDataBase _database = AppDataBase();

  String catIdData = '';
  bool isLoading = true;

  /// Saved fields the user took out. They are deleted with the next save.
  final List<String> fieldsToDelete = [];

  @override
  void onInit() {
    super.onInit();
    catIdData = Get.arguments['catId'];
    _load();
  }

  Future<void> _load() async {
    try {
      final categories = (await _database.query(Tables.catMain))
          .map((map) => CatMainModel.fromMap(map));
      final category = categories.firstWhere((c) => c.catId == catIdData);
      groupName.text = category.catName ?? '';
      Index.value = CategoryChoices.imageIndex(category.imgId ?? '');

      fields.addAll((await _database.query(Tables.subCat))
          .map((map) => SubCat.fromMap(map))
          .where((sub) => sub.catId == catIdData)
          .map((sub) => CategoryField(
                subId: sub.subId,
                name: sub.subName ?? '',
                kind: int.tryParse(sub.subFieldType ?? '') ?? 0,
                isMandatory: int.tryParse(sub.isMandatory ?? '') ?? 0,
              )));
    } catch (_) {
      // The form opens empty.
    }
    isLoading = false;
    update();
  }

  @override
  void removeField(CategoryField field) {
    if (!field.isNew) fieldsToDelete.add(field.subId!);
    super.removeField(field);
  }

  @override
  Future<void> write() async {
    await CatMainData(
      catId: catIdData,
      catName: groupName.text,
      catImg: CategoryChoices.imageCode(Index.value),
      openedCount: 0,
    ).updateCatMainData();

    for (final id in fieldsToDelete) {
      await _database.deleteSubCat(id, Tables.subCat);
    }

    final micros = DateTime.now().microsecondsSinceEpoch;
    final added = <String>[];
    for (final field in fields) {
      final data = SubCategoryData(
        catId: catIdData,
        subId: field.subId ?? 'F_${micros}_${added.length}',
        subFieldType: field.kind,
        subName: field.name.text,
        isMandatory: field.isMandatory,
      );
      if (field.isNew) {
        await data.insertSubCatData();
        added.add(data.subId);
      } else {
        await data.updateSubCatData();
      }
    }
    if (added.isNotEmpty) {
      await ModuleAccess.use(AppModule.newField, scope: catIdData, ids: added);
    }
  }
}
