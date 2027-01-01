import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/utils/field_validation_helper.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/code_lock_container.dart';
import 'package:code_lock/app/core/widgets/code_lock_text.dart';
import 'package:code_lock/app/core/widgets/code_lock_textfield.dart';
import 'package:code_lock/app/modules/category/category_choices.dart';
import 'package:code_lock/app/modules/category/category_form_controller.dart';
import 'package:code_lock/app/modules/category/widgets/category_icon_sheet.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// How the category will look on the home page.
class CategoryPreview extends StatelessWidget {
  const CategoryPreview(this.controller, {Key? key}) : super(key: key);

  final CategoryFormController controller;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller.groupName,
      builder: (context, value, _) {
        return Obx(() {
          final imgId = CategoryChoices.imageCode(controller.Index.value);
          final typedName = value.text.trim();
          final previewLabel =
              typedName.isEmpty ? 'Category Preview' : typedName;
          final spec = CategoryVisualSpec.resolve(
            previewLabel,
            imgId: imgId,
          );
          return CategoryHeroCard(
            categoryLabel: previewLabel,
            imgId: imgId,
            fallbackImage:
                AssetImage(CategoryChoices.images[controller.Index.value]),
            eyebrow: 'Preview',
            title: previewLabel,
            subtitle: spec.typeLabel,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(14),
            titleFontSize: 16.5,
          );
        });
      },
    );
  }
}

/// The name, with the picture in front of it.
class CategoryNameField extends StatelessWidget {
  const CategoryNameField(this.controller, {Key? key}) : super(key: key);

  final CategoryFormController controller;

  void _chooseIcon(BuildContext context) => showModalBottomSheet(
        useSafeArea: true,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        context: context,
        builder: (_) => CategoryIconSheet(controller),
      );

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: CodeLockText(
            text: allLanguages!.groupName,
            fontsize: 16,
            fontWeight: FontWeight.w600,
            color: CodeLockColor.white.withOpacity(0.7),
          ),
        ),
        codeLockTextfield(
          firstColor: CodeLockColor.darkblue,
          SecondColor: CodeLockColor.white,
          HinttextColor: CodeLockColor.grey,
          controller: controller.groupName,
          keyboardType: TextInputType.text,
          textCapitalization: TextCapitalization.words,
          inputFormatters: [
            TitleCaseTextInputFormatter(),
          ],
          hintText: allLanguages!.enterGroupName,
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return allLanguages!.plzentergroname;
            }
            return null;
          },
          onChanged: (_) => detectOnTap(),
          prefixWidget: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              detectOnTap();
              _chooseIcon(context);
            },
            child: Container(
              width: 64,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                color: Colors.transparent,
                border: Border(
                  right:
                      BorderSide(color: CodeLockColor.glassBorder, width: 1.2),
                ),
              ),
              child: Center(
                child: Obx(
                  () => Image(
                    height: 28,
                    width: 28,
                    color: CodeLockColor.white,
                    image: AssetImage(
                      CategoryChoices.images[controller.Index.value],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
