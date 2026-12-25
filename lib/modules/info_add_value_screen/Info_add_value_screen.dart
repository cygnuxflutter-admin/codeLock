import 'dart:io';
import 'package:code_lock/widget/code_lock_toast.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart'
    hide Status;
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/custom/extension/extension.dart';
import 'package:code_lock/custom/string/code_lock_string.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/custom/field_validation_helper.dart';
import 'package:code_lock/models/get_database/get_subcat.dart';
import 'package:code_lock/models/insert_database/description_insert.dart';
import 'package:code_lock/models/insert_database/title_insert.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/widget/code_lock_checkbox.dart';
import 'package:code_lock/widget/code_lock_container.dart';
import 'package:code_lock/widget/code_lock_datepicker.dart';
import 'package:code_lock/widget/code_lock_imagepicker.dart';
import 'package:code_lock/widget/code_lock_infoTextfield.dart';
import 'package:code_lock/widget/code_lock_passtextfield.dart';
import 'package:code_lock/widget/code_lock_timepicker.dart';
import 'package:code_lock/widget/code_lock_totp_field.dart';
import 'package:code_lock/modules/info_add_value_screen/prefill_note.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:code_lock/widget/field_look.dart';
import 'package:code_lock/widget/code_lock_banner_ad.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'Info_add_value_screen_controller.dart';

class Infoaddvalue extends GetView<InfoAddValueScreenController> {
  Infoaddvalue({Key? key, this.tag}) : super(key: key);

