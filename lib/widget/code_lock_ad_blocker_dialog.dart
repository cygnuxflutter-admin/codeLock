import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/services/network_security_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CodeLockAdBlockerDialog extends StatefulWidget {
  const CodeLockAdBlockerDialog({Key? key}) : super(key: key);

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (_) => const CodeLockAdBlockerDialog(),
    );
  }

  @override
  State<CodeLockAdBlockerDialog> createState() =>
      _CodeLockAdBlockerDialogState();
}

class _CodeLockAdBlockerDialogState extends State<CodeLockAdBlockerDialog> {
  bool _isChecking = false;
  String? _errorMessage;

  Future<void> _handleRetry() async {
    setState(() {
      _isChecking = true;
      _errorMessage = null;
    });

    final isBlocked = await NetworkSecurityService.isAdBlockerActive();

    if (!mounted) return;

    if (!isBlocked) {
      Get.back(result: true);
    } else {
      setState(() {
        _isChecking = false;
        _errorMessage =
            "Ad blocker is still detected. Please check your Private DNS or Ad-Block app.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: CodeLockColor.glassBorder,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.15),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon Header with Soft Glow
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: CodeLockColor.accentRose.withValues(alpha: 0.12),
                  border: Border.all(
                    color: CodeLockColor.accentRose.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.block_rounded,
                    size: 36,
                    color: CodeLockColor.accentRose,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Title
              const Text(
                "Ad Blocker Detected",
                style: TextStyle(
                  color: Color(0xFF0F172A),
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 10),

              // Description
              const Text(
                "We noticed an active ad blocker or private DNS on your device. Please disable it to support the app and continue.",
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 16),

              // Quick Help Instructions Box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: const Color(0xFFE2E8F0),
                    width: 1,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.help_outline_rounded,
                            size: 15, color: CodeLockColor.accentAmber),
                        const SizedBox(width: 6),
                        const Text(
                          "How to disable:",
                          style: TextStyle(
                            color: Color(0xFF0F172A),
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      "• Go to Settings > Network & Internet > Private DNS and set it to Automatic or Off.\n• Turn off AdGuard, Blokada, NextDNS, or any ad-blocking VPN.",
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 14),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: CodeLockColor.accentRose.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: CodeLockColor.accentRose.withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline_rounded,
                          size: 16, color: CodeLockColor.accentRose),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(
                            color: CodeLockColor.accentRose,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 22),

              // Retry Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isChecking ? null : _handleRetry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CodeLockColor.accentVibrant,
                    // Keep accent fill when disabled so the white spinner stays legible.
                    disabledBackgroundColor:
                        CodeLockColor.accentVibrant.withValues(alpha: 0.85),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isChecking
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.5,
                            color: Colors.white,
                          ),
                        )
                      : const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.refresh_rounded,
                                size: 20, color: Colors.white),
                            SizedBox(width: 8),
                            Text(
                              "I've Disabled It • Retry",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.4,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
