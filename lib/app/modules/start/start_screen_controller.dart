import 'package:code_lock/app/modules/premium/paywall.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/policy/policy_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

/// Sets the first passcode or password of a new vault, once the user agrees to
/// the privacy terms.
class StartScreenController extends GetxController {
  static const int passcodeLength = 4;

  final TextEditingController otp1 = TextEditingController();
  final TextEditingController otp2 = TextEditingController();

  final ScrollController scroll = ScrollController();

  final RxBool usePassword = false.obs;
  final RxString entered = ''.obs;

  /// The passcode typed the first time, while it is typed once more.
  final RxString first = ''.obs;
  final RxString error = ''.obs;

  /// The passcode was typed twice the same way.
  final RxBool isReady = false.obs;

  bool _isBusy = false;

  /// Digits of the second time from someone who types on without a pause.
  String _early = '';

  bool get isConfirming => first.value.isNotEmpty;

  void switchMode() {
    if (_isBusy) return;
    startOver();
    usePassword.value = !usePassword.value;
  }

  void startOver() {
    entered.value = '';
    first.value = '';
    error.value = '';
    isReady.value = false;
    _early = '';
    otp1.clear();
    otp2.clear();
  }

  Future<void> addDigit(String digit) async {
    if (_isBusy && !isConfirming) _early += digit;
    if (_isBusy || entered.value.length >= passcodeLength) return;
    error.value = '';
    entered.value += digit;
    if (entered.value.length < passcodeLength) return;

    // Long enough to see the last dot fill.
    _isBusy = true;
    await Future<void>.delayed(const Duration(milliseconds: 150));
    _isBusy = false;
    if (isClosed) return;

    if (!isConfirming) {
      first.value = entered.value;
      entered.value = '';
      final early = _early;
      _early = '';
      early.split('').forEach(addDigit);
    } else if (first.value == entered.value) {
      isReady.value = true;
      _showAgreement();
    } else {
      startOver();
      error.value = 'The passcodes did not match. Please start again.';
    }
  }

  /// On a small phone the button is below the keypad, out of sight.
  void _showAgreement() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (isClosed || !scroll.hasClients) return;
      if (scroll.position.extentAfter <= 0) return;
      scroll.animateTo(scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    });
  }

  void removeDigit() {
    if (_isBusy) return;
    if (isReady.value) return startOver();
    if (entered.value.isEmpty) return;
    entered.value = entered.value.substring(0, entered.value.length - 1);
  }

  /// The button that says "Agree and start".
  Future<void> agreeAndStart() async {
    if (!usePassword.value) {
      if (isReady.value) await _finish(first.value, isPassword: false);
    } else if (otp1.text.length < 6) {
      error.value = 'Use at least 6 characters.';
    } else if (otp1.text != otp2.text) {
      error.value = 'The passwords did not match.';
    } else {
      await _finish(otp1.text, isPassword: true);
    }
  }

  Future<void> _finish(String secret, {required bool isPassword}) async {
    if (_isBusy) return;
    _isBusy = true;
    try {
      // The login mark comes last, so it never stands without a passcode.
      await LocalData.setAcceptedPolicyVersion(PolicyScreen.version);
      await LocalData.setPasswordData(secret);
      await LocalData.setIsPass(isPassword);
      await LocalData.setIsLogin(true);
    } catch (_) {
      _isBusy = false;
      startOver();
      error.value = 'It could not be saved. Please try again.';
      return;
    }
    // Home comes first. The fingerprint is offered at a later opening.
    BiometricService.instance.markSetupSuggestionPromptedThisSession();
    await Paywall.openHome(isNewUser: true);
    SingletonTimer().startTimer();
  }

  @override
  void onClose() {
    otp1.dispose();
    otp2.dispose();
    scroll.dispose();
    super.onClose();
  }
}
