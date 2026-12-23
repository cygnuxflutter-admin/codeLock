import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/enums.dart';
import 'package:code_lock/custom/extension/extension.dart';
import 'package:code_lock/custom/string/code_lock_string.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/modules/start_screen/start_screen_controller.dart';
import 'package:code_lock/widget/code_lock_button.dart';
import 'package:code_lock/widget/code_lock_exit_dialog.dart';
import 'package:code_lock/widget/code_lock_tetxtfield.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:otp_text_field/otp_field.dart';
import 'package:otp_text_field/otp_field_style.dart';
import 'package:otp_text_field/style.dart';

class StartScreen extends GetView<StartScreenController> {
  const StartScreen({Key? key}) : super(key: key);

  void _handleBack(BuildContext context) {
    if (dashBoardMenu.value != DashBoardMenu.startScreen) {
      controller.clearAllFields();
      dashBoardMenu.value = DashBoardMenu.startScreen;
    } else {
      CodeLockExitDialog.show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBack(context);
      },
      child: Scaffold(
        extendBodyBehindAppBar: true,
        body: Obx(
          () => Container(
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
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Header section
                        Padding(
                          padding: const EdgeInsets.only(left: 8.0, top: 16.0),
                          child: IconButton(
                            icon: Icon(Icons.arrow_back_ios,
                                color: CodeLockColor.white, size: 20),
                            onPressed: () => _handleBack(context),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24.0),
                          child: Text(
                            allLanguages!.createNewAccount,
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: CodeLockColor.white,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 24.0, vertical: 8.0),
                          child: Text(
                            dashBoardMenu.value == DashBoardMenu.passWordScreen
                                ? "Create a strong password to protect your vault."
                                : (dashBoardMenu.value ==
                                        DashBoardMenu.passCodeScreen
                                    ? "Create a secure 4-digit passcode to protect your vault."
                                    : "Choose how you want to secure your vault."),
                            style: TextStyle(
                              fontSize: 14,
                              color: CodeLockColor.white.withOpacity(0.7),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        dashBoardMenu.value == DashBoardMenu.startScreen
                            ? Column(
                                children: [
                                  _buildSelectionCard(
                                    icon: Icons.lock,
                                    title: "Use ${allLanguages!.password}",
                                    subtitle:
                                        "Secure your vault with a strong password",
                                    onTap: () {
                                      dashBoardMenu.value =
                                          DashBoardMenu.passWordScreen;
                                    },
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 24.0, horizontal: 40.0),
                                    child: Row(
                                      children: [
                                        Expanded(
                                            child: Divider(
                                                color: CodeLockColor.white
                                                    .withOpacity(0.2))),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 16.0),
                                          child: Text(
                                            allLanguages!.or,
                                            style: TextStyle(
                                                color: CodeLockColor.white
                                                    .withOpacity(0.5),
                                                fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        Expanded(
                                            child: Divider(
                                                color: CodeLockColor.white
                                                    .withOpacity(0.2))),
                                      ],
                                    ),
                                  ),
                                  _buildSelectionCard(
                                    icon: Icons.apps,
                                    title: "Use ${allLanguages!.passcode}",
                                    subtitle:
                                        "Secure your vault with a 4-digit passcode",
                                    onTap: () {
                                      dashBoardMenu.value =
                                          DashBoardMenu.passCodeScreen;
                                    },
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.fromLTRB(
                                        24, 22, 24, 24),
                                    child: Container(
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: CodeLockColor.glassBg,
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: CodeLockColor.accentVibrant
                                              .withValues(alpha: 0.25),
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            Icons.lightbulb_outline_rounded,
                                            size: 18,
                                            color: CodeLockColor.accentVibrant,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              "Not sure which to pick? Choose 4-digit Passcode for fast everyday unlocking, or Password (6+ characters) for extra complexity. You can switch anytime in Settings.",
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
                                  ),
                                ],
                              )
                            : const SizedBox(),
                        dashBoardMenu.value == DashBoardMenu.passWordScreen
                            ? Form(
                                key: controller.formKey,
                                child: Column(
                                  children: [
                                    const SizedBox(height: 18),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 20, right: 20),
                                      child: codeLockTextfield(
                                        controller: controller.otp1,
                                        keyboardType: TextInputType.text,
                                        hintText: allLanguages!.password,
                                        firstColor: CodeLockColor.accentVibrant,
                                        SecondColor: CodeLockColor.glassBg,
                                        HinttextColor: CodeLockColor.white,
                                        cursorColor:
                                            CodeLockColor.accentVibrant,
                                        isPassword: true,
                                        validator: (val) =>
                                            val == null || val.isEmpty
                                                ? "Please enter your password"
                                                : null,
                                      ),
                                    ),
                                    const SizedBox(height: 18),
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          left: 20, right: 20),
                                      child: codeLockTextfield(
                                        controller: controller.otp2,
                                        keyboardType: TextInputType.text,
                                        hintText: allLanguages!.confirmPassword,
                                        firstColor: CodeLockColor.accentVibrant,
                                        SecondColor: CodeLockColor.glassBg,
                                        HinttextColor: CodeLockColor.white,
                                        cursorColor:
                                            CodeLockColor.accentVibrant,
                                        isPassword: true,
                                        validator: (val) =>
                                            val == null || val.isEmpty
                                                ? "Please confirm your password"
                                                : null,
                                      ),
                                    ),
                                    const SizedBox(height: 36),
                                    CodeLockButton(
                                      size: ResponsiveLayout.clampedButtonSize(
                                        context.getWidth,
                                      ),
                                      buttonText: "Create Account",
                                      onPressed: () {
                                        FocusScope.of(context).unfocus();
                                        if (controller.formKey.currentState!
                                            .validate()) {
                                          controller.password(context);
                                        }
                                      },
                                    ),
                                    const SizedBox(height: 24),
                                  ],
                                ),
                              )
                            : const SizedBox(),
                        dashBoardMenu.value == DashBoardMenu.passCodeScreen
                            ? Column(
                                children: [
                                  const SizedBox(height: 8),
                                  Center(
                                    child: Text(
                                      "Create Passcode",
                                      style: TextStyle(
                                          color: CodeLockColor.white
                                              .withOpacity(0.9),
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 25.0, vertical: 8),
                                      child: OTPTextField(
                                        controller: controller.otpController1,
                                        length: 4,
                                        width:
                                            ResponsiveLayout.otpContainerWidth(
                                                context.getWidth),
                                        textFieldAlignment:
                                            MainAxisAlignment.spaceEvenly,
                                        fieldWidth:
                                            ResponsiveLayout.otpBoxWidth(
                                                context.getWidth),
                                        fieldStyle: FieldStyle.box,
                                        outlineBorderRadius: 16,
                                        obscureText: true,
                                        style: TextStyle(
                                            fontSize: 28,
                                            color: CodeLockColor.white,
                                            fontWeight: FontWeight.bold),
                                        otpFieldStyle: OtpFieldStyle(
                                          disabledBorderColor:
                                              CodeLockColor.glassBorder,
                                          enabledBorderColor:
                                              CodeLockColor.glassBorder,
                                          focusBorderColor:
                                              CodeLockColor.accentVibrant,
                                          errorBorderColor: CodeLockColor.green,
                                          backgroundColor:
                                              CodeLockColor.glassBg,
                                        ),
                                        onChanged: (pin) {
                                          CodeLockString.pas = pin;
                                          controller.passcodeText.value = pin;
                                        },
                                        onCompleted: (pin) {
                                          CodeLockString.pas = pin;
                                          controller.passcodeText.value = pin;
                                        },
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 22),
                                  Center(
                                    child: Text(
                                      allLanguages!.confirmPasscode,
                                      style: TextStyle(
                                          color: CodeLockColor.white
                                              .withOpacity(0.9),
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                                  const SizedBox(height: 14),
                                  Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 25.0, vertical: 8),
                                      child: OTPTextField(
                                        controller: controller.otpController2,
                                        length: 4,
                                        width:
                                            ResponsiveLayout.otpContainerWidth(
                                                context.getWidth),
                                        textFieldAlignment:
                                            MainAxisAlignment.spaceEvenly,
                                        fieldWidth:
                                            ResponsiveLayout.otpBoxWidth(
                                                context.getWidth),
                                        fieldStyle: FieldStyle.box,
                                        outlineBorderRadius: 16,
                                        obscureText: true,
                                        style: TextStyle(
                                            fontSize: 28,
                                            color: CodeLockColor.white,
                                            fontWeight: FontWeight.bold),
                                        otpFieldStyle: OtpFieldStyle(
                                          disabledBorderColor:
                                              CodeLockColor.glassBorder,
                                          enabledBorderColor:
                                              CodeLockColor.glassBorder,
                                          focusBorderColor:
                                              CodeLockColor.accentVibrant,
                                          errorBorderColor: CodeLockColor.green,
                                          backgroundColor:
                                              CodeLockColor.glassBg,
                                        ),
                                        onChanged: (pin) {
                                          CodeLockString.pas2 = pin;
                                          controller.confirmPasscodeText.value =
                                              pin;
                                        },
                                        onCompleted: (pin) {
                                          CodeLockString.pas2 = pin;
                                          controller.confirmPasscodeText.value =
                                              pin;
                                        },
                                      ),
                                    ),
                                  ),

                                  // Passcode Validation Indicator
                                  if (controller.passcodeText.value.length ==
                                          4 &&
                                      controller.confirmPasscodeText.value
                                              .length ==
                                          4)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 16.0),
                                      child: Text(
                                        controller.passcodeText.value ==
                                                controller
                                                    .confirmPasscodeText.value
                                            ? "✓ Passcodes match"
                                            : "Passcodes do not match.",
                                        style: TextStyle(
                                          color:
                                              controller.passcodeText.value ==
                                                      controller
                                                          .confirmPasscodeText
                                                          .value
                                                  ? CodeLockColor.green
                                                  : CodeLockColor.white
                                                      .withOpacity(0.7),
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),

                                  const SizedBox(height: 32),
                                  CodeLockButton(
                                    size: ResponsiveLayout.clampedButtonSize(
                                      context.getWidth,
                                    ),
                                    buttonText: "Create Account",
                                    onPressed: () {
                                      FocusScope.of(context).unfocus();
                                      controller.passCode(context);
                                    },
                                  ),
                                  const SizedBox(height: 24),
                                ],
                              )
                            : const SizedBox(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  CodeLockColor.cardGradientStart,
                  CodeLockColor.cardGradientEnd,
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: CodeLockColor.glassBorder,
                width: 1.2,
              ),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(20),
                child: Row(
                  children: [
                    // Glowing Icon Container
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            CodeLockColor.accentGradientStart,
                            CodeLockColor.accentGradientEnd,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Icon(icon, color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 16),
                    // Text Column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            title,
                            style: TextStyle(
                                color: CodeLockColor.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            subtitle,
                            style: TextStyle(
                                color: CodeLockColor.white.withOpacity(0.6),
                                fontSize: 13,
                                fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.chevron_right_rounded,
                        color: CodeLockColor.white.withOpacity(0.4), size: 24),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
