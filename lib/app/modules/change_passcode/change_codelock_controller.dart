import 'package:code_lock/app/core/values/code_lock_string.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/widgets/code_lock_message.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

class ChangeCodeLockScreenController extends GetxController {
  final GlobalKey<FormState> formKeyPassword = GlobalKey<FormState>();
  final GlobalKey<FormState> formKeyPasscode = GlobalKey<FormState>();

  TextEditingController otp3 = TextEditingController();
  TextEditingController otp4 = TextEditingController();
  TextEditingController otp5 = TextEditingController();

  /// Whether the three passcodes show as dots.
  final RxBool isHidden = true.obs;

  @override
  void onInit() {
    super.onInit();
    _forget();
  }

  @override
  void onClose() {
    _forget();
    otp3.dispose();
    otp4.dispose();
    otp5.dispose();
    super.onClose();
  }

  /// These live outside the screen, so an old passcode must not stay in them.
  void _forget() {
    CodeLockString.pas4 = '';
    CodeLockString.pas5 = '';
    CodeLockString.pas6 = '';
  }

  Future<void> password(BuildContext context) async {
    if (!formKeyPassword.currentState!.validate()) return;
    await _change(context, old: otp3.text, updated: otp5.text);
  }

  Future<void> newPasswordToast(BuildContext context) async {
    if (!formKeyPasscode.currentState!.validate()) return;
    await _change(context,
        old: CodeLockString.pas4, updated: CodeLockString.pas6);
  }

  /// Wrong tries here count together with the ones on the lock screen.
  Future<void> _change(
    BuildContext context, {
    required String old,
    required String updated,
  }) async {
    await LocalData.reload();
    if (LocalData.getRemainingLockoutSeconds() > 0) {
      await MasterPassword.ask();
      return;
    }
    if (old != LocalData.getPasswordData) {
      final left = await LocalData.addFailedAttempt();
      if (left == 0) {
        await MasterPassword.ask();
      } else if (context.mounted) {
        showCodeLockToast(context,
            text: '${allLanguages!.oldpwdiswrong}. '
                '$left ${left == 1 ? 'try' : 'tries'} left.');
      }
      return;
    }
    await LocalData.clearLockout();
    await LocalData.setPasswordData(updated);
    if (!context.mounted) return;
    showCodeLockToast(context, text: "Passcode changed successfully");
    Get.back();
  }
}
