import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/analytics_service.dart';
import 'package:code_lock/services/biometric_service.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:code_lock/widget/code_lock_tost.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Glassmorphic bottom sheet that suggests enabling device biometrics inside
/// CodeLock when the user enters the app with device biometrics already turned on.
class BiometricSuggestionSheet extends StatefulWidget {
  const BiometricSuggestionSheet({
    Key? key,
    required this.availability,
    required this.hostContext,
    this.source = 'home_entry_suggestion',
    this.onEnabled,
  }) : super(key: key);

  final BiometricAvailability availability;
  final BuildContext hostContext;
  final String source;
  final VoidCallback? onEnabled;

  /// Displays the biometric setup suggestion sheet and returns `true` if
  /// biometric unlock was enabled, `false` or `null` otherwise.
  static Future<bool?> show(
    BuildContext context, {
    required BiometricAvailability availability,
    String source = 'home_entry_suggestion',
    VoidCallback? onEnabled,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => BiometricSuggestionSheet(
        availability: availability,
        hostContext: context,
        source: source,
        onEnabled: onEnabled,
      ),
    );
  }

  @override
  State<BiometricSuggestionSheet> createState() =>
      _BiometricSuggestionSheetState();
}

class _BiometricSuggestionSheetState extends State<BiometricSuggestionSheet> {
  bool _isVerifying = false;

  Future<void> _onEnablePressed() async {
    if (_isVerifying) return;
    detectOnTap();
    HapticFeedback.lightImpact();

    setState(() {
      _isVerifying = true;
    });

    try {
      final label = widget.availability.label;
      final result = await BiometricService.instance.enableBiometricUnlock(
        reason: 'Verify your $label to enable quick vault unlock',
        source: widget.source,
      );
      detectOnTap();
      if (!mounted) return;

      if (result.isSuccess) {
        widget.onEnabled?.call();
        Navigator.of(context).pop(true);
        if (widget.hostContext.mounted) {
          CodeLockToast(
            widget.hostContext,
            text: '$label unlock enabled successfully',
          );
        }
        return;
      }

      final message = BiometricService.errorMessageFor(result.status);
      if (message != null && mounted) {
        CodeLockToast(context, text: message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  void _onMaybeLater() {
    if (_isVerifying) return;
    detectOnTap();
    HapticFeedback.selectionClick();
    AnalyticsService.instance.logCustomEvent(
      name: 'biometric_suggestion_deferred',
      parameters: {'biometric_type': widget.availability.label},
    );
    Navigator.of(context).pop(false);
  }

  Future<void> _onDontAskAgain() async {
    if (_isVerifying) return;
    detectOnTap();
    HapticFeedback.selectionClick();
    await LocalData.setIsBiometricSuggestionDismissed(true);
    AnalyticsService.instance.logCustomEvent(
      name: 'biometric_suggestion_dismissed',
      parameters: {'biometric_type': widget.availability.label},
    );
    if (mounted) {
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.availability.label;
    final icon = widget.availability.icon;
    final isPassMode = LocalData.getIsPass == true;
    final accent = CodeLockColor.accentVibrant;
    final onAccent = ThemeController.instance.onAccentColor;
    final media = MediaQuery.of(context);
    final isCompact = media.size.height < 640;

    return Align(
      alignment: Alignment.bottomCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 500,
          maxHeight: media.size.height * 0.9,
        ),
        child: Container(
          decoration: BoxDecoration(
            color: CodeLockColor.bgGradientStart,
            borderRadius:
                const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black
                    .withValues(alpha: CodeLockColor.isDark ? 0.45 : 0.14),
                blurRadius: 28,
                offset: const Offset(0, -6),
              ),
            ],
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                22,
                isCompact ? 10 : 12,
                22,
                isCompact ? 12 : 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 44,
                    height: 5,
                    decoration: BoxDecoration(
                      color: CodeLockColor.gray.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  SizedBox(height: isCompact ? 12 : 18),

                  // Glowing Biometric Emblem
                  Container(
                    width: isCompact ? 56 : 72,
                    height: isCompact ? 56 : 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          accent.withValues(alpha: 0.22),
                          CodeLockColor.accentSecondary.withValues(alpha: 0.12),
                        ],
                      ),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.45),
                        width: 1.5,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.2),
                          blurRadius: 20,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      size: isCompact ? 28 : 36,
                      color: accent,
                    ),
                  ),
                  SizedBox(height: isCompact ? 10 : 14),

                  // Eyebrow Badge
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt_rounded, size: 13, color: accent),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            'QUICK UNLOCK SUGGESTION',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: accent,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Title
                  Text(
                    label.toLowerCase().contains('unlock')
                        ? 'Enable $label?'
                        : 'Enable $label Unlock?',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: CodeLockColor.white,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Description
                  Text(
                    'Your device already has $label turned on. Set it up in CodeLock to unlock your encrypted vault in 1 tap instead of entering your ${isPassMode ? 'master password' : 'passcode'} every time.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      height: 1.45,
                      color: CodeLockColor.infoText,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: isCompact ? 12 : 16),

                  // Highlight Chips
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _SuggestionBenefitPill(
                        icon: Icons.touch_app_rounded,
                        label: '1-Tap Access',
                        color: accent,
                      ),
                      _SuggestionBenefitPill(
                        icon: Icons.shield_outlined,
                        label: '+25% Vault Health',
                        color: CodeLockColor.accentSecondary,
                      ),
                      _SuggestionBenefitPill(
                        icon: Icons.pin_outlined,
                        label: isPassMode ? 'Password Backup' : 'PIN Backup',
                        color: CodeLockColor.accentAmber,
                      ),
                    ],
                  ),
                  SizedBox(height: isCompact ? 14 : 20),

