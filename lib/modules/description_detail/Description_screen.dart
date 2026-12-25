import 'dart:io';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/custom/extension/extension.dart';
import 'package:code_lock/custom/field_validation_helper.dart';
import 'package:code_lock/custom/string/code_lock_string.dart';
import 'package:code_lock/models/get_database/get_description.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/modules/info_add_value_screen/prefill_note.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:code_lock/services/vault_share_helper.dart';
import 'package:code_lock/widget/code_lock_checkbox.dart';
import 'package:code_lock/widget/code_lock_container.dart';
import 'package:code_lock/widget/code_lock_datepicker.dart';
import 'package:code_lock/widget/code_lock_imageviewer.dart';
import 'package:code_lock/widget/code_lock_infoTextfield.dart';
import 'package:code_lock/widget/code_lock_passtextfield.dart';
import 'package:code_lock/widget/code_lock_timepicker.dart';
import 'package:code_lock/widget/code_lock_toast.dart';
import 'package:code_lock/widget/code_lock_totp_field.dart';
import 'package:code_lock/widget/field_look.dart';
import 'package:code_lock/modules/safety/simple_mode.dart';
import 'package:code_lock/widget/code_lock_banner_ad.dart';
import 'package:code_lock/widget/natural_break_scope.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'Description_screen_controller.dart';

class DescriptionScreen extends GetView<DescriptionScreenController> {
  DescriptionScreen({Key? key, this.tag}) : super(key: key);

  @override
  // ignore: overridden_fields
  final String? tag;

  final _formKey = GlobalKey<FormState>();

