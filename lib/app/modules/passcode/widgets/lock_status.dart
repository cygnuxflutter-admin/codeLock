import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_controller.dart';

/// The logo, or a clock while the app is locked.
class VaultShield extends StatelessWidget {
  const VaultShield({
    Key? key,
    required this.isLocked,
  }) : super(key: key);

  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 76,
      height: 76,
      child: isLocked
          ? Icon(
              Icons.lock_clock_rounded,
              size: 52,
              color: CodeLockColor.accentRose,
            )
          : Image.asset(
              'assets/AppIcon/logo_transparent.png',
              fit: BoxFit.contain,
              semanticLabel: 'CodeLock',
            ),
    );
  }
}

/// The attempts that are left, or how long the lock takes.
class AttemptsPill extends StatelessWidget {
  const AttemptsPill({
    Key? key,
    required this.controller,
    required this.isLocked,
    required this.failed,
    required this.statusColor,
  }) : super(key: key);

  final MasterPasswordScreenController controller;
  final bool isLocked;
  final int failed;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    final String label = isLocked
        ? 'Locked • ${controller.formattedLockoutTime}'
        : '${3 - failed} of 3 attempts left';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: statusColor.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: statusColor.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: statusColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// The countdown after three wrong passcodes.
class LockoutCard extends StatelessWidget {
  const LockoutCard({
    Key? key,
    required this.controller,
  }) : super(key: key);

  final MasterPasswordScreenController controller;

  @override
  Widget build(BuildContext context) {
    final double ratio = (controller.remainingLockoutSeconds.value /
            MasterPasswordScreenController.lockoutDurationSeconds)
        .clamp(0.0, 1.0);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Container(
          margin: const EdgeInsets.only(top: 16, left: 24, right: 24),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                CodeLockColor.cardGradientStart,
                CodeLockColor.cardGradientEnd,
              ],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: CodeLockColor.accentRose.withValues(alpha: 0.4),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shield_outlined,
                    size: 18,
                    color: CodeLockColor.accentRose,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      "App Locked (3 Failed Attempts)",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: CodeLockColor.accentRose,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                "Please wait before trying again:",
                style: TextStyle(
                  fontSize: 12,
                  color: CodeLockColor.infoText,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
                decoration: BoxDecoration(
                  color: CodeLockColor.accentRose.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: CodeLockColor.accentRose.withValues(alpha: 0.25),
                  ),
                ),
                child: Text(
                  controller.formattedLockoutTime,
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.2,
                    color: CodeLockColor.accentRose,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 4,
                  backgroundColor:
                      CodeLockColor.accentRose.withValues(alpha: 0.12),
                  valueColor:
                      AlwaysStoppedAnimation<Color>(CodeLockColor.accentRose),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Says where the vault is kept.
class OnDeviceNote extends StatelessWidget {
  const OnDeviceNote({
    Key? key,
    required this.accent,
  }) : super(key: key);

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 18),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
        decoration: BoxDecoration(
          color: CodeLockColor.glassBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: CodeLockColor.glassBorder,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.verified_user_outlined,
              size: 14,
              color: accent,
            ),
            const SizedBox(width: 7),
            Text(
              "Your vault is on this device",
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
                color: CodeLockColor.infoText,
                letterSpacing: 0.4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