                  // Primary Action: Enable Biometrics
                  Container(
                    width: double.infinity,
                    height: isCompact ? 48 : 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          CodeLockColor.accentGradientStart,
                          CodeLockColor.accentGradientEnd,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: accent.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        key: const Key('biometric_suggestion_enable_btn'),
                        borderRadius: BorderRadius.circular(16),
                        onTap: _isVerifying ? null : _onEnablePressed,
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (_isVerifying)
                                  SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: onAccent,
                                    ),
                                  )
                                else
                                  Icon(icon, size: 21, color: onAccent),
                                const SizedBox(width: 9),
                                Flexible(
                                  child: Text(
                                    _isVerifying
                                        ? 'Verifying $label...'
                                        : 'Enable $label',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: onAccent,
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: isCompact ? 8 : 10),

                  // Secondary Action: Maybe Later
                  SizedBox(
                    width: double.infinity,
                    height: isCompact ? 42 : 46,
                    child: OutlinedButton(
                      key: const Key('biometric_suggestion_later_btn'),
                      onPressed: _isVerifying ? null : _onMaybeLater,
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: CodeLockColor.glassBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'Maybe Later',
                        style: TextStyle(
                          color: CodeLockColor.white,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),

                  // Tertiary Action: Don't ask again
                  TextButton(
                    key: const Key('biometric_suggestion_dismiss_btn'),
                    onPressed: _isVerifying ? null : _onDontAskAgain,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    child: Text(
                      "Don't ask again",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: CodeLockColor.gray,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SuggestionBenefitPill extends StatelessWidget {
  const _SuggestionBenefitPill({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: CodeLockColor.glassBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: CodeLockColor.white,
            ),
          ),
        ],
      ),
    );
  }
}

/// Slim dismissible Home banner reminding users that biometric unlock is
/// available on their device and can be enabled in 1 tap.
class BiometricReminderBanner extends StatefulWidget {
  const BiometricReminderBanner({
    Key? key,
    required this.availability,
    required this.onTapDetails,
    required this.onEnabled,
    required this.onDismiss,
  }) : super(key: key);

  final BiometricAvailability availability;
  final VoidCallback onTapDetails;
  final VoidCallback onEnabled;
  final VoidCallback onDismiss;

  @override
  State<BiometricReminderBanner> createState() =>
      _BiometricReminderBannerState();
}

class _BiometricReminderBannerState extends State<BiometricReminderBanner> {
  bool _isEnabling = false;

  Future<void> _handleEnableTap() async {
    if (_isEnabling) return;
    detectOnTap();
    HapticFeedback.lightImpact();

    setState(() {
      _isEnabling = true;
    });

    try {
      final label = widget.availability.label;
      final result = await BiometricService.instance.enableBiometricUnlock(
        reason: 'Verify your $label to enable quick vault unlock',
        source: 'home_banner',
      );
      detectOnTap();
      if (!mounted) return;

      if (result.isSuccess) {
        widget.onEnabled();
        CodeLockToast(
          context,
          text: '$label unlock enabled successfully',
        );
        return;
      }

      final message = BiometricService.errorMessageFor(result.status);
      if (message != null) {
        CodeLockToast(context, text: message);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isEnabling = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = CodeLockColor.accentVibrant;
    final onAccent = ThemeController.instance.onAccentColor;
    final label = widget.availability.label;
    final icon = widget.availability.icon;

    return Container(
      key: const Key('home_biometric_reminder_banner'),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            accent.withValues(alpha: CodeLockColor.isDark ? 0.14 : 0.10),
            CodeLockColor.accentSecondary
                .withValues(alpha: CodeLockColor.isDark ? 0.08 : 0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: accent.withValues(alpha: 0.34),
          width: 1.15,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: _isEnabling ? null : widget.onTapDetails,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.32),
                    ),
                  ),
                  child: Icon(icon, size: 20, color: accent),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$label Unlock is Off',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: CodeLockColor.white,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Unlock your vault in 1 tap',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: CodeLockColor.infoText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    key: const Key('home_biometric_banner_enable_btn'),
                    onTap: _isEnabling ? null : _handleEnableTap,
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 7),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            CodeLockColor.accentGradientStart,
                            CodeLockColor.accentGradientEnd,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: _isEnabling
                          ? SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: onAccent,
                              ),
                            )
                          : Text(
                              'Enable',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: onAccent,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  key: const Key('home_biometric_banner_dismiss_btn'),
                  onPressed: _isEnabling ? null : widget.onDismiss,
                  tooltip: 'Dismiss',
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 30,
                  ),
                  padding: EdgeInsets.zero,
                  iconSize: 17,
                  color: CodeLockColor.gray,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