  Widget _buildAppBarActionButton(BuildContext context) {
    return Obx(() {
      if (controller.status.value != Status.done) {
        return const SizedBox.shrink();
      }
      final isEditing = controller.enable.value;
      if (!isEditing && SimpleMode.blocksEdit) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(right: 16.0),
        child: Center(
          child: InkWell(
            key: Key(isEditing
                ? 'description_appbar_cancel_button'
                : 'description_appbar_edit_button'),
            onTap: () {
              detectOnTap();
              FocusScope.of(context).unfocus();
              if (isEditing) {
                controller.cancelEditMode();
              } else {
                controller.enterEditMode();
              }
            },
            borderRadius: BorderRadius.circular(12),
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isEditing
                    ? CodeLockColor.accentRose.withValues(alpha: 0.12)
                    : CodeLockColor.glassBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isEditing
                      ? CodeLockColor.accentRose.withValues(alpha: 0.35)
                      : CodeLockColor.glassBorder,
                  width: 1.2,
                ),
              ),
              child: Icon(
                isEditing ? Icons.close_rounded : Icons.edit_outlined,
                color:
                    isEditing ? CodeLockColor.accentRose : CodeLockColor.white,
                size: 20,
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildCardModeAction(BuildContext context) {
    if (controller.enable.value) {
      return TextButton(
        key: const Key('description_card_cancel_button'),
        style: TextButton.styleFrom(foregroundColor: CodeLockColor.accentRose),
        onPressed: () {
          detectOnTap();
          FocusScope.of(context).unfocus();
          controller.cancelEditMode();
        },
        child: const Text(
          "Cancel",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      );
    }

    if (SimpleMode.blocksEdit) return const SizedBox.shrink();
    return TextButton.icon(
      key: const Key('description_card_edit_button'),
      style: TextButton.styleFrom(foregroundColor: CodeLockColor.accentVibrant),
      onPressed: () {
        detectOnTap();
        controller.enterEditMode();
      },
      icon: const Icon(Icons.edit_rounded, size: 17),
      label: Text(
        allLanguages?.edit ?? "Edit",
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _buildFieldWidget(DescriptionModel data, int index) {
    final valueText = data.value?.text ?? '';
    final fieldType = keyboardType(data.subFieldType);
    final fieldName = data.subName.toString();
    final effectiveHint = valueText.isNotEmpty ? valueText : fieldName;

    Widget fieldWidget;
    if (fieldType == 'CheckBox') {
      fieldWidget = CustomCheckbox(
        titleText: fieldName,
        checkValue: (String value) {
          data.value = TextEditingController(text: value.toString());
        },
        colorValue: valueText == CodeLockString.yes ? 0 : 1,
        enable: controller.enable,
      );
    } else if (fieldType == 'ImagePicker') {
      fieldWidget = ImageViewer(
        titleText: fieldName,
        getDatabaseImage: valueText,
        enable: controller.enable,
        onPicked: (name, file) => controller.pickPhoto(data, name, file),
      );
    } else if (fieldType == 'Password') {
      fieldWidget = PassTextField(
        enabled: controller.enable.value,
        titleText: fieldName,
        hintText: effectiveHint,
        keyboardType: FieldValidationHelper.getKeyboardType(
          data.subFieldType,
          fieldName: data.subName,
        ),
        controller: data.value,
        obscureText: true,
        inputFormatters: FieldValidationHelper.getInputFormatters(
          data.subFieldType,
          fieldName: data.subName,
        ),
        maxLength: FieldValidationHelper.getMaxLength(
          data.subFieldType,
          fieldName: data.subName,
        ),
        validator: FieldValidationHelper.getValidator(
          data.subFieldType,
          fieldName: data.subName,
          isMandatory: false,
        ),
      );
    } else if (fieldType == 'TOTP') {
      fieldWidget = TotpFieldCard(
        enabled: controller.enable.value,
        titleText: fieldName,
        hintText: effectiveHint,
        controller: data.value,
      );
    } else if (fieldType == 'DatePicker') {
      fieldWidget = DatePicker(
        titleText: fieldName,
        hintText: effectiveHint,
        controller: data.value,
        enabled: controller.enable.value,
      );
    } else if (fieldType == 'TimePicker') {
      fieldWidget = TimePicker(
        titleText: fieldName,
        hintText: effectiveHint,
        controller: data.value,
        enabled: controller.enable.value,
      );
    } else {
      fieldWidget = Info_textField(
        enabled: controller.enable.value,
        titleText: fieldName,
        hintText: effectiveHint,
        keyboardType: FieldValidationHelper.getKeyboardType(
          data.subFieldType,
          fieldName: data.subName,
        ),
        textCapitalization: FieldValidationHelper.getTextCapitalization(
          data.subFieldType,
          fieldName: data.subName,
        ),
        controller: data.value,
        obscureText: false,
        inputFormatters: FieldValidationHelper.getInputFormatters(
          data.subFieldType,
          fieldName: data.subName,
        ),
        maxLength: FieldValidationHelper.getMaxLength(
          data.subFieldType,
          fieldName: data.subName,
        ),
        validator: FieldValidationHelper.getValidator(
          data.subFieldType,
          fieldName: data.subName,
          isMandatory: false,
        ),
      );
    }

    return KeyedSubtree(
      key: ValueKey(data.valueId ?? '${data.subId}_$index'),
      child: FilledSecretField(
        isFilled: controller.filledSecrets.contains(data),
        child: fieldWidget,
      ),
    );
  }

  Future<void> _onSaveEdits(BuildContext context) async {
    detectOnTap();
    if (controller.isSaving.value) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final saved = await controller.saveEdits();
    if (!context.mounted) return;

    if (!saved) {
      ScaffoldMessenger.of(context).showSnackBar(
        snackBar(
          context: context,
          msg: "Failed to save edits",
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      snackBar(
        context: context,
        msg: "Edited Successfully",
      ),
    );

    void finishAfterSave() {
      FocusManager.instance.primaryFocus?.unfocus();
      if (controller.startedInEditMode) {
        Get.back(result: true);
      } else {
        controller.enable.value = false;
      }
    }

    finishAfterSave();
  }

  @override
  Widget build(BuildContext context) {
    return NaturalBreakScope(
      screenName: 'description_screen',
      child: Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        elevation: 0,
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Center(
            child: InkWell(
              onTap: () {
                detectOnTap();
                FocusScope.of(context).unfocus();
                Navigator.maybePop(context);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: CodeLockColor.glassBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: CodeLockColor.glassBorder,
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  semanticLabel: 'Back',
                  color: CodeLockColor.white,
                  size: 18,
                ),
              ),
            ),
          ),
        ),
        centerTitle: true,
        title: Obx(
          () => Text(
            controller.currentTitle.value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: CodeLockColor.white,
              fontWeight: FontWeight.w700,
              fontSize: 20,
              letterSpacing: 0.5,
            ),
          ),
        ),
        actions: [_buildAppBarActionButton(context)],
      ),
      bottomNavigationBar: const SafeArea(
        top: false,
        child: CodeLockBannerAd(screenName: 'description_screen'),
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
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        children: [
                          const SizedBox(height: 10),
                          Obx(
                            () {
                              switch (controller.status.value) {
                                case Status.loading:
                                  return Center(
                                    child: CircularProgressIndicator(
                                      color: CodeLockColor.accentVibrant,
                                    ),
                                  );

                                case Status.error:
                                  return Center(
                                    child: Text(
                                      controller.isGone
                                          ? 'This record was deleted.'
                                          : CodeLockString.error,
                                      style:
                                          TextStyle(color: CodeLockColor.white),
                                    ),
                                  );

                                case Status.done:
                                  final categorySpec =
                                      CategoryVisualSpec.resolve(
                                    controller.resolvedCategoryLabel,
                                    imgId: controller.catImgId.value,
                                  );
                                  final visibleItems = controller.enable.value
                                      ? controller.dataIn
                                      : controller.dataIn
                                          .where((e) =>
                                              (e.value?.text ?? '').isNotEmpty)
                                          .toList();
                                  final hideTitleField =
                                      !controller.enable.value &&
                                          controller.titleEdit.text.isEmpty;

                                  return KeyedSubtree(
                                    key: ValueKey(controller.formVersion.value),
                                    child: Form(
                                      key: _formKey,
                                      child: Column(
                                        children: [
                                          // Record header
                                          CategoryHeroCard(
                                            margin: const EdgeInsets.symmetric(
                                                horizontal: 20, vertical: 8),
                                            padding: const EdgeInsets.all(16),
                                            categoryLabel: controller
                                                .resolvedCategoryLabel,
                                            imgId: controller.catImgId.value,
                                            title:
                                                controller.currentTitle.value,
                                            subtitle: controller.enable.value
                                                ? "Editing"
                                                : categorySpec.typeLabel,
                                            trailing:
                                                _buildCardModeAction(context),
                                          ),
                                          // 1-Tap Copy All Details & Formatted Share in View Mode
                                          if (!controller.enable.value &&
                                              visibleItems.isNotEmpty) ...[
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                      20, 6, 20, 2),
                                              child: Row(
                                                children: [
                                                  Expanded(
                                                    child:
                                                        _QuickSummaryActionButton(
                                                      key: const Key(
                                                          'description_copy_details_button'),
                                                      icon: Icons
                                                          .copy_all_rounded,
                                                      label: 'Copy Details',
                                                      accent:
                                                          categorySpec.primary,
                                                      onTap: () {
                                                        detectOnTap();
                                                        final entries =
                                                            VaultShareHelper
                                                                .entriesFromRawDescriptions(
                                                          visibleItems,
                                                          alreadyDecrypted:
                                                              true,
                                                        );
                                                        VaultShareHelper
                                                            .copySummary(
                                                          context,
                                                          title: controller
                                                              .currentTitle
                                                              .value,
                                                          categoryName:
                                                              controller.catName
                                                                  .value,
                                                          entries: entries,
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                  const SizedBox(width: 10),
                                                  Expanded(
                                                    child:
                                                        _QuickSummaryActionButton(
                                                      key: const Key(
                                                          'description_share_summary_button'),
                                                      icon: Icons
                                                          .ios_share_rounded,
                                                      label: 'Share Summary',
                                                      accent: CodeLockColor
                                                          .accentSecondary,
                                                      onTap: () {
                                                        detectOnTap();
                                                        final entries =
                                                            VaultShareHelper
                                                                .entriesFromRawDescriptions(
                                                          visibleItems,
                                                          alreadyDecrypted:
                                                              true,
                                                        );
                                                        VaultShareHelper
                                                            .shareSummary(
                                                          context,
                                                          title: controller
                                                              .currentTitle
                                                              .value,
                                                          categoryName:
                                                              controller.catName
                                                                  .value,
                                                          entries: entries,
                                                        );
                                                      },
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                          if (controller.enable.value)
                                            PrefillNote(
                                              filledCount:
                                                  controller.filledCount,
                                              hasNoFieldForSecret: controller
                                                  .hasNoFieldForSecret,
                                            ),
                                          const SizedBox(height: 10),
                                          if (!hideTitleField) ...[
                                            Info_textField(
                                              controller: controller.titleEdit,
                                              hintText: controller.currentTitle
                                                      .value.isNotEmpty
                                                  ? controller
                                                      .currentTitle.value
                                                  : (allLanguages?.title ??
                                                      CodeLockString.title),
                                              keyboardType: TextInputType.text,
                                              textCapitalization:
                                                  TextCapitalization.words,
                                              inputFormatters: [
                                                TitleCaseTextInputFormatter(),
                                              ],
                                              titleText: allLanguages?.title ??
                                                  CodeLockString.title,
                                              obscureText: false,
                                              enabled: controller.enable.value,
                                              validator: (value) {
                                                if (value == null ||
                                                    value.trim().isEmpty) {
                                                  return CodeLockString
                                                      .enterTitle;
                                                }
                                                return null;
                                              },
                                            ),
                                            if (controller.enable.value)
                                              const Padding(
                                                padding: EdgeInsets.fromLTRB(
                                                    24, 6, 24, 0),
                                                child: Align(
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child:
                                                      NameNotEncryptedNote(),
                                                ),
                                              ),
                                            const SizedBox(height: 14),
                                          ],
                                          ListView.separated(
                                            shrinkWrap: true,
                                            physics:
                                                const NeverScrollableScrollPhysics(),
                                            itemCount: visibleItems.length,
                                            separatorBuilder:
                                                (BuildContext context,
                                                        int index) =>
                                                    const SizedBox(height: 14),
                                            itemBuilder: (context, index) =>
                                                _buildFieldWidget(
                                                    visibleItems[index], index),
                                          ),
                                          const SizedBox(height: 22),
                                          if (controller.enable.value)
                                            Padding(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 20),
                                              child: GestureDetector(
                                                key: const Key(
                                                    'description_save_edits_button'),
                                                onTap: () =>
                                                    _onSaveEdits(context),
                                                child: Container(
                                                  width: double.infinity,
                                                  height: FieldLook.buttonHeight,
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            16),
                                                    color: CodeLockColor
                                                        .accentGradientEnd,
                                                  ),
                                                  child: Center(
                                                    child: controller
                                                            .isSaving.value
                                                        ? const SizedBox(
                                                            width: 22,
                                                            height: 22,
                                                            child:
                                                                CircularProgressIndicator(
                                                              strokeWidth: 2.5,
                                                              color:
                                                                  Colors.white,
                                                            ),
                                                          )
                                                        : const Text(
                                                            "Save changes",
                                                            style: TextStyle(
                                                              color:
                                                                  Colors.white,
                                                              fontSize: 16,
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                            ),
                                                          ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          const SizedBox(height: 36),
                                        ],
                                      ),
                                    ),
                                  );
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    );
  }
}

class _QuickSummaryActionButton extends StatelessWidget {
  const _QuickSummaryActionButton({
    Key? key,
    required this.icon,
    required this.label,
    required this.accent,
    required this.onTap,
  }) : super(key: key);

  final IconData icon;
  final String label;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: CodeLockColor.glassBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: accent.withValues(alpha: 0.35),
              width: 1.15,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: CodeLockColor.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
