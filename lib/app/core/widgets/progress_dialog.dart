import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

/// A "please wait" window that closes only itself.
///
/// The lock screen can open on top while the work runs. Closing "the top
/// screen" then would remove the lock, so this removes its own route.
class ProgressDialog {
  final NavigatorState _navigator;
  final Route<void> _route;

  ProgressDialog._(this._navigator, this._route);

  static ProgressDialog show(NavigatorState navigator, String message) {
    final route = DialogRoute<void>(
      context: navigator.context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: CodeLockColor.cardGradientStart,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(color: CodeLockColor.accentVibrant),
                const SizedBox(height: 20),
                Text(
                  message,
                  style: TextStyle(
                    color: CodeLockColor.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    navigator.push(route);
    return ProgressDialog._(navigator, route);
  }

  void close() {
    if (_navigator.mounted && _route.isActive) _navigator.removeRoute(_route);
  }
}
