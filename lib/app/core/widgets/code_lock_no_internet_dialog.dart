import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/security/network_security_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CodeLockNoInternetDialog extends StatefulWidget {
  const CodeLockNoInternetDialog({Key? key}) : super(key: key);

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.7),
      builder: (_) => const CodeLockNoInternetDialog(),
    );
  }

  @override
  State<CodeLockNoInternetDialog> createState() =>
      _CodeLockNoInternetDialogState();
}

class _CodeLockNoInternetDialogState extends State<CodeLockNoInternetDialog> {
  bool _isChecking = false;
  String? _errorMessage;

  Future<void> _handleRetry() async {
    setState(() {
      _isChecking = true;
      _errorMessage = null;
    });

    final hasInternet = await NetworkSecurityService.isInternetConnected();

    if (!mounted) return;

    if (hasInternet) {
      Get.back(result: true);
    } else {
      setState(() {
        _isChecking = false;
        _errorMessage = "Still no internet. Please check Wi-Fi or Mobile Data.";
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
                  color: CodeLockColor.accentAmber.withValues(alpha: 0.14),
                  border: Border.all(
                    color: CodeLockColor.accentAmber.withValues(alpha: 0.35),
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Icon(
                    Icons.wifi_off_rounded,
                    size: 36,
                    color: CodeLockColor.accentAmber,
                  ),
                ),
              ),

              const SizedBox(height: 20),

              // Title
              const Text(
                "No Internet Connection",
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
                "CodeLock requires an active internet connection to safely initialize and verify your vault. Please connect to Wi-Fi or mobile data.",
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
                textAlign: TextAlign.center,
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
                      Icon(Icons.info_outline_rounded,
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

              const SizedBox(height: 24),

              // Retry Button
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isChecking ? null : _handleRetry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: CodeLockColor.accentGradientEnd,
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
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  "Retry Connection",
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.4,
                                  ),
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
      ),
    );
  }
}
