import 'package:code_lock/app/core/utils/owns_controller.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/modules/category/field_screen_controller.dart';
import 'package:code_lock/app/modules/category/widgets/category_page.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/premium/module_gate.dart';
import 'package:flutter/material.dart';

/// Adds a category.
class FieldScreen extends StatefulWidget {
  const FieldScreen({Key? key}) : super(key: key);

  @override
  State<FieldScreen> createState() => _FieldScreenState();
}

class _FieldScreenState extends State<FieldScreen>
    with OwnsController<FieldScreen, FieldScreenController> {
  @override
  FieldScreenController createController() => FieldScreenController();

  void _add(String name, int kind) => openModule(
        context,
        AppModule.newField,
        scope: ModuleAccess.unsaved,
        pending: controller.newFields.length,
        onAllowed: () => controller.addField(name, kind),
      );

  @override
  Widget build(BuildContext context) {
    return CategoryPage(
      title: allLanguages!.addGroupName,
      controller: controller,
      onAdd: _add,
      savedMessage: 'Saved Successfully',
      hasQuickFields: true,
    );
  }
}
