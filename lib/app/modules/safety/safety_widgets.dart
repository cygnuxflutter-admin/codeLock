import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/widgets/field_look.dart';
import 'package:code_lock/app/core/widgets/code_lock_banner_ad.dart';
import 'package:code_lock/app/core/widgets/code_lock_native_ad.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

void safetyBack() {
  detectOnTap();
  Get.back();
}

void showSafetyMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      content: Text(message),
    ));
}

/// Opens the dialer or browser. The dialer only shows the number: the user
/// starts the call, so no phone permission is involved.
Future<void> openOutside(BuildContext context, String address) async {
  detectOnTap();
  bool opened = false;
  try {
    opened = await launchUrl(Uri.parse(address),
        mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!opened && context.mounted) {
    showSafetyMessage(context,
        'Could not open ${address.replaceFirst('tel:', '').replaceFirst('https://', '')} on this phone.');
  }
}

class SafetyHeading extends StatelessWidget {
  const SafetyHeading(this.title, {Key? key, this.text}) : super(key: key);

  final String title;
  final String? text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 21,
              height: 1.25,
              fontWeight: FontWeight.w700,
              color: CodeLockColor.white,
            ),
          ),
          if (text != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                text!,
                style: TextStyle(
                    fontSize: 14.5, height: 1.4, color: CodeLockColor.infoText),
              ),
            ),
        ],
      ),
    );
  }
}

/// A short remark in a tinted box.
class SafetyNote extends StatelessWidget {
  const SafetyNote(this.text, {Key? key, this.icon, this.color})
      : super(key: key);

  final String text;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? CodeLockColor.accentVibrant;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon ?? Icons.info_outline_rounded, size: 20, color: tint),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                  fontSize: 13.5, height: 1.4, color: CodeLockColor.white),
            ),
          ),
        ],
      ),
    );
  }
}

class SafetyButton extends StatelessWidget {
  const SafetyButton(
    this.label, {
    Key? key,
    required this.onPressed,
    this.isPrimary = true,
    this.color,
  }) : super(key: key);

  final String label;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final shape =
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));
    final child = Text(
      label,
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
    );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SizedBox(
        width: double.infinity,
        child: isPrimary
            ? FilledButton(
                onPressed: onPressed,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, FieldLook.buttonHeight),
                  backgroundColor: color ?? CodeLockColor.accentGradientEnd,
                  foregroundColor: Colors.white,
                  shape: shape,
                ),
                child: child,
              )
            : OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, FieldLook.buttonHeight),
                  foregroundColor: color ?? CodeLockColor.white,
                  side: BorderSide(color: CodeLockColor.glassBorder),
                  shape: shape,
                ),
                child: child,
              ),
      ),
    );
  }
}

/// One line with an optional tick box, icon and label at the end.
class SafetyRow extends StatelessWidget {
  const SafetyRow({
    Key? key,
    required this.title,
    this.subtitle,
    this.isTicked,
    this.icon,
    this.iconColor,
    this.trailing,
    this.onTap,
  }) : super(key: key);

  final String title;
  final String? subtitle;

  /// Null for a row without a tick box.
  final bool? isTicked;
  final IconData? icon;
  final Color? iconColor;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Semantics(
        checked: isTicked,
        button: isTicked == null && onTap != null,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 54),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  if (isTicked != null)
                    Icon(
                      isTicked!
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 24,
                      color: isTicked!
                          ? CodeLockColor.accentVibrant
                          : CodeLockColor.infoText,
                    )
                  else if (icon != null)
                    Icon(icon,
                        size: 23,
                        color: iconColor ?? CodeLockColor.accentVibrant),
                  if (isTicked != null || icon != null)
                    const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: CodeLockColor.white,
                          ),
                        ),
                        if (subtitle != null)
                          Text(
                            subtitle!,
                            style: TextStyle(
                                fontSize: 12.5, color: CodeLockColor.infoText),
                          ),
                      ],
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 8),
                    trailing!,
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

class SafetyTag extends StatelessWidget {
  const SafetyTag(this.label, {Key? key, required this.color})
      : super(key: key);

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style:
            TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color),
      ),
    );
  }
}

class SafetyField extends StatelessWidget {
  const SafetyField({
    Key? key,
    required this.label,
    required this.controller,
    this.keyboardType,
    this.hint,
    this.isSecret = false,
    this.onTap,
  }) : super(key: key);

  final String label;
  final TextEditingController controller;
  final TextInputType? keyboardType;
  final String? hint;
  final bool isSecret;

  /// Makes the field read-only and opens something else, such as a calendar.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(FieldLook.radius),
          borderSide: BorderSide(color: color),
        );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        readOnly: onTap != null,
        onTap: onTap,
        onChanged: (_) => detectOnTap(),
        obscureText: isSecret,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        style: TextStyle(fontSize: 15.5, color: CodeLockColor.white),
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          labelStyle: TextStyle(color: CodeLockColor.infoText),
          hintStyle: TextStyle(color: CodeLockColor.hinttext),
          isDense: true,
          constraints: const BoxConstraints(minHeight: FieldLook.height),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          filled: true,
          fillColor: CodeLockColor.cardGradientStart,
          suffixIcon: onTap == null
              ? null
              : Icon(Icons.calendar_today_rounded,
                  size: 19, color: CodeLockColor.infoText),
          enabledBorder: border(CodeLockColor.glassBorder),
          focusedBorder: border(CodeLockColor.accentVibrant),
        ),
      ),
    );
  }
}

/// For a phone that could not make its own encryption key.
class SharedKeyNote extends StatelessWidget {
  const SharedKeyNote({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) => SafetyNote(
        'This phone could not make its own encryption key. Your saved values are '
        'encrypted with a key that is the same in every CodeLock app, which '
        'protects them less. CodeLock tries again each time it starts.',
        icon: Icons.warning_amber_rounded,
        color: CodeLockColor.accentAmber,
      );
}

/// Under a field for the name of a record.
class NameNotEncryptedNote extends StatelessWidget {
  const NameNotEncryptedNote({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Text(
      'The name is not encrypted. Do not put a password here.',
      style: TextStyle(fontSize: 12.5, color: CodeLockColor.infoText),
    );
  }
}

/// The ad of a safety screen with little room, below the scrolling part.
class SafetyBanner extends StatelessWidget {
  const SafetyBanner(this.screenName, {Key? key}) : super(key: key);

  /// The name the admin panel uses.
  final String screenName;

  @override
  Widget build(BuildContext context) => SafeArea(
        top: false,
        child: CodeLockBannerAd(screenName: screenName),
      );
}

/// The ad of a safety screen with room for one. Clear of the buttons, so a tap
/// meant for one cannot land on the ad.
class SafetyNativeAd extends StatelessWidget {
  const SafetyNativeAd(this.screenName, {Key? key}) : super(key: key);

  /// The name the admin panel uses.
  final String screenName;

  @override
  Widget build(BuildContext context) => CodeLockNativeAd(
        screenName: screenName,
        layoutType: NativeLayout.compact,
        margin: const EdgeInsets.only(top: 28, bottom: 8),
      );
}
