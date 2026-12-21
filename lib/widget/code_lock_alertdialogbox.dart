import 'dart:ui';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:flutter/material.dart';

CodeLockAlertDialogbox(
  BuildContext context, {
  required String titletext,
  required String text,
  required String first,
  required String second,
  required Function() NoOnPressed,
  required Function() YesOnPressed,
}) {
  final bool isDestructive = titletext.toLowerCase().contains("delete") ||
      titletext.toLowerCase().contains("reset") ||
      second.toLowerCase().contains("delete") ||
      second.toLowerCase().contains("reset");

  return showDialog(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withOpacity(0.65),
    builder: (context) => Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: CodeLockColor.isDark ? const Color(0xFF131B2E) : Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: CodeLockColor.glassBorder,
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Warning / Alert Header Icon
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: (isDestructive ? CodeLockColor.accentRose : CodeLockColor.accentVibrant)
                        .withOpacity(0.12),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: (isDestructive ? CodeLockColor.accentRose : CodeLockColor.accentVibrant)
                          .withOpacity(0.25),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    isDestructive ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                    size: 32,
                    color: isDestructive ? CodeLockColor.accentRose : CodeLockColor.accentVibrant,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  titletext,
                  style: TextStyle(
                    color: CodeLockColor.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  text,
                  style: TextStyle(
                    color: CodeLockColor.white.withOpacity(0.65),
                    fontSize: 14,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: NoOnPressed,
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: CodeLockColor.glassBorder,
                              width: 1,
                            ),
                          ),
                        ),
                        child: Text(
                          first,
                          style: TextStyle(
                            color: CodeLockColor.white.withOpacity(0.7),
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: YesOnPressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isDestructive
                              ? CodeLockColor.accentRose
                              : CodeLockColor.accentVibrant,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          second,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
