import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/widget/code_lock_toast.dart';
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart'
    hide Status;
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/custom/extension/extension.dart';
import 'package:code_lock/custom/field_validation_helper.dart';
import 'package:code_lock/custom/image/code_lock_image.dart';
import 'package:code_lock/custom/string/code_lock_string.dart';
import 'package:code_lock/models/insert_database/cat_main_insert.dart';
import 'package:code_lock/models/insert_database/sub_cat_insert.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/widget/code_lock_container.dart';
import 'package:code_lock/widget/code_lock_tetxtfield.dart';
import 'package:code_lock/widget/code_lock_text.dart';
import 'package:code_lock/widget/code_lock_toast.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'field_screen_controller.dart';

class FieldScreen extends StatefulWidget {
  const FieldScreen({Key? key}) : super(key: key);

  @override
  State<FieldScreen> createState() => _FieldScreenState();
}

class _FieldScreenState extends State<FieldScreen> {
  FieldScreenController controller = FieldScreenController();
  final _formKey = GlobalKey<FormState>();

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
                FocusScope.of(context).unfocus();
                Get.back();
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
                  size: 18,
                  color: CodeLockColor.white,
                ),
              ),
            ),
          ),
        ),
        centerTitle: true,
        title: Text(
          allLanguages!.addGroupName,
          style: TextStyle(
            color: CodeLockColor.white,
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
        actions: const [],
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
                  physics: const BouncingScrollPhysics(),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Form(
                        key: _formKey,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                margin: const EdgeInsets.only(bottom: 16),
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: CodeLockColor.glassBg,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: CodeLockColor.accentVibrant
                                        .withValues(alpha: 0.28),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(
                                      Icons.tips_and_updates_outlined,
                                      size: 19,
                                      color: CodeLockColor.accentVibrant,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        "Enter a category name, tap the icon on the left to customize it, then tap quick field presets or + Add New Field below.",
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          height: 1.4,
                                          color: CodeLockColor.infoText,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ValueListenableBuilder<TextEditingValue>(
                                valueListenable: controller.groupName,
                                builder: (context, value, _) {
                                  return Obx(() {
                                    final imgId = controller
                                        .getReturnValue(controller.Index.value);
                                    final typedName = value.text.trim();
                                    final previewLabel = typedName.isEmpty
                                        ? 'Category Preview'
                                        : typedName;
                                    final spec = CategoryVisualSpec.resolve(
                                      previewLabel,
                                      imgId: imgId,
                                    );
                                    return CategoryHeroCard(
                                      categoryLabel: previewLabel,
                                      imgId: imgId,
                                      fallbackImage: AssetImage(controller
                                          .images[controller.Index.value]),
                                      eyebrow: 'Preview',
                                      title: previewLabel,
                                      subtitle: spec.typeLabel,
                                      margin: const EdgeInsets.only(bottom: 16),
                                      padding: const EdgeInsets.all(14),
                                      titleFontSize: 16.5,
                                    );
                                  });
                                },
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(
                                        left: 4, bottom: 8),
                                    child: CodeLockText(
                                      text: allLanguages!.groupName,
                                      fontsize: 16,
                                      fontWeight: FontWeight.w600,
                                      color:
                                          CodeLockColor.white.withOpacity(0.7),
                                    ),
                                  ),
                                  codeLockTextfield(
                                    firstColor: CodeLockColor.darkblue,
                                    SecondColor: CodeLockColor.white,
                                    HinttextColor: CodeLockColor.grey,
                                    controller: controller.groupName,
                                    keyboardType: TextInputType.text,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    inputFormatters: [
                                      TitleCaseTextInputFormatter(),
                                    ],
                                    hintText: allLanguages!.enterGroupName,
                                    validator: (value) {
                                      if (value == null ||
                                          value.trim().isEmpty) {
                                        return allLanguages!.plzentergroname;
                                      }
                                      return null;
                                    },
                                    onChanged: (_) => detectOnTap(),
                                    prefixWidget: GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        detectOnTap();
                                        showModalBottomSheet(
                                          useSafeArea: true,
                                          isScrollControlled: true,
                                          isDismissible: true,
                                          backgroundColor: Colors.transparent,
                                          context: context,
                                          builder: (BuildContext context) {
                                            return Material(
                                              color: Colors.transparent,
                                              child: Container(
                                                decoration: BoxDecoration(
                                                  color: CodeLockColor
                                                      .bgGradientStart,
                                                  borderRadius:
                                                      const BorderRadius
                                                          .vertical(
                                                          top: Radius.circular(
                                                              24)),
                                                  border: Border.all(
                                                      color: CodeLockColor
                                                          .glassBorder,
                                                      width: 1.2),
                                                ),
                                                constraints: BoxConstraints(
                                                  maxHeight:
                                                      MediaQuery.of(context)
                                                              .size
                                                              .height *
                                                          0.5,
                                                ),
                                                child: SafeArea(
                                                  top: false,
                                                  child: Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const SizedBox(
                                                          height: 12),
                                                      Container(
                                                        width: 48,
                                                        height: 6,
                                                        decoration:
                                                            BoxDecoration(
                                                          color: CodeLockColor
                                                              .white
                                                              .withOpacity(0.2),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(10),
                                                        ),
                                                      ),
                                                      const SizedBox(
                                                          height: 16),
                                                      CodeLockText(
                                                        text: "Select Icon",
                                                        fontsize: 22,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        color:
                                                            CodeLockColor.white,
                                                      ),
                                                      const SizedBox(height: 4),
                                                      CodeLockText(
                                                        text:
                                                            "Choose an icon for this group",
                                                        fontsize: 14,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: CodeLockColor
                                                            .white
                                                            .withOpacity(0.7),
                                                      ),
                                                      const SizedBox(
                                                          height: 16),
                                                      Divider(
                                                          color: CodeLockColor
                                                              .glassBorder,
                                                          height: 1),
                                                      Expanded(
                                                        child: GridView.builder(
                                                          physics:
                                                              const BouncingScrollPhysics(),
                                                          padding:
                                                              const EdgeInsets
                                                                  .all(24),
                                                          gridDelegate:
                                                              const SliverGridDelegateWithFixedCrossAxisCount(
                                                            crossAxisCount: 4,
                                                            crossAxisSpacing:
                                                                16,
                                                            mainAxisSpacing: 16,
                                                          ),
                                                          itemCount: controller
                                                              .images.length,
                                                          itemBuilder:
                                                              (context, index) {
                                                            return GestureDetector(
                                                              onTap: () {
                                                                detectOnTap();
                                                                setState(() {
                                                                  controller
                                                                          .Index
                                                                          .value =
                                                                      index;
                                                                });
                                                                Future.delayed(
                                                                    const Duration(
                                                                        milliseconds:
                                                                            150),
                                                                    () {
                                                                  Get.back();
                                                                });
                                                              },
                                                              child: Obx(() {
                                                                final isSelected =
                                                                    controller
                                                                            .Index
                                                                            .value ==
                                                                        index;
                                                                return AnimatedScale(
                                                                  scale:
                                                                      isSelected
                                                                          ? 1.05
                                                                          : 1.0,
                                                                  duration: const Duration(
                                                                      milliseconds:
                                                                          150),
                                                                  child: Stack(
                                                                    children: [
                                                                      AnimatedContainer(
                                                                        duration:
                                                                            const Duration(milliseconds: 150),
                                                                        decoration:
                                                                            BoxDecoration(
                                                                          color: isSelected
                                                                              ? CodeLockColor.accentVibrant.withOpacity(0.15)
                                                                              : CodeLockColor.glassBg,
                                                                          borderRadius:
                                                                              BorderRadius.circular(16),
                                                                          border:
                                                                              Border.all(
                                                                            color: isSelected
                                                                                ? CodeLockColor.accentVibrant
                                                                                : CodeLockColor.glassBorder,
                                                                            width: isSelected
                                                                                ? 1.5
                                                                                : 1.0,
                                                                          ),
                                                                        ),
                                                                        child:
                                                                            Center(
                                                                          child:
                                                                              Image(
                                                                            height:
                                                                                32,
                                                                            width:
                                                                                32,
                                                                            color:
                                                                                CodeLockColor.white,
                                                                            image:
                                                                                AssetImage(controller.images[index]),
                                                                          ),
                                                                        ),
                                                                      ),
                                                                      if (isSelected)
                                                                        Positioned(
                                                                          bottom:
                                                                              6,
                                                                          right:
                                                                              6,
                                                                          child:
                                                                              Container(
                                                                            padding:
                                                                                const EdgeInsets.all(3),
                                                                            decoration:
                                                                                BoxDecoration(
                                                                              color: CodeLockColor.accentVibrant,
                                                                              shape: BoxShape.circle,
                                                                            ),
                                                                            child: const Icon(Icons.check,
                                                                                color: Colors.white,
                                                                                size: 12),
                                                                          ),
                                                                        ),
                                                                    ],
                                                                  ),
                                                                );
                                                              }),
                                                            );
                                                          },
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                        );
                                      },
                                      child: Container(
                                        width: 64,
                                        margin:
                                            const EdgeInsets.only(right: 12),
                                        decoration: BoxDecoration(
                                          color: Colors.transparent,
                                          border: Border(
                                            right: BorderSide(
                                                color:
                                                    CodeLockColor.glassBorder,
                                                width: 1.2),
                                          ),
                                        ),
                                        child: Center(
                                          child: Obx(
                                            () => Image(
                                              height: 28,
                                              width: 28,
                                              color: CodeLockColor.white,
                                              image: AssetImage(
                                                controller.images[
                                                    controller.Index.value],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              ListView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: controller.multipleField.length,
                                itemBuilder: (context, index) {
                                  final element =
                                      controller.multipleField[index];
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: CustomTextField(
                                      key: ObjectKey(element),
                                      index: index,
                                      customFieldController: element,
                                      onSelectKeyBoardType: (int value) {
                                        element.selectedIndex = value;
                                      },
                                      onDelete: () {
                                        detectOnTap();
                                        setState(() {
                                          controller.multipleField
                                              .removeAt(index);
                                        });
                                      },
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 10),
                              Padding(
                                padding:
                                    const EdgeInsets.only(left: 4, bottom: 8),
                                child: CodeLockText(
                                  text: "Quick Field Presets (Tap to add)",
                                  fontsize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: CodeLockColor.white.withOpacity(0.65),
                                ),
                              ),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final preset in const [
                                    MapEntry("User Name", 1),
                                    MapEntry("Password", 2),
                                    MapEntry("Number / ID", 0),
                                    MapEntry("Email", 8),
                                    MapEntry("Website", 9),
                                    MapEntry("Notes", 10),
                                    MapEntry("Photo", 5),
                                  ])
                                    ActionChip(
                                      backgroundColor: CodeLockColor.glassBg,
                                      side: BorderSide(
                                        color: CodeLockColor.accentVibrant
                                            .withValues(alpha: 0.35),
                                      ),
                                      avatar: Icon(
                                        Icons.add_rounded,
                                        size: 16,
                                        color: CodeLockColor.accentVibrant,
                                      ),
                                      label: Text(
                                        preset.key,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: CodeLockColor.white,
                                        ),
                                      ),
                                      onPressed: () {
                                        detectOnTap();
                                        setState(() {
                                          controller.multipleField.add(
                                            CustomFieldController(
                                              controller: TextEditingController(
                                                  text: preset.key),
                                              keyboardTye: TextInputType.text,
                                              fieldController: controller,
                                              selectedIndex: preset.value,
                                            ),
                                          );
                                        });
                                      },
                                    ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(8),
                                  splashColor: CodeLockColor.accentVibrant
                                      .withOpacity(0.3),
                                  highlightColor: CodeLockColor.accentVibrant
                                      .withOpacity(0.1),
                                  onTap: () {
                                    setState(() {
                                      detectOnTap();
                                      if (_formKey.currentState!.validate()) {
                                        controller.multipleField.add(
                                          CustomFieldController(
                                            controller: TextEditingController(),
                                            keyboardTye: TextInputType.text,
                                            fieldController: controller,
                                            selectedIndex: 0,
                                          ),
                                        );
                                      }
                                    });
                                  },
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 8.0),
                                    child: Row(
                                      mainAxisSize: MainAxisSize
                                          .min, // To keep ripple only around content if needed, but since it's in a column it might take full width. Using MainAxisSize.min for Row is good.
                                      children: [
                                        Icon(Icons.add_circle_outline,
                                            color: CodeLockColor.white,
                                            size: 24),
                                        const SizedBox(width: 10),
                                        Text(
                                          allLanguages!.addNewField,
                                          style: TextStyle(
                                            color: CodeLockColor.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Divider(
                                  color: CodeLockColor.glassBorder, height: 1),
                              const SizedBox(height: 24),
                              SizedBox(
                                width: double.infinity,
                                height: 56,
                                child: ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        CodeLockColor.accentGradientEnd,
                                    elevation: 0,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(18),
                                    ),
                                  ),
                                  onPressed: () async {
                                    detectOnTap();
                                    if (_formKey.currentState!.validate()) {
                                      if (controller.multipleField.isEmpty) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          snackBar(
                                            context: context,
                                            msg: allLanguages!.addNewField,
                                            textStyle: TextStyle(
                                              color: CodeLockColor.homelist,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        );
                                      } else {
                                        final baseMicros = DateTime.now()
                                            .microsecondsSinceEpoch;
                                        String catId = 'F_$baseMicros';

                                        // insert cat Main
                                        CatMainData catData = CatMainData(
                                          catId: catId,
                                          catName:
                                              controller.groupName.text.trim(),
                                          catImg: FieldScreenController()
                                              .getReturnValue(
                                                  controller.Index.value),
                                          openedCount: 0,
                                        );
                                        await catData.insertCatMainData();

                                        // insert sub cat
                                        for (int i = 0;
                                            i < controller.multipleField.length;
                                            i++) {
                                          final element =
                                              controller.multipleField[i];
                                          SubCategoryData subCategoryData =
                                              SubCategoryData(
                                            catId: catId,
                                            subId: 'F_${baseMicros}_$i',
                                            subFieldType: element.selectedIndex,
                                            subName:
                                                element.controller.text.trim(),
                                            isMandatory: element.isMandatory,
                                          );
                                          await subCategoryData
                                              .insertSubCatData();
                                        }

                                        if (Get.isRegistered<
                                            HomeScreenController>()) {
                                          final homeCtrl =
                                              Get.find<HomeScreenController>();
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
                                        Get.back();
                                      }
                                    }
                                  },
                                  child: CodeLockText(
                                    text: allLanguages!.save,
                                    fontsize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                            ],
                          ),
                        ),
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

class CustomTextField extends StatefulWidget {
  const CustomTextField({
    Key? key,
    required this.index,
    required this.customFieldController,
    required this.onSelectKeyBoardType,
    required this.onDelete,
  }) : super(key: key);

  final int index;
  final CustomFieldController customFieldController;
  final void Function(int value) onSelectKeyBoardType;
  final VoidCallback onDelete;

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  FieldScreenController controller = FieldScreenController();
  late String selectedValue;

  @override
  void initState() {
    super.initState();
    final samples = widget.customFieldController.fieldController.samples;
    final idx = widget.customFieldController.selectedIndex;
    selectedValue =
        (idx >= 0 && idx < samples.length) ? samples[idx] : CodeLockString.abc;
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
            controller: widget.customFieldController.controller,
            firstColor: CodeLockColor.darkblue,
            SecondColor: CodeLockColor.white,
            HinttextColor: CodeLockColor.grey,
            keyboardType: widget.customFieldController.keyboardTye,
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
                              itemCount: widget.customFieldController
                                  .fieldController.samples.length,
                              itemBuilder: (context, index) {
                                final sample = widget.customFieldController
                                    .fieldController.samples[index];
                                final isSelected = selectedValue == sample;
                                return InkWell(
                                  onTap: () {
                                    setState(() {
                                      detectOnTap();
                                      selectedValue = sample;
                                      widget.onSelectKeyBoardType(index);
                                      controller.selected_keyboard = index;
                                    });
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
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: CodeLockColor.glassBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: CodeLockColor.glassBorder,
                  width: 1.2,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      selectedValue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: CodeLockColor.white,
                        fontSize: 16,
                      ),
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

class CustomFieldController {
  final TextEditingController controller;
  final TextInputType keyboardTye;
  final FieldScreenController fieldController;
  int selectedIndex;
  int isMandatory;

  CustomFieldController({
    required this.controller,
    required this.keyboardTye,
    this.selectedIndex = 0,
    this.isMandatory = 0,
    required this.fieldController,
  });
}
