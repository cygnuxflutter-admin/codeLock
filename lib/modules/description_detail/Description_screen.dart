import 'dart:io';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/custom/extension/extension.dart';
import 'package:code_lock/custom/field_validation_helper.dart';
import 'package:code_lock/custom/string/code_lock_string.dart';
import 'package:code_lock/models/get_database/get_description.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/vault_share_helper.dart';
import 'package:code_lock/widget/code_lock_checkbox.dart';
import 'package:code_lock/widget/code_lock_container.dart';
import 'package:code_lock/widget/code_lock_datepicker.dart';
import 'package:code_lock/widget/code_lock_imageviewer.dart';
import 'package:code_lock/widget/code_lock_infoTextfield.dart';
import 'package:code_lock/widget/code_lock_native_ad.dart';
import 'package:code_lock/widget/code_lock_passtextfield.dart';
import 'package:code_lock/widget/code_lock_timepicker.dart';
import 'package:code_lock/widget/code_lock_toast.dart';
import 'package:code_lock/widget/code_lock_totp_field.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'Description_screen_controller.dart';

class DescriptionScreen extends GetView<DescriptionScreenController> {
  DescriptionScreen({Key? key}) : super(key: key);

  final _formKey = GlobalKey<FormState>();

  Widget _buildAppBarActionButton(BuildContext context) {
    return Obx(() {
      if (controller.status.value != Status.done) {
        return const SizedBox.shrink();
      }
      final isEditing = controller.enable.value;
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
                color: isEditing ? CodeLockColor.accentRose : CodeLockColor.white,
                size: 20,
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildCardModeAction(
    BuildContext context, {
    required CategoryVisualSpec categorySpec,
  }) {
    final isEditing = controller.enable.value;
    final isPaymentCard = categorySpec.usesDarkPaymentSurface;
    if (isEditing) {
      return InkWell(
        key: const Key('description_card_cancel_button'),
        onTap: () {
          detectOnTap();
          FocusScope.of(context).unfocus();
          controller.cancelEditMode();
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isPaymentCard
                ? Colors.white.withValues(alpha: 0.16)
                : CodeLockColor.accentRose.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isPaymentCard
                  ? Colors.white.withValues(alpha: 0.35)
                  : CodeLockColor.accentRose.withValues(alpha: 0.35),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.close_rounded,
                size: 14,
                color: isPaymentCard ? Colors.white : CodeLockColor.accentRose,
              ),
              const SizedBox(width: 4),
              Text(
                "Cancel",
                style: TextStyle(
                  color: isPaymentCard ? Colors.white : CodeLockColor.accentRose,
                  fontWeight: FontWeight.w700,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return InkWell(
      key: const Key('description_card_edit_button'),
      onTap: () {
        detectOnTap();
        controller.enterEditMode();
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isPaymentCard
                ? [
                    Colors.white.withValues(alpha: 0.25),
                    Colors.white.withValues(alpha: 0.14),
                  ]
                : [
                    categorySpec.primary,
                    categorySpec.secondary,
                  ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: isPaymentCard
              ? Border.all(color: Colors.white.withValues(alpha: 0.32))
              : null,
          boxShadow: [
            BoxShadow(
              color: isPaymentCard
                  ? Colors.black.withValues(alpha: 0.18)
                  : categorySpec.primary.withValues(alpha: 0.28),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.edit_rounded,
              size: 14,
              color: Colors.white,
            ),
            const SizedBox(width: 5),
            Text(
              allLanguages?.edit ?? "Edit",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 12.5,
              ),
            ),
          ],
        ),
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
        newImageName: (String imgName) {
          controller.newImageName = imgName;
          data.value = TextEditingController(text: imgName);
        },
        imgFile: (File filename) {
          controller.newFileName = filename;
        },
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
      child: fieldWidget,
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
        Get.back();
      } else {
        controller.enable.value = false;
      }
    }

    if (Get.isRegistered<AdService>()) {
      AdService.to.onActionClick(
        screenName: 'description_screen',
        onProceed: finishAfterSave,
      );
    } else {
      finishAfterSave();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
                Get.back();
                FocusScope.of(context).unfocus();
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
                                  CodeLockString.error,
                                  style: TextStyle(color: CodeLockColor.white),
                                ),
                              );

                            case Status.done:
                              final categorySpec = CategoryVisualSpec.resolve(
                                controller.resolvedCategoryLabel,
                                imgId: controller.catImgId.value,
                              );
                              final isDark = CodeLockColor.isDark;
                              final categoryPalette =
                                  categorySpec.palette(isDark);
                              final visibleItems = controller.enable.value
                                  ? controller.dataIn
                                  : controller.dataIn
                                      .where((e) =>
                                          (e.value?.text ?? '').isNotEmpty)
                                      .toList();
                              final hideTitleField = !controller.enable.value &&
                                  controller.titleEdit.text.isEmpty;

                              return KeyedSubtree(
                                key: ValueKey(controller.formVersion.value),
                                child: Form(
                                  key: _formKey,
                                  child: Column(
                                    children: [
                                      // Category-Matched Vault Credential Card Preview
                                      Container(
                                        margin: const EdgeInsets.symmetric(
                                            horizontal: 20, vertical: 8),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(22),
                                          boxShadow: [
                                            BoxShadow(
                                              color:
                                                  categoryPalette.shadowColor,
                                              blurRadius: 16,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(22),
                                          child: Container(
                                            decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                begin: Alignment.topLeft,
                                                end: Alignment.bottomRight,
                                                colors: categoryPalette
                                                    .surfaceGradient,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(22),
                                              border: Border.all(
                                                color:
                                                    categoryPalette.borderColor,
                                                width: 1.25,
                                              ),
                                            ),
                                            child: Stack(
                                              children: [
                                                Positioned.fill(
                                                  child: CustomPaint(
                                                    painter:
                                                        CategoryCardMotifPainter(
                                                      spec: categorySpec,
                                                      isDark: isDark,
                                                      isCompactList: true,
                                                    ),
                                                  ),
                                                ),
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.all(20),
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Row(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .spaceBetween,
                                                        children: [
                                                          Row(
                                                            children: [
                                                              Container(
                                                                width: 8,
                                                                height: 8,
                                                                decoration:
                                                                    BoxDecoration(
                                                                  shape: BoxShape
                                                                      .circle,
                                                                  color: categoryPalette
                                                                      .dotColor,
                                                                ),
                                                              ),
                                                              const SizedBox(
                                                                  width: 6),
                                                              Text(
                                                                categorySpec
                                                                    .typeLabel
                                                                    .toUpperCase(),
                                                                style:
                                                                    TextStyle(
                                                                  fontSize: 11,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                  letterSpacing:
                                                                      1.1,
                                                                  color: categoryPalette
                                                                      .pillFg,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                          Icon(
                                                            categorySpec
                                                                    .vectorIcon ??
                                                                Icons
                                                                    .shield_rounded,
                                                            size: 20,
                                                            color:
                                                                categoryPalette
                                                                    .pillFg,
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(
                                                          height: 12),
                                                      Row(
                                                        children: [
                                                          CategoryBadgeIcon(
                                                            spec: categorySpec,
                                                            palette:
                                                                categoryPalette,
                                                            iconSize: 22,
                                                            padding: 10,
                                                            radius: 13,
                                                          ),
                                                          const SizedBox(
                                                              width: 12),
                                                          Expanded(
                                                            child: Text(
                                                              controller
                                                                  .currentTitle
                                                                  .value,
                                                              maxLines: 1,
                                                              overflow:
                                                                  TextOverflow
                                                                      .ellipsis,
                                                              style: TextStyle(
                                                                fontSize: 21,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w800,
                                                                color: categoryPalette
                                                                    .titleColor,
                                                                letterSpacing:
                                                                    0.3,
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                      const SizedBox(
                                                          height: 10),
                                                      Row(
                                                        mainAxisAlignment:
                                                            MainAxisAlignment
                                                                .spaceBetween,
                                                        children: [
                                                          Expanded(
                                                            child: Text(
                                                              controller.enable
                                                                      .value
                                                                  ? "Edit Mode Active"
                                                                  : "Read-Only Secure View",
                                                              style: TextStyle(
                                                                fontSize: 13,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w500,
                                                                color: categoryPalette
                                                                    .subtitleColor,
                                                              ),
                                                            ),
                                                          ),
                                                          const SizedBox(
                                                              width: 8),
                                                          _buildCardModeAction(
                                                            context,
                                                            categorySpec:
                                                                categorySpec,
                                                          ),
                                                        ],
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                      // 1-Tap Copy All Details & Formatted Share in View Mode
                                      if (!controller.enable.value &&
                                          visibleItems.isNotEmpty) ...[
                                        Padding(
                                          padding: const EdgeInsets.fromLTRB(
                                              20, 6, 20, 2),
                                          child: Row(
                                            children: [
                                              Expanded(
                                                child: _QuickSummaryActionButton(
                                                  key: const Key(
                                                      'description_copy_details_button'),
                                                  icon: Icons.copy_all_rounded,
                                                  label: 'Copy Details',
                                                  accent: categorySpec.primary,
                                                  onTap: () {
                                                    detectOnTap();
                                                    final entries = VaultShareHelper
                                                        .entriesFromRawDescriptions(
                                                      visibleItems,
                                                      alreadyDecrypted: true,
                                                    );
                                                    VaultShareHelper.copySummary(
                                                      context,
                                                      title: controller
                                                          .currentTitle.value,
                                                      categoryName: controller
                                                          .catName.value,
                                                      entries: entries,
                                                    );
                                                  },
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: _QuickSummaryActionButton(
                                                  key: const Key(
                                                      'description_share_summary_button'),
                                                  icon: Icons.ios_share_rounded,
                                                  label: 'Share Summary',
                                                  accent:
                                                      CodeLockColor.accentSecondary,
                                                  onTap: () {
                                                    detectOnTap();
                                                    final entries = VaultShareHelper
                                                        .entriesFromRawDescriptions(
                                                      visibleItems,
                                                      alreadyDecrypted: true,
                                                    );
                                                    VaultShareHelper.shareSummary(
                                                      context,
                                                      title: controller
                                                          .currentTitle.value,
                                                      categoryName: controller
                                                          .catName.value,
                                                      entries: entries,
                                                    );
                                                  },
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      // Native Ad immediately visible when screen opens in View Mode
                                      if (!controller.enable.value) ...[
                                        const SizedBox(height: 12),
                                        const CodeLockNativeAd(
                                          screenName: 'description_screen',
                                          layoutType: NativeLayout.large,
                                        ),
                                      ],
                                      const SizedBox(height: 10),
                                      if (!hideTitleField) ...[
                                        Info_textField(
                                          controller: controller.titleEdit,
                                          hintText: controller
                                                  .currentTitle.value.isNotEmpty
                                              ? controller.currentTitle.value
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
                                              return CodeLockString.enterTitle;
                                            }
                                            return null;
                                          },
                                        ),
                                        const SizedBox(height: 14),
                                      ],
                                      ListView.separated(
                                        shrinkWrap: true,
                                        physics:
                                            const NeverScrollableScrollPhysics(),
                                        itemCount: visibleItems.length,
                                        separatorBuilder:
                                            (BuildContext context, int index) =>
                                                const SizedBox(height: 14),
                                        itemBuilder: (context, index) =>
                                            _buildFieldWidget(
                                                visibleItems[index], index),
                                      ),
                                      const SizedBox(height: 22),
                                      if (controller.enable.value)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 20),
                                          child: GestureDetector(
                                            key: const Key(
                                                'description_save_edits_button'),
                                            onTap: () => _onSaveEdits(context),
                                            child: Container(
                                              width: double.infinity,
                                              height: 54,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(16),
                                                gradient: LinearGradient(
                                                  colors: [
                                                    categorySpec.primary,
                                                    categorySpec.secondary,
                                                  ],
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: categorySpec.primary
                                                        .withValues(
                                                            alpha: 0.35),
                                                    blurRadius: 15,
                                                    offset: const Offset(0, 5),
                                                  ),
                                                ],
                                              ),
                                              child: Center(
                                                child: controller.isSaving.value
                                                    ? const SizedBox(
                                                        width: 22,
                                                        height: 22,
                                                        child:
                                                            CircularProgressIndicator(
                                                          strokeWidth: 2.5,
                                                          color: Colors.white,
                                                        ),
                                                      )
                                                    : const Text(
                                                        "Save Edits",
                                                        style: TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 19,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          letterSpacing: 1.0,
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
