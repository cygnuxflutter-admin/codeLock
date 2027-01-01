import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_textfield.dart';
import 'package:code_lock/app/core/widgets/field_look.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_controller.dart';
import 'package:code_lock/app/modules/passcode/widgets/biometric_hint_pill.dart';

/// Unlocks a vault that has a password instead of a passcode.
class PasswordCard extends StatelessWidget {
  const PasswordCard({
    Key? key,
    required this.controller,
    required this.isLocked,
    required this.showBiometric,
    required this.showBiometricSetupHint,
    required this.isSetupQueued,
    required this.isAuthenticating,
    required this.biometricLabel,
    required this.biometricIcon,
    required this.accent,
  }) : super(key: key);

  final MasterPasswordScreenController controller;
  final bool isLocked;
  final bool showBiometric;
  final bool showBiometricSetupHint;
  final bool isSetupQueued;
  final bool isAuthenticating;
  final String biometricLabel;
  final IconData biometricIcon;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final String passwordHint = allLanguages?.password ?? "Password";

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    CodeLockColor.cardGradientStart,
                    CodeLockColor.cardGradientEnd,
                  ],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: CodeLockColor.glassBorder,
                  width: 1.4,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: CodeLockColor.accentVibrant
                              .withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: Icon(
                          Icons.vpn_key_rounded,
                          size: 18,
                          color: CodeLockColor.accentVibrant,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              "Master Password",
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                                color: CodeLockColor.white,
                              ),
                            ),
                            Text(
                              "Unlocks your vault",
                              style: TextStyle(
                                fontSize: 11.5,
                                color: CodeLockColor.infoText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  IgnorePointer(
                    ignoring: isLocked,
                    child: Opacity(
                      opacity: isLocked ? 0.45 : 1.0,
                      child: codeLockTextfield(
                        controller: controller.password,
                        hintText: passwordHint,
                        firstColor: CodeLockColor.accentVibrant,
                        SecondColor: Colors.black.withValues(alpha: 0.2),
                        HinttextColor:
                            CodeLockColor.white.withValues(alpha: 0.5),
                        cursorColor: CodeLockColor.accentVibrant,
                        isPassword: true,
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  InkWell(
                    onTap: isLocked
                        ? null
                        : () {
                            FocusScope.of(context).unfocus();
                            controller.passwordToast(context);
                          },
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      height: FieldLook.buttonHeight,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: isLocked
                            ? null
                            : LinearGradient(
                                colors: [
                                  CodeLockColor.accentGradientStart,
                                  CodeLockColor.accentGradientEnd,
                                ],
                              ),
                        color: isLocked ? CodeLockColor.glassBorder : null,
                        boxShadow: isLocked
                            ? []
                            : [
                                BoxShadow(
                                  color: CodeLockColor.accentVibrant
                                      .withValues(alpha: 0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                      ),
                      alignment: Alignment.center,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isLocked
                                ? Icons.lock_clock_rounded
                                : Icons.lock_open_rounded,
                            size: 20,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              isLocked
                                  ? "Vault Locked (${controller.formattedLockoutTime})"
                                  : "Unlock Vault",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (showBiometric) ...[
                    const SizedBox(height: 12),
                    Center(
                      child: IconButton(
                        key: const Key('biometric_password_button'),
                        tooltip: 'Biometric unlock',
                        onPressed: isLocked || isAuthenticating
                            ? null
                            : () {
                                FocusScope.of(context).unfocus();
                                controller.authenticateWithBiometrics(context);
                              },
                        icon: Icon(biometricIcon, size: 30),
                        style: IconButton.styleFrom(
                          fixedSize: const Size(56, 56),
                          foregroundColor: accent,
                          backgroundColor: accent.withValues(alpha: 0.12),
                          side: BorderSide(
                              color: accent.withValues(alpha: 0.38),
                              width: 1.3),
                        ),
                      ),
                    ),
                  ],
                  if (!showBiometric && showBiometricSetupHint) ...[
                    const SizedBox(height: 12),
                    BiometricHintPill(
                      controller: controller,
                      isQueued: isSetupQueued,
                      biometricLabel: biometricLabel,
                      biometricIcon: biometricIcon,
                      accent: accent,
                      fullWidth: true,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
