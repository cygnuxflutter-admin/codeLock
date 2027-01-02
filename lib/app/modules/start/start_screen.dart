import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/modules/policy/policy_screen.dart';
import 'package:code_lock/app/modules/start/start_screen_controller.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_exit_dialog.dart';
import 'package:code_lock/app/core/widgets/code_lock_textfield.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

/// The whole start for a new user on one screen: what the app does, a passcode
/// or a password, and the privacy terms. Someone who already has a vault sees
/// only [PolicyScreen] after an update.
class StartScreen extends GetView<StartScreenController> {
  const StartScreen({Key? key}) : super(key: key);

  void _handleBack(BuildContext context) {
    if (controller.usePassword.value) {
      controller.switchMode();
    } else if (controller.isConfirming) {
      controller.startOver();
    } else {
      CodeLockExitDialog.show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _handleBack(context);
      },
      child: Obx(() {
        ThemeController.instance.themeVersion.value;
        return Scaffold(
          backgroundColor: CodeLockColor.bgGradientStart,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, box) => SingleChildScrollView(
                controller: controller.scroll,
                child: Center(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(maxWidth: 460, minHeight: box.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
                      child: Obx(() => _buildSteps(box.maxHeight < 720)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  /// In an Obx of its own: one around the LayoutBuilder would not notice what
  /// is read in here.
  Widget _buildSteps(bool compact) {
    ThemeController.instance.themeVersion.value;
    final usePassword = controller.usePassword.value;
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildIntro(),
        if (usePassword) _buildPasswordForm() else _buildPasscode(compact),
        _buildAgreement(usePassword || controller.isReady.value),
      ],
    );
  }

  Widget _buildIntro() {
    return Row(
      children: [
        Image.asset('assets/AppIcon/logo_transparent.png',
            width: 52, height: 52, semanticLabel: 'CodeLock'),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your passwords, cards and IDs in one place',
                style: TextStyle(
                  fontSize: 19,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.white,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Kept on this phone, not on a server of ours.',
                style: TextStyle(fontSize: 13.5, color: CodeLockColor.infoText),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTitle(String title) {
    return Semantics(
      liveRegion: true,
      header: true,
      child: Text(
        title,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: CodeLockColor.white,
        ),
      ),
    );
  }

  Widget _buildError() {
    return Semantics(
      liveRegion: true,
      child: Text(
        controller.error.value,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: CodeLockColor.accentRose,
        ),
      ),
    );
  }

  Widget _buildPasscode(bool compact) {
    final filled = controller.entered.value.length;
    final accent = CodeLockColor.accentGradientEnd;
    return Column(
      children: [
        const SizedBox(height: 16),
        _buildTitle(controller.isReady.value
            ? 'Your passcode is ready'
            : controller.isConfirming
                ? 'Type it once more'
                : 'Make a 4-digit passcode'),
        const SizedBox(height: 14),
        Semantics(
          label: '$filled of 4 digits typed',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (int i = 0; i < StartScreenController.passcodeLength; i++)
                Container(
                  key: ValueKey('passcode_dot_$i'),
                  width: 18,
                  height: 18,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < filled ? accent : Colors.transparent,
                    border: Border.all(color: accent, width: 2),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        _buildError(),
        const SizedBox(height: 6),
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
          ['Password', '0', '<'],
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                for (final key in row)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 5),
                      child: key == 'Password'
                          ? _buildSwitch('Use a password')
                          : _buildKey(key, compact ? 48 : 56),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildKey(String key, double height) {
    final isDelete = key == '<';
    return Material(
      color: CodeLockColor.glassBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: CodeLockColor.glassBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: ValueKey(isDelete ? 'start_key_delete' : 'start_key_$key'),
        onTap: () {
          HapticFeedback.selectionClick();
          isDelete ? controller.removeDigit() : controller.addDigit(key);
        },
        child: SizedBox(
          height: height,
          child: Center(
            child: isDelete
                ? Icon(Icons.backspace_outlined,
                    size: 22,
                    semanticLabel: 'Delete last digit',
                    color: CodeLockColor.infoText)
                : Text(
                    key,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: CodeLockColor.white,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildPasswordForm() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Column(
        children: [
          _buildTitle('Make a password of 6 characters or more'),
          const SizedBox(height: 16),
          _buildPasswordField(controller.otp1, 'Password'),
          const SizedBox(height: 14),
          _buildPasswordField(controller.otp2, 'Type it once more'),
          const SizedBox(height: 12),
          _buildError(),
          _buildSwitch('Use a 4-digit passcode'),
        ],
      ),
    );
  }

  Widget _buildSwitch(String label) {
    return TextButton(
      key: const Key('start_switch_mode'),
      onPressed: controller.switchMode,
      style: TextButton.styleFrom(
        foregroundColor: CodeLockColor.accentGradientEnd,
        minimumSize: const Size(48, 48),
        padding: EdgeInsets.zero,
      ),
      child: Text(label,
          textAlign: TextAlign.center, style: const TextStyle(fontSize: 13)),
    );
  }

  Widget _buildPasswordField(TextEditingController text, String hint) {
    return codeLockTextfield(
      controller: text,
      keyboardType: TextInputType.text,
      hintText: hint,
      firstColor: CodeLockColor.accentVibrant,
      SecondColor: CodeLockColor.glassBg,
      HinttextColor: CodeLockColor.white,
      cursorColor: CodeLockColor.accentVibrant,
      isPassword: true,
    );
  }

  Widget _buildAgreement(bool canStart) {
    final small =
        TextStyle(fontSize: 12.5, height: 1.4, color: CodeLockColor.infoText);
    // Every line describes what the code does. Change both together, and
    // PolicyScreen too.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Do not forget it: we cannot recover it. Ads and app statistics use '
          'the internet and can receive your advertising ID, IP address and '
          'device details. We do not send them your saved records.',
          textAlign: TextAlign.center,
          style: small,
        ),
        TextButton(
          key: const Key('start_terms_button'),
          onPressed: () => Get.toNamed(AppRoutes.PolicyInfoScreen),
          style: TextButton.styleFrom(
            foregroundColor: CodeLockColor.accentGradientEnd,
            minimumSize: const Size(48, 44),
          ),
          child: const Text('Read the privacy terms'),
        ),
        SizedBox(
          height: 52,
          child: FilledButton(
            key: const Key('policy_agree_button'),
            onPressed: canStart
                ? () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    controller.agreeAndStart();
                  }
                : null,
            style: FilledButton.styleFrom(
              backgroundColor: CodeLockColor.accentGradientEnd,
              foregroundColor: Colors.white,
              disabledBackgroundColor: CodeLockColor.glassBorder,
              disabledForegroundColor: CodeLockColor.infoText,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: const Text(
              'Agree and start',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}
