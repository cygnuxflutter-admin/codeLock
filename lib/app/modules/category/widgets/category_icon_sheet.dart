import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/code_lock_text.dart';
import 'package:code_lock/app/modules/category/category_choices.dart';
import 'package:code_lock/app/modules/category/category_form_controller.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The pictures a category can have. A tap takes one and closes the sheet.
class CategoryIconSheet extends StatelessWidget {
  const CategoryIconSheet(this.controller, {Key? key}) : super(key: key);

  final CategoryFormController controller;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: Container(
        decoration: BoxDecoration(
          color: CodeLockColor.bgGradientStart,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
        ),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.5,
        ),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 12),
              Container(
                width: 48,
                height: 6,
                decoration: BoxDecoration(
                  color: CodeLockColor.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              CodeLockText(
                text: "Select Icon",
                fontsize: 22,
                fontWeight: FontWeight.bold,
                color: CodeLockColor.white,
              ),
              const SizedBox(height: 4),
              CodeLockText(
                text: "Choose an icon for this group",
                fontsize: 14,
                fontWeight: FontWeight.w500,
                color: CodeLockColor.white.withOpacity(0.7),
              ),
              const SizedBox(height: 16),
              Divider(color: CodeLockColor.glassBorder, height: 1),
              Expanded(
                child: GridView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.all(24),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: CategoryChoices.images.length,
                  itemBuilder: (context, index) {
                    return GestureDetector(
                      onTap: () {
                        detectOnTap();
                        controller.Index.value = index;
                        Future.delayed(const Duration(milliseconds: 150), () {
                          Get.back();
                        });
                      },
                      child: Obx(() {
                        final isSelected = controller.Index.value == index;
                        return AnimatedScale(
                          scale: isSelected ? 1.05 : 1.0,
                          duration: const Duration(milliseconds: 150),
                          child: Stack(
                            children: [
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? CodeLockColor.accentVibrant
                                          .withOpacity(0.15)
                                      : CodeLockColor.glassBg,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: isSelected
                                        ? CodeLockColor.accentVibrant
                                        : CodeLockColor.glassBorder,
                                    width: isSelected ? 1.5 : 1.0,
                                  ),
                                ),
                                child: Center(
                                  child: Image(
                                    height: 32,
                                    width: 32,
                                    color: CodeLockColor.white,
                                    image: AssetImage(
                                        CategoryChoices.images[index]),
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Positioned(
                                  bottom: 6,
                                  right: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: CodeLockColor.accentVibrant,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.check,
                                        color: Colors.white, size: 12),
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
  }
}
