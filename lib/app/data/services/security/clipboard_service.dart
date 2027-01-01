import 'dart:async';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/security/native_security.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ClipboardService {
  ClipboardService._internal();
  static final ClipboardService instance = ClipboardService._internal();

  Timer? _clearTimer;

  Future<void> copyWithAutoClear(
    BuildContext context, {
    required String text,
    String label = 'Item',
  }) async {
    if (text.isEmpty) return;

    final int seconds = LocalData.getAutoClearSec;
    final isNative = await _native('copySecret', {
      'text': text,
      'seconds': seconds,
    });
    if (!isNative) await Clipboard.setData(ClipboardData(text: text));

    _clearTimer?.cancel();
    _clearTimer = Timer(Duration(seconds: seconds), () => _clear(text));

    HapticFeedback.lightImpact();
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: CodeLockColor.glassBg,
        elevation: 6,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: CodeLockColor.glassBorder, width: 1.2),
        ),
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        duration: const Duration(seconds: 3),
        content: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: CodeLockColor.accentVibrant.withOpacity(0.18),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.check_rounded,
                color: CodeLockColor.accentVibrant,
                size: 18,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "$label Copied!",
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: CodeLockColor.white,
                      fontSize: 14,
                    ),
                  ),
                  Text(
                    "Clipboard will clear in ${seconds}s for security",
                    style: TextStyle(
                      color: CodeLockColor.white.withOpacity(0.6),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Android does not let an app in the background read the clipboard, so
  /// there native code clears it without looking (SecretClipboard.kt).
  Future<void> _clear(String text) async {
    if (await _native('clearSecret')) return;
    try {
      final current = await Clipboard.getData(Clipboard.kTextPlain);
      if (current?.text == text) {
        await Clipboard.setData(const ClipboardData(text: ''));
      }
    } catch (_) {}
  }

  Future<bool> _native(String method, [Map<String, Object>? arguments]) async =>
      await NativeSecurity.call<bool>(method, arguments) ?? false;
}
