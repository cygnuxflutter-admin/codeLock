import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/utils/field_validation_helper.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/values/code_lock_string.dart';
import 'package:code_lock/app/core/widgets/code_lock_text.dart';
import 'package:code_lock/app/core/widgets/code_lock_textfield.dart';
import 'package:code_lock/app/core/widgets/field_look.dart';
import 'package:code_lock/app/modules/category/category_choices.dart';
import 'package:code_lock/app/modules/category/category_form_controller.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The name and kind of one field.
class CategoryFieldRow extends StatefulWidget {
  const CategoryFieldRow({
    Key? key,
    required this.index,
    required this.field,
    required this.onDelete,
  }) : super(key: key);

  final int index;
  final CategoryField field;
  final VoidCallback onDelete;

  @override
  State<CategoryFieldRow> createState() => _CategoryFieldRowState();
}

class _CategoryFieldRowState extends State<CategoryFieldRow> {
  /// The kind in words. A kind this version does not know is shown as text.
  String get selectedValue {
    const kinds = CategoryChoices.fieldKinds;
    final kind = widget.field.kind;
    return kind >= 0 && kind < kinds.length ? kinds[kind] : CodeLockString.abc;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: CodeLockText(
                  text: "Field ${widget.index + 1}",
                  fontsize: 16,
                  fontWeight: FontWeight.bold,
                  color: CodeLockColor.white,
                ),
              ),
              GestureDetector(
                onTap: widget.onDelete,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Icon(
                    Icons.delete_outline,
                    semanticLabel: 'Delete field ${widget.index + 1}',
                    color: const Color(0xFFFF4D4F),
                    size: 24,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8, top: 4),
            child: CodeLockText(
              text: allLanguages!.fieldName,
              fontsize: 14,
              fontWeight: FontWeight.w600,
              color: CodeLockColor.white.withOpacity(0.7),
            ),
          ),
          codeLockTextfield(
            controller: widget.field.name,
            firstColor: CodeLockColor.darkblue,
            SecondColor: CodeLockColor.white,
            HinttextColor: CodeLockColor.grey,
            keyboardType: TextInputType.text,
            textCapitalization: TextCapitalization.words,
            inputFormatters: [
              TitleCaseTextInputFormatter(),
            ],
            hintText: allLanguages!.fieldName,
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return allLanguages!.plzenterfieldname;
              }
              return null;
            },
            onChanged: (_) => detectOnTap(),
            iconButton: const SizedBox.shrink(),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: CodeLockText(
              text: allLanguages!.typeDefine,
              fontsize: 14,
              fontWeight: FontWeight.w600,
              color: CodeLockColor.white.withOpacity(0.7),
            ),
          ),
          InkWell(
            onTap: () {
              detectOnTap();
              showModalBottomSheet(
                useSafeArea: true,
                isScrollControlled: true,
                isDismissible: true,
                backgroundColor: Colors.transparent,
                context: context,
                builder: (BuildContext context) {
                  return Container(
                    decoration: BoxDecoration(
                      color: CodeLockColor.bgGradientStart,
                      borderRadius:
                          const BorderRadius.vertical(top: Radius.circular(24)),
                      border: Border.all(
                          color: CodeLockColor.glassBorder, width: 1.2),
                    ),
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.of(context).size.height * 0.65,
                    ),
                    child: SafeArea(
                      top: false,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const SizedBox(height: 12),
                          // Drag Handle
                          Container(
                            width: 48,
                            height: 6,
                            decoration: BoxDecoration(
                              color: CodeLockColor.white.withOpacity(0.2),
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          const SizedBox(height: 16),
                          // Title
                          CodeLockText(
                            text: allLanguages!.typeDefine,
                            fontsize: 18,
                            fontWeight: FontWeight.w600,
                            color: CodeLockColor.white,
                          ),
                          const SizedBox(height: 16),
                          Divider(color: CodeLockColor.glassBorder, height: 1),
                          // List
                          Expanded(
                            child: ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              itemCount: CategoryChoices.fieldKinds.length,
                              itemBuilder: (context, index) {
                                final sample =
                                    CategoryChoices.fieldKinds[index];
                                final isSelected = selectedValue == sample;
                                return InkWell(
                                  onTap: () {
                                    detectOnTap();
                                    setState(() => widget.field.kind = index);
                                    Get.back();
                                  },
                                  child: Container(
                                    color: isSelected
                                        ? CodeLockColor.accentVibrant
                                            .withOpacity(0.1)
                                        : Colors.transparent,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 24, vertical: 16),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        CodeLockText(
                                          text: sample,
                                          fontsize: 16,
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.w500,
                                          color: isSelected
                                              ? CodeLockColor.accentVibrant
                                              : CodeLockColor.white,
                                        ),
                                        if (isSelected)
                                          Icon(
                                            Icons.check_circle,
                                            color: CodeLockColor.accentVibrant,
                                            size: 24,
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              );
            },
            borderRadius: BorderRadius.circular(FieldLook.radius),
            child: FieldBox(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      selectedValue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: FieldLook.text,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: CodeLockColor.white.withOpacity(0.7),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          Divider(color: CodeLockColor.glassBorder, height: 1),
        ],
      ),
    );
  }
}
