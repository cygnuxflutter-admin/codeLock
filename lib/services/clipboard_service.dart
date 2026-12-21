import 'dart:async';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ClipboardService {
  ClipboardService._internal();
  static final ClipboardService instance = ClipboardService._internal();

  Timer? _clearTimer;
  String? _lastCopiedText;

  Future<void> copyWithAutoClear(
    BuildContext context, {
    required String text,
    String label = 'Item',
  }) async {
    if (text.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: text));
    _lastCopiedText = text;

    HapticFeedback.lightImpact();

    final int seconds = LocalData.getAutoClearSec;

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

    _clearTimer?.cancel();
    _clearTimer = Timer(Duration(seconds: seconds), () async {
      try {
        final currentData = await Clipboard.getData(Clipboard.kTextPlain);
        if (currentData != null && currentData.text == _lastCopiedText) {
          await Clipboard.setData(const ClipboardData(text: ''));
        }
      } catch (_) {}
    });
  }
}
