import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/code_lock_button.dart';
import 'package:code_lock/app/core/widgets/code_lock_message.dart';
import 'package:code_lock/app/modules/category/category_form_controller.dart';
import 'package:code_lock/app/modules/category/widgets/add_field_choices.dart';
import 'package:code_lock/app/modules/category/widgets/category_field_row.dart';
import 'package:code_lock/app/modules/category/widgets/category_name_field.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The page for a category, new or saved.
class CategoryPage extends StatefulWidget {
  const CategoryPage({
    Key? key,
    required this.title,
    required this.controller,
    required this.onAdd,
    required this.savedMessage,
    this.isLoading = false,
    this.hasQuickFields = false,
  }) : super(key: key);

  final String title;
  final CategoryFormController controller;

  /// Asks whether one more field is allowed, and adds it.
  final AddField onAdd;
  final String savedMessage;
  final bool isLoading;
  final bool hasQuickFields;

  @override
  State<CategoryPage> createState() => _CategoryPageState();
}

class _CategoryPageState extends State<CategoryPage> {
  final _formKey = GlobalKey<FormState>();

  Future<void> _save() async {
    detectOnTap();
    if (!_formKey.currentState!.validate()) return;
    if (widget.controller.fields.isEmpty) {
      _say(allLanguages!.addNewField);
      return;
    }
    if (!await widget.controller.save() || !mounted) return;
    _say(widget.savedMessage);
    Get.back();
  }

  void _say(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(snackBar(context: context, msg: message));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        leading: const Padding(
          padding: EdgeInsets.only(left: 16),
          child: Center(child: _BackButton()),
        ),
        centerTitle: true,
        title: Text(
          widget.title,
          style: TextStyle(
            color: CodeLockColor.white,
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
      ),
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              CodeLockColor.bgGradientStart,
              CodeLockColor.bgGradientEnd,
            ],
          ),
        ),
        child: SafeArea(
          child: widget.isLoading
              ? Center(
                  child: CircularProgressIndicator(
                      color: CodeLockColor.accentVibrant),
                )
              : _form(),
        ),
      ),
    );
  }

  Widget _form() {
    final controller = widget.controller;
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: Form(
            key: _formKey,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (widget.hasQuickFields) const CategoryHint(),
                  CategoryPreview(controller),
                  CategoryNameField(controller),
                  const SizedBox(height: 14),
                  for (int i = 0; i < controller.fields.length; i++)
                    Padding(
                      // Keeps the kind with its own field when another one goes.
                      key: ObjectKey(controller.fields[i]),
                      padding: const EdgeInsets.only(bottom: 14),
                      child: CategoryFieldRow(
                        index: i,
                        field: controller.fields[i],
                        onDelete: () {
                          detectOnTap();
                          controller.removeField(controller.fields[i]);
                        },
                      ),
                    ),
                  const SizedBox(height: 10),
                  if (widget.hasQuickFields) ...[
                    QuickFields(onAdd: widget.onAdd),
                    const SizedBox(height: 12),
                  ],
                  AddFieldLine(onAdd: widget.onAdd),
                  const SizedBox(height: 16),
                  Divider(color: CodeLockColor.glassBorder, height: 1),
                  const SizedBox(height: 24),
                  CodeLockButton(
                    allLanguages!.save,
                    isBusy: controller.isSaving,
                    onPressed: _save,
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        detectOnTap();
        FocusScope.of(context).unfocus();
        Get.back();
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: CodeLockColor.glassBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
        ),
        child: Icon(
          Icons.arrow_back_ios_new_rounded,
          semanticLabel: 'Back',
          size: 18,
          color: CodeLockColor.white,
        ),
      ),
    );
  }
}
