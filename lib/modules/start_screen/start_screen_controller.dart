import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/string/code_lock_string.dart';
import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/widget/code_lock_tost.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:otp_text_field/otp_field.dart';

class StartScreenController extends GetxController {
  int? passcode;

  OtpFieldController otpController1 = OtpFieldController();

  OtpFieldController otpController2 = OtpFieldController();

  TextEditingController otp1 = TextEditingController();

  TextEditingController otp2 = TextEditingController();

  final SingletonTimer time = SingletonTimer();
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();

  RxString passcodeText = ''.obs;
  RxString confirmPasscodeText = ''.obs;

  void clearAllFields() {
    otp1.clear();
    otp2.clear();
    CodeLockString.pas = "";
    CodeLockString.pas2 = "";
    passcodeText.value = '';
    confirmPasscodeText.value = '';
    try {
      otpController1.clear();
    } catch (_) {}
    try {
      otpController2.clear();
    } catch (_) {}
  }

  @override
  void onClose() {
    otp1.dispose();
    otp2.dispose();
    super.onClose();
  }

  password(BuildContext context) {
    if (otp1.text.length < 6 || otp2.text.length < 6) {
      CodeLockToast(context, text: CodeLockString.passLength6);
    } else if (otp1.text == otp2.text) {
      LocalData.setPasswordData(otp2.text);
      LocalData.setIsLogin(true);
      LocalData.setIsPass(true);
      AdService.to.showDirectInterstitial(
        screenName: 'start_screen',
        onProceed: () {
          Get.offAllNamed(AppRoutes.HomeScreen);
          time.startTimer();
        },
      );
      CodeLockToast(context, text: allLanguages!.login_successfully);
    } else {
      CodeLockToast(context, text: allLanguages!.passwordNotMatch);
      otp1.clear();
      otp2.clear();
    }
  }

  passCode(BuildContext context) {
    if (CodeLockString.pas.isEmpty || CodeLockString.pas2.isEmpty) {
      CodeLockToast(context, text: allLanguages!.plzenterpasscode);
    } else if (CodeLockString.pas2.length < 4 ||
        CodeLockString.pas.length < 4) {
      CodeLockToast(context, text: allLanguages!.passcodelenghthshouldbe4digit);
    } else if (CodeLockString.pas == CodeLockString.pas2) {
      LocalData.setPasswordData(CodeLockString.pas2);
      LocalData.setIsLogin(true);
      LocalData.setIsPass(false);
      AdService.to.showDirectInterstitial(
        screenName: 'start_screen',
        onProceed: () {
          Get.offAllNamed(AppRoutes.HomeScreen);
          time.startTimer();
        },
      );
      CodeLockToast(context, text: allLanguages!.login_successfully);
    } else {
      CodeLockToast(context, text: allLanguages!.passwordNotMatch);
      try {
        otpController1.clear();
      } catch (_) {}
      try {
        otpController2.clear();
      } catch (_) {}
      CodeLockString.pas = "";
      CodeLockString.pas2 = "";
      passcodeText.value = '';
      confirmPasscodeText.value = '';
    }
  }
}
