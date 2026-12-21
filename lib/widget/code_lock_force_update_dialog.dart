import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../custom/colors/code_lock_color.dart';
import '../services/analytics_service.dart';
import '../services/update_service.dart';

/// A sleek, security-themed Update Dialog for Code Lock.
/// Supports both:
///   1. Mandatory (Force) Update: Non-dismissible, blocks access until updated.
///   2. Flexible (Optional) Update: Dismissible with "Later" and "Update Now".
class CodeLockForceUpdateDialog extends StatelessWidget {
  final AppUpdateDetails details;

  const CodeLockForceUpdateDialog({
    Key? key,
    required this.details,
  }) : super(key: key);

  /// Displays the dialog.
  /// If [details.isMandatory] is true, the dialog cannot be dismissed.
  static Future<bool?> show(
    BuildContext context, {
    required AppUpdateDetails details,
  }) {
    // Log dialog shown in Analytics
    AnalyticsService.instance.logForceUpdateShown(
      currentVersion: details.currentVersion,
      minVersion: details.minVersion,
      latestVersion: details.latestVersion,
      isMandatory: details.isMandatory,
    );

    return showDialog<bool>(
      context: context,
      barrierDismissible: !details.isMandatory,
      barrierColor: Colors.black.withValues(alpha: 0.75),
      builder: (_) => CodeLockForceUpdateDialog(details: details),
    );
  }

  void _onUpdatePressed(BuildContext context) {
    AnalyticsService.instance.logForceUpdateClicked(
      currentVersion: details.currentVersion,
      latestVersion: details.latestVersion,
      isMandatory: details.isMandatory,
      storeUrl: details.storeUrl,
    );

    UpdateService.instance.launchStoreUrl(url: details.storeUrl);
  }

  void _onLaterPressed(BuildContext context) {
    AnalyticsService.instance.logForceUpdateDismissed(
      currentVersion: details.currentVersion,
      latestVersion: details.latestVersion,
    );
    Get.back(result: false);
  }

  @override
  Widget build(BuildContext context) {
    final isMandatory = details.isMandatory;

    return PopScope(
      canPop: !isMandatory,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: CodeLockColor.isDark ? const Color(0xFF131B2E) : Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: isMandatory
                      ? CodeLockColor.accentAmber.withValues(alpha: 0.5)
                      : CodeLockColor.glassBorder,
                  width: 1.4,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25),
                    blurRadius: 30,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Top Animated/Glow Icon Badge
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        colors: isMandatory
                            ? [
                                CodeLockColor.accentAmber.withValues(alpha: 0.2),
                                CodeLockColor.accentRose.withValues(alpha: 0.15),
                              ]
                            : [
                                CodeLockColor.accentGradientStart.withValues(alpha: 0.25),
                                CodeLockColor.accentGradientEnd.withValues(alpha: 0.15),
                              ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: isMandatory
                            ? CodeLockColor.accentAmber.withValues(alpha: 0.4)
                            : CodeLockColor.accentVibrant.withValues(alpha: 0.35),
                        width: 1.5,
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        isMandatory
                            ? Icons.security_update_warning_rounded
                            : Icons.system_update_rounded,
                        size: 38,
                        color: isMandatory
                            ? CodeLockColor.accentAmber
                            : CodeLockColor.accentVibrant,
                      ),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // Title
                  Text(
                    details.title.isNotEmpty
                        ? details.title
                        : (isMandatory ? "Critical Update Required" : "New Update Available"),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: CodeLockColor.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.3,
                    ),
                  ),

                  const SizedBox(height: 10),

                  // Version Tag Pill
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: CodeLockColor.isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: CodeLockColor.glassBorder,
                        width: 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          "v${details.currentVersion}",
                          style: TextStyle(
                            color: CodeLockColor.infoText,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: CodeLockColor.accentVibrant,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "v${details.latestVersion}",
                          style: TextStyle(
                            color: CodeLockColor.accentVibrant,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Description Message
                  Text(
                    details.message,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: CodeLockColor.infoText,
                      fontSize: 14,
                      height: 1.45,
                    ),
                  ),

                  // Release Notes Bullet Points (if available)
                  if (details.releaseNotes.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: CodeLockColor.isDark
                            ? const Color(0xFF1B2438)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: CodeLockColor.glassBorder,
                          width: 1,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                                color: CodeLockColor.accentVibrant,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                "What's New:",
                                style: TextStyle(
                                  color: CodeLockColor.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          ...details.releaseNotes.map(
                            (note) => Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4, right: 6),
                                    child: Container(
                                      width: 5,
                                      height: 5,
                                      decoration: BoxDecoration(
                                        color: CodeLockColor.accentVibrant,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: Text(
                                      note,
                                      style: TextStyle(
                                        color: CodeLockColor.infoText,
                                        fontSize: 12,
                                        height: 1.35,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),

                  // Primary "Update Now" Action Button
                  GestureDetector(
                    onTap: () => _onUpdatePressed(context),
                    child: Container(
                      width: double.infinity,
                      height: 50,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            CodeLockColor.accentGradientStart,
                            CodeLockColor.accentGradientEnd,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: CodeLockColor.accentVibrant.withValues(alpha: 0.35),
                            blurRadius: 14,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.system_update_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Text(
                            "Update Now",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Optional "Maybe Later" Button for flexible updates
                  if (!isMandatory) ...[
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => _onLaterPressed(context),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                      ),
                      child: Text(
                        "Maybe Later",
                        style: TextStyle(
                          color: CodeLockColor.infoText,
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(height: 14),
                    Text(
                      "This update is required to keep your vault secure.",
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: CodeLockColor.gray,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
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
