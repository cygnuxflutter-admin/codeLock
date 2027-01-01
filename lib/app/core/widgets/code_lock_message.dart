import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter_styled_toast/flutter_styled_toast.dart';

/// A short message at the bottom of the page.
SnackBar snackBar({required BuildContext context, required String msg}) {
  return SnackBar(
    behavior: SnackBarBehavior.floating,
    backgroundColor: Colors.transparent,
    elevation: 0,
    padding: EdgeInsets.zero,
    margin: const EdgeInsets.fromLTRB(16, 5, 16, 10),
    content: _MessageCard(msg),
  );
}

/// The same message above everything, also on a page without a [Scaffold] and
/// over an open sheet.
void showCodeLockToast(BuildContext context, {required String text}) {
  showToastWidget(
    SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: _MessageCard(text),
      ),
    ),
    context: context,
    animation: StyledToastAnimation.slideFromBottomFade,
    reverseAnimation: StyledToastAnimation.slideToBottomFade,
    position: StyledToastPosition.bottom,
    animDuration: const Duration(milliseconds: 300),
    duration: const Duration(seconds: 3),
    curve: Curves.easeOutBack,
    reverseCurve: Curves.easeInCirc,
  );
}

/// Red for a problem, green for something done, and the theme color otherwise.
/// Which one it is follows from the words.
class _MessageCard extends StatelessWidget {
  const _MessageCard(this.text, {Key? key}) : super(key: key);

  final String text;

  static const _problem = [
    'wrong', 'incorrect', 'error', 'not match', 'fail', 'plz enter', //
    'please enter',
  ];
  static const _done = ['success', 'save'];

  @override
  Widget build(BuildContext context) {
    final lower = text.toLowerCase();
    final isProblem = _problem.any(lower.contains);
    final isDone = !isProblem && _done.any(lower.contains);
    final accent = isProblem
        ? const Color(0xFFFF4D4F)
        : isDone
            ? const Color(0xFF10B981)
            : CodeLockColor.accentVibrant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: CodeLockColor.isDark ? const Color(0xFF1A233A) : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withValues(alpha: 0.5), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isProblem
                ? Icons.error_outline_rounded
                : isDone
                    ? Icons.check_circle_outline_rounded
                    : Icons.info_outline_rounded,
            color: accent,
            size: 24,
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                color: CodeLockColor.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