  @override
  // ignore: overridden_fields
  final String? tag;
  final _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Center(
            child: InkWell(
              onTap: () {
                Get.back();
                detectOnTap();
                controller.titleController.clear();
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
                  semanticLabel: 'Back',
                  color: CodeLockColor.white,
                  size: 18,
                ),
              ),
            ),
          ),
        ),
        centerTitle: true,
        title: Obx(() {
          final fallback = allLanguages?.addValue ?? 'Add Value';
          return Text(
            controller.resolveHeaderTitle(fallback: fallback),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: CodeLockColor.white,
              fontWeight: FontWeight.w700,
              fontSize: 20,
              letterSpacing: 0.5,
            ),
          );
        }),
      ),
      bottomNavigationBar: const SafeArea(
        top: false,
        child: CodeLockBannerAd(screenName: 'info_add_value_screen'),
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
          child: SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  children: [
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
                                child: Text(CodeLockString.error,
                                    style:
                                        TextStyle(color: CodeLockColor.white)));

                          case Status.done:
                            final categorySpec = CategoryVisualSpec.resolve(
                              controller.catName.value.isNotEmpty
                                  ? controller.catName.value
                                  : (controller.catIdData ?? ''),
                              imgId: controller.catImgId.value,
                            );
                            return Form(
                              key: _formKey,
                              child: Column(
                                children: [
                                  CategoryHeroCard(
                                    categoryLabel:
                                        controller.catName.value.isNotEmpty
                                            ? controller.catName.value
                                            : (controller.catIdData ?? ''),
                                    imgId: controller.catImgId.value,
                                    title: categorySpec.entryLabel,
                                    subtitle: "Passwords are encrypted when you save",
                                    margin: const EdgeInsets.only(
                                      left: 20,
                                      right: 20,
                                      top: 10,
                                      bottom: 4,
                                    ),
                                    padding: const EdgeInsets.all(15),
                                    titleFontSize: 16.5,
                                  ),
                                  PrefillNote(
                                    filledCount: controller.filledCount,
                                    hasNoFieldForSecret:
                                        controller.hasNoFieldForSecret,
                                  ),
                                  const SizedBox(height: FieldLook.fieldGap),
                                  Info_textField(
                                    controller: controller.titleController,
                                    hintText: CodeLockString.title,
                                    keyboardType: TextInputType.text,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    inputFormatters: [
                                      TitleCaseTextInputFormatter(),
                                    ],
                                    titleText: CodeLockString.title,
                                    obscureText: false,
                                    validator: (value) {
                                      if (value == null || value.isEmpty) {
                                        return CodeLockString.enterTitle;
                                      }
                                      return null;
                                    },
                                  ),
                                  const Padding(
                                    padding:
                                        EdgeInsets.fromLTRB(24, 6, 24, 0),
                                    child: Align(
                                      alignment: Alignment.centerLeft,
                                      child: NameNotEncryptedNote(),
                                    ),
                                  ),
                                  const SizedBox(height: FieldLook.fieldGap),
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics:
                                        const NeverScrollableScrollPhysics(),
                                    itemCount: controller.dataIn.length,
                                    separatorBuilder:
                                        (BuildContext context, int index) =>
                                            const SizedBox(height: FieldLook.fieldGap),
                                    itemBuilder: (context, index) {
                                      SubCat data = controller.dataIn[index];

                                      final field = keyboardType(data.subFieldType) ==
                                              'CheckBox'
                                          ? CustomCheckbox(
                                              titleText:
                                                  data.subName.toString(),
                                              checkValue: (String checkValue) {
                                                controller.dataIn[index]
                                                        .controller =
                                                    TextEditingController(
                                                        text: checkValue
                                                            .toString());
                                              },
                                              // What will be saved, so a
                                              // redrawn form shows the same.
                                              colorValue: const {
                                                    'yes': 0,
                                                    'no': 1
                                                  }[data.controller?.text
                                                      .toLowerCase()] ??
                                                  2,
                                              enable: true.obs,
                                            )
                                          : keyboardType(data.subFieldType) ==
                                                  'ImagePicker'
                                              ? ImageContainer(
                                                  titleText:
                                                      data.subName.toString(),
                                                  onPicked: (name, file) {
                                                    final field = controller
                                                        .dataIn[index];
                                                    controller.pickedPhotos
                                                        .remove(field.controller
                                                            ?.text);
                                                    controller.pickedPhotos[
                                                        name] = file;
                                                    field.controller =
                                                        TextEditingController(
                                                            text: name);
                                                  },
                                                )
                                              : keyboardType(
                                                          data.subFieldType) ==
                                                      'Password'
                                                  ? PassTextField(
                                                      controller: controller
                                                          .dataIn[index]
                                                          .controller,
                                                      titleText: data.subName
                                                          .toString(),
                                                      hintText: data.subName
                                                          .toString(),
                                                      keyboardType:
                                                          FieldValidationHelper
                                                              .getKeyboardType(
                                                                  data
                                                                      .subFieldType,
                                                                  fieldName: data
                                                                      .subName),
                                                      obscureText: true,
                                                      inputFormatters:
                                                          FieldValidationHelper
                                                              .getInputFormatters(
                                                                  data
                                                                      .subFieldType,
                                                                  fieldName: data
                                                                      .subName),
                                                      maxLength:
                                                          FieldValidationHelper
                                                              .getMaxLength(
                                                                  data
                                                                      .subFieldType,
                                                                  fieldName: data
                                                                      .subName),
                                                      validator:
                                                          FieldValidationHelper
                                                              .getValidator(
                                                                  data
                                                                      .subFieldType,
                                                                  fieldName: data
                                                                      .subName,
                                                                  isMandatory:
                                                                      false),
                                                    )
                                                  : keyboardType(data
                                                              .subFieldType) ==
                                                          'TOTP'
                                                      ? TotpFieldCard(
                                                          controller: controller
                                                              .dataIn[index]
                                                              .controller,
                                                          titleText: data
                                                              .subName
                                                              .toString(),
                                                          hintText:
                                                              'Paste Base32 key or otpauth:// URI',
                                                          enabled: true,
                                                        )
                                                      : keyboardType(data
                                                                  .subFieldType) ==
                                                              'DatePicker'
                                                          ? DatePicker(
                                                              titleText: data
                                                                  .subName
                                                                  .toString(),
                                                              hintText: data
                                                                  .subName
                                                                  .toString(),
                                                              controller:
                                                                  controller
                                                                      .dataIn[
                                                                          index]
                                                                      .controller,
                                                            )
                                                          : keyboardType(data
                                                                      .subFieldType) ==
                                                                  'TimePicker'
                                                              ? TimePicker(
                                                                  titleText: data
                                                                      .subName
                                                                      .toString(),
                                                                  hintText: data
                                                                      .subName
                                                                      .toString(),
                                                                  controller: controller
                                                                      .dataIn[
                                                                          index]
                                                                      .controller,
                                                                )
                                                              : Info_textField(
                                                                  key: Key(
                                                                      "${data.subId}"),
                                                                  controller: controller
                                                                      .dataIn[
                                                                          index]
                                                                      .controller,
                                                                  hintText: data
                                                                      .subName
                                                                      .toString(),
                                                                  titleText: data
                                                                      .subName
                                                                      .toString(),
                                                                  keyboardType: FieldValidationHelper.getKeyboardType(
                                                                      data
                                                                          .subFieldType,
                                                                      fieldName:
                                                                          data.subName),
                                                                  textCapitalization: FieldValidationHelper.getTextCapitalization(
                                                                      data
                                                                          .subFieldType,
                                                                      fieldName:
                                                                          data.subName),
                                                                  obscureText:
                                                                      keyboardObSecure(
                                                                          data.subFieldType),
                                                                  inputFormatters: FieldValidationHelper.getInputFormatters(
                                                                      data
                                                                          .subFieldType,
                                                                      fieldName:
                                                                          data.subName),
                                                                  maxLength: FieldValidationHelper.getMaxLength(
                                                                      data
                                                                          .subFieldType,
                                                                      fieldName:
                                                                          data.subName),
                                                                  validator: FieldValidationHelper.getValidator(
                                                                      data
                                                                          .subFieldType,
                                                                      fieldName:
                                                                          data
                                                                              .subName,
                                                                      isMandatory:
                                                                          false),
                                                                );
                                      return FilledSecretField(
                                        isFilled: controller.filledSecrets
                                            .contains(index),
                                        child: field,
                                      );
                                    },
                                  ),
                                  const SizedBox(height: 18),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 20),
                                    child: GestureDetector(
                                      onTap: () async {
                                        detectOnTap();
                                        final isValid =
                                            _formKey.currentState?.validate() ??
                                                false;
                                        if (!isValid) {
                                          return;
                                        }

                                        if (controller.titleController.text
                                            .trim()
                                            .isEmpty) {
                                          return;
                                        } else {
                                          List<SubCat> subData =
                                              controller.dataIn;

                                          final hasAtLeastOneField =
                                              subData.isEmpty ||
                                                  subData.any((item) => (item
                                                              .controller?.text
                                                              .trim() ??
                                                          '')
                                                      .isNotEmpty);
                                          controller.canInsert.value =
                                              hasAtLeastOneField;

                                          if (controller.canInsert.value) {
                                            String catID =
                                                controller.catIdData ?? '';
                                            final baseMicros = DateTime.now()
                                                .microsecondsSinceEpoch;

                                            // Photos first, so a record never
                                            // points at a missing file.
                                            for (final photo in controller
                                                .pickedPhotos.entries) {
                                              await saveImageToAppDir(
                                                  await photo.value
                                                      .readAsBytes(),
                                                  photo.key);
                                            }

                                            //insert title
                                            TitleData titleData = TitleData(
                                              catId: catID,
                                              titleId: 'F_$baseMicros',
                                              titleName: controller
                                                  .titleController.text
                                                  .trim(),
                                              openedCount: 0,
                                            );
                                            await titleData.insertTitleData();

                                            // insert description
                                            for (int i = 0;
                                                i < subData.length;
                                                i++) {
                                              DescriptionData descriptionData =
                                                  DescriptionData(
                                                catId: catID,
                                                subId:
                                                    subData[i].subId.toString(),
                                                subName: subData[i]
                                                    .subName
                                                    .toString(),
                                                subFieldType: subData[i]
                                                    .subFieldType
                                                    .toString(),
                                                titleId: titleData.titleId,
                                                titleName: titleData.titleName,
                                                valueId: 'F_${baseMicros}_$i',
                                                value: subData[i]
                                                        .controller
                                                        ?.text
                                                        .toString() ??
                                                    '',
                                              );

                                              await descriptionData
                                                  .insertDescriptionData();
                                            }

                                            // after completing inserting database and save image
                                            if (Get.isRegistered<
                                                HomeScreenController>()) {
                                              final homeCtrl = Get.find<
                                                  HomeScreenController>();
                                              await homeCtrl.getCatMainData();
                                              await homeCtrl.getTitleData();
                                            }

                                            if (!context.mounted) return;
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              snackBar(
                                                context: context,
                                                msg: "Saved Successfully",
                                              ),
                                            );
                                            Get.back(result: true);
                                          } else {
                                            ScaffoldMessenger.of(context)
                                                .showSnackBar(
                                              snackBar(
                                                context: context,
                                                msg: allLanguages
                                                        ?.atLeastOneFieldFill ??
                                                    "Please fill at least one field",
                                              ),
                                            );
                                          }
                                        }
                                      },
                                      child: Container(
                                        width: double.infinity,
                                        height: FieldLook.buttonHeight,
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          color:
                                              CodeLockColor.accentGradientEnd,
                                        ),
                                        child: Center(
                                          child: Text(
                                            allLanguages?.saveSubValue ??
                                                'Save',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 36),
                                ],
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
        ), // closes SafeArea
      ), // closes Container
    ); // closes Scaffold
  }
}
