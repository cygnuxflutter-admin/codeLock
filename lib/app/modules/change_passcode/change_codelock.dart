import 'dart:math' as math;
import 'package:code_lock/app/core/values/code_lock_image.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/utils/extension.dart';
import 'package:code_lock/app/core/values/code_lock_string.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/widgets/code_lock_textfield.dart';
import 'package:code_lock/app/core/widgets/field_look.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:otp_text_field/otp_field.dart';
import 'package:otp_text_field/otp_field_style.dart';
import 'package:otp_text_field/style.dart';
import 'package:code_lock/app/modules/change_passcode/change_codelock_controller.dart';

class ChangeCodeLockScreen extends GetView<ChangeCodeLockScreenController> {
  const ChangeCodeLockScreen({Key? key}) : super(key: key);

  String? _lengthProblem(String pin) {
    if (pin.isEmpty) return allLanguages!.entersomething;
    return pin.length < 4
        ? allLanguages!.passcodelenghthshouldbe4digit
        : null;
  }

  Widget _passcodeField(
    BuildContext context, {
    required String label,
    required ValueChanged<String> onChanged,
    required FormFieldValidator<String> validator,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              label,
              style: TextStyle(
                color: CodeLockColor.white,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 16),
          FormField<String>(
            validator: validator,
            builder: (state) {
              void changed(String pin) {
                detectOnTap();
                onChanged(pin);
                state.didChange(pin);
              }

              return Column(
                children: [
                  Obx(() => OTPTextField(
                        length: 4,
                        obscureText: controller.isHidden.value,
                        width: ResponsiveLayout.otpContainerWidth(
                          context.getWidth,
                          maxWidth: 340,
                        ),
                        textFieldAlignment: MainAxisAlignment.spaceEvenly,
                        fieldWidth: ResponsiveLayout.otpBoxWidth(
                          context.getWidth,
                          maxContainerWidth: 340,
                        ),
                        fieldStyle: FieldStyle.box,
                        outlineBorderRadius: 16,
                        style: TextStyle(
                          fontSize: 22,
                          color: CodeLockColor.white,
                          fontWeight: FontWeight.bold,
                        ),
                        otpFieldStyle: OtpFieldStyle(
                          disabledBorderColor: CodeLockColor.glassBorder,
                          focusBorderColor: CodeLockColor.accentVibrant,
                          errorBorderColor: state.hasError
                              ? CodeLockColor.red
                              : CodeLockColor.accentVibrant,
                          backgroundColor: CodeLockColor.glassBg,
                          borderColor: CodeLockColor.glassBorder,
                        ),
                        onChanged: changed,
                        onCompleted: changed,
                      )),
                  if (state.hasError)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: Text(
                        state.errorText!,
                        style:
                            const TextStyle(color: Colors.red, fontSize: 12),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0.0,
        centerTitle: true,
        title: Text(
          allLanguages!.changeCodelock,
          style: TextStyle(
            color: CodeLockColor.white,
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: 0.5,
          ),
        ),
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Center(
            child: InkWell(
              onTap: () {
                detectOnTap();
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
            physics: const BouncingScrollPhysics(),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      Image(
                        image: const AssetImage(CodeLockImages.change_lock),
                        width: math.min(context.getWidth * 0.32, 130.0),
                      ),
                      const SizedBox(height: 24),
                      RichText(
                        text: TextSpan(
                          children: [
                            TextSpan(
                              text:
                                  "${allLanguages!.changeCodelock.split(" ").first} ",
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: CodeLockColor.accentVibrant,
                              ),
                            ),
                            TextSpan(
                              text: allLanguages!.changeCodelock
                                  .split(" ")
                                  .skip(1)
                                  .join(" "),
                              style: TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: CodeLockColor.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        LocalData.getIsPass == true
                            ? "Create a new secure password"
                            : "Create a new secure 4-digit passcode",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: CodeLockColor.white.withOpacity(0.7),
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 32),
                      LocalData.getIsPass == true
                          ? Form(
                              key: controller.formKeyPassword,
                              child: Column(
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: codeLockTextfield(
                                      controller: controller.otp3,
                                      isPassword: true,
                                      keyboardType: TextInputType.text,
                                      hintText: allLanguages!.OldPassword,
                                      firstColor: CodeLockColor.white,
                                      SecondColor: CodeLockColor.gray,
                                      HinttextColor: CodeLockColor.hinttext,
                                      cursorColor: CodeLockColor.white,
                                      onChanged: (_) => detectOnTap(),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return allLanguages!.entersomething;
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 28),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: codeLockTextfield(
                                      controller: controller.otp4,
                                      isPassword: true,
                                      keyboardType: TextInputType.text,
                                      hintText: allLanguages!.newpassword,
                                      firstColor: CodeLockColor.white,
                                      SecondColor: CodeLockColor.gray,
                                      HinttextColor: CodeLockColor.hinttext,
                                      cursorColor: CodeLockColor.white,
                                      onChanged: (_) => detectOnTap(),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return allLanguages!.entersomething;
                                        }
                                        if (value.length < 6) {
                                          return CodeLockString.passLength6;
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 28),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8),
                                    child: codeLockTextfield(
                                      controller: controller.otp5,
                                      isPassword: true,
                                      keyboardType: TextInputType.text,
                                      hintText: allLanguages!.confirmPassword,
                                      firstColor: CodeLockColor.white,
                                      SecondColor: CodeLockColor.gray,
                                      HinttextColor: CodeLockColor.hinttext,
                                      cursorColor: CodeLockColor.white,
                                      onChanged: (_) => detectOnTap(),
                                      validator: (value) {
                                        if (value == null || value.isEmpty) {
                                          return allLanguages!.entersomething;
                                        }
                                        if (value != controller.otp4.text) {
                                          return allLanguages!.newpwdisnotmatch;
                                        }
                                        return null;
                                      },
                                    ),
                                  ),
                                  const SizedBox(height: 40),
                                  Container(
                                    width: double.infinity,
                                    height: FieldLook.buttonHeight,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(18),
                                      color: CodeLockColor.accentGradientEnd,
                                    ),
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        shadowColor: Colors.transparent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(18),
                                        ),
                                      ),
                                      onPressed: () {
                                        detectOnTap();
                                        FocusScope.of(context).unfocus();
                                        controller.password(context);
                                      },
                                      child: const Text(
                                        "Change Password",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                ],
                              ),
                            )
                          : const SizedBox(),
                      LocalData.getIsPass == false
                          ? Form(
                              key: controller.formKeyPasscode,
                              child: Column(
                                children: [
                                  _passcodeField(
                                    context,
                                    label: allLanguages!.oldpasscode,
                                    onChanged: (pin) =>
                                        CodeLockString.pas4 = pin,
                                    validator: (_) =>
                                        _lengthProblem(CodeLockString.pas4),
                                  ),
                                  const SizedBox(height: 28),
                                  _passcodeField(
                                    context,
                                    label: allLanguages!.newpasscode,
                                    onChanged: (pin) =>
                                        CodeLockString.pas5 = pin,
                                    validator: (_) =>
                                        _lengthProblem(CodeLockString.pas5),
                                  ),
                                  const SizedBox(height: 28),
                                  _passcodeField(
                                    context,
                                    label: allLanguages!.confirmPasscode,
                                    onChanged: (pin) =>
                                        CodeLockString.pas6 = pin,
                                    validator: (_) {
                                      if (CodeLockString.pas6.isEmpty) {
                                        return allLanguages!.entersomething;
                                      }
                                      return CodeLockString.pas6 ==
                                              CodeLockString.pas5
                                          ? null
                                          : allLanguages!.newpwdisnotmatch;
                                    },
                                  ),
                                  const SizedBox(height: 16),
                                  Obx(() => TextButton.icon(
                                        key: const Key('show_passcodes'),
                                        onPressed: () {
                                          detectOnTap();
                                          controller.isHidden.toggle();
                                        },
                                        icon: Icon(controller.isHidden.value
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined),
                                        label: Text(controller.isHidden.value
                                            ? 'Show passcodes'
                                            : 'Hide passcodes'),
                                      )),
                                  const SizedBox(height: 24),
                                  Container(
                                    width: double.infinity,
                                    height: FieldLook.buttonHeight,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(18),
                                      color: CodeLockColor.accentGradientEnd,
                                    ),
                                    child: ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.transparent,
                                        shadowColor: Colors.transparent,
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(18),
                                        ),
                                      ),
                                      onPressed: () {
                                        detectOnTap();
                                        FocusScope.of(context).unfocus();
                                        controller.newPasswordToast(context);
                                      },
                                      child: const Text(
                                        "Change Passcode",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  )
                                ],
                              ),
                            )
                          : const SizedBox(),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
