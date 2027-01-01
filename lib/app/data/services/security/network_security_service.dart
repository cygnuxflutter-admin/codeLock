import 'dart:io';
import 'package:flutter/material.dart';
import 'package:code_lock/app/core/widgets/code_lock_no_internet_dialog.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';

class NetworkSecurityService {
  NetworkSecurityService._internal();
  static final NetworkSecurityService instance = NetworkSecurityService._internal();

  bool _isChecking = false;

  /// Check whether the device has a working internet connection
  static Future<bool> isInternetConnected() async {
    try {
      final lookup1 = await InternetAddress.lookup('google.com')
          .timeout(const Duration(seconds: 4));
      if (lookup1.isNotEmpty && lookup1[0].rawAddress.isNotEmpty) {
        return true;
      }
    } catch (_) {}

    try {
      final lookup2 = await InternetAddress.lookup('cloudflare.com')
          .timeout(const Duration(seconds: 4));
      if (lookup2.isNotEmpty && lookup2[0].rawAddress.isNotEmpty) {
        return true;
      }
    } catch (_) {}

    return false;
  }

  /// Holds the app until there is internet, only when
  /// `require_internet_and_ads` is on. By default the vault opens offline.
  /// Ad blockers are handled by AdBlockGuard.
  Future<void> ensureConnection(BuildContext context) async {
    if (!RemoteConfigService.instance.requireInternetAndAds || _isChecking) {
      return;
    }
    _isChecking = true;
    try {
      while (!await isInternetConnected()) {
        if (!context.mounted) return;
        await CodeLockNoInternetDialog.show(context);
      }
    } finally {
      _isChecking = false;
    }
  }
}
