import 'package:code_lock/app/data/models/cat_main_insert.dart';
import 'package:code_lock/app/data/models/sub_cat_insert.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/modules/category/category_choices.dart';
import 'package:code_lock/app/modules/category/category_form_controller.dart';

/// Adds a category with its fields.
class FieldScreenController extends CategoryFormController {
  @override
  Future<void> write() async {
    final micros = DateTime.now().microsecondsSinceEpoch;
    final catId = 'F_$micros';
    await CatMainData(
      catId: catId,
      catName: groupName.text.trim(),
      catImg: CategoryChoices.imageCode(Index.value),
      openedCount: 0,
    ).insertCatMainData();

    final ids = <String>[];
    for (final field in fields) {
      final subId = '${catId}_${ids.length}';
      await SubCategoryData(
        catId: catId,
        subId: subId,
        subFieldType: field.kind,
        subName: field.name.text.trim(),
        isMandatory: field.isMandatory,
      ).insertSubCatData();
      ids.add(subId);
    }
    await ModuleAccess.categorySaved(catId, ids);
  }
}
