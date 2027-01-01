import 'package:code_lock/app/core/utils/owns_controller.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/modules/category/edit_field_screen_controller.dart';
import 'package:code_lock/app/modules/category/widgets/category_page.dart';
import 'package:code_lock/app/modules/premium/module_gate.dart';
import 'package:flutter/material.dart';

/// Changes a category.
class EditFieldScreen extends StatefulWidget {
  const EditFieldScreen({Key? key}) : super(key: key);

  @override
  State<EditFieldScreen> createState() => _EditFieldScreenState();
}

class _EditFieldScreenState extends State<EditFieldScreen>
    with OwnsController<EditFieldScreen, EditFieldScreenController> {
  @override
  EditFieldScreenController createController() => EditFieldScreenController();

  void _add(String name, int kind) => openModule(
        context,
        AppModule.newField,
        scope: controller.catIdData,
        removed: controller.fieldsToDelete,
        pending: controller.newFields.length,
        onAllowed: () => controller.addField(name, kind),
      );

  @override
  Widget build(BuildContext context) {
    return CategoryPage(
      title: 'Edit Group',
      controller: controller,
      onAdd: _add,
      savedMessage: 'Group Updated Successfully',
      isLoading: controller.isLoading,
    );
  }
}
