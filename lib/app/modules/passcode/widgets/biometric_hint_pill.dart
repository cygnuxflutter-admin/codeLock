import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_controller.dart';

/// Offers fingerprint or face unlock once the vault is open.
class BiometricHintPill extends StatelessWidget {
  const BiometricHintPill({
    Key? key,
    required this.controller,
    required this.isQueued,
    required this.biometricLabel,
    required this.biometricIcon,
    required this.accent,
    this.fullWidth = false,
  }) : super(key: key);

  final MasterPasswordScreenController controller;
  final bool isQueued;
  final String biometricLabel;
  final IconData biometricIcon;
  final Color accent;
  final bool fullWidth;

  @override
  Widget build(BuildContext context) {
    final pill = Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('biometric_setup_hint_pill'),
        onTap: () {
          FocusScope.of(context).unfocus();
          HapticFeedback.selectionClick();
          controller.onTapSetupBiometricHint();
        },
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: fullWidth ? double.infinity : null,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: isQueued
                ? accent.withValues(alpha: 0.12)
                : CodeLockColor.glassBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isQueued
                  ? accent.withValues(alpha: 0.45)
                  : accent.withValues(alpha: 0.25),
              width: 1.1,
            ),
          ),
          child: Row(
            mainAxisSize: fullWidth ? MainAxisSize.max : MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                isQueued ? Icons.check_circle_outline_rounded : biometricIcon,
                size: 17,
                color: accent,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  isQueued
                      ? "Unlock with ${LocalData.getIsPass == true ? 'password' : 'PIN'} to enable $biometricLabel"
                      : "Enable $biometricLabel after unlock",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isQueued ? accent : CodeLockColor.infoText,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              if (!isQueued) ...[
                const SizedBox(width: 5),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 11,
                  color: accent.withValues(alpha: 0.8),
                ),
              ],
            ],
          ),
        ),
      ),
    );

    if (fullWidth) {
      return pill;
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: pill,
    );
  }
}
