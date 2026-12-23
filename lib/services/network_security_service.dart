import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../widget/code_lock_no_internet_dialog.dart';
import '../widget/code_lock_ad_blocker_dialog.dart';
import 'remote_config_service.dart';

enum NetworkSecurityStatus {
  ok,
  noInternet,
  adBlockerDetected,
}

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

  /// Check whether an Ad Blocker or Private DNS is blocking Google AdMob domains
  static Future<bool> isAdBlockerActive() async {
    try {
      // 1. Confirm device actually has internet first
      final hasInternet = await isInternetConnected();
      if (!hasInternet) return false;

      // 2. Check primary ad domain resolution
      try {
        final adAddrs = await InternetAddress.lookup('googleads.g.doubleclick.net')
            .timeout(const Duration(seconds: 4));
        if (adAddrs.isEmpty) return true;
        for (var addr in adAddrs) {
          if (addr.address == '0.0.0.0' ||
              addr.address == '127.0.0.1' ||
              addr.address == '::' ||
              addr.isLoopback) {
            return true;
          }
        }
      } on SocketException {
        // DNS lookup failed for ad domain while internet is ON -> Ad Blocker active
        return true;
      } on TimeoutException {
        return true;
      }

      // 3. Check secondary ad domain resolution
      try {
        final adAddrs2 = await InternetAddress.lookup('pagead2.googlesyndication.com')
            .timeout(const Duration(seconds: 4));
        if (adAddrs2.isEmpty) return true;
        for (var addr in adAddrs2) {
          if (addr.address == '0.0.0.0' ||
              addr.address == '127.0.0.1' ||
              addr.address == '::' ||
              addr.isLoopback) {
            return true;
          }
        }
      } on SocketException {
        return true;
      } on TimeoutException {
        return true;
      }

      // 4. Quick HTTP request to Google Ads script
      try {
        final res = await http
            .get(Uri.parse('https://pagead2.googlesyndication.com/pagead/js/adsbygoogle.js'))
            .timeout(const Duration(seconds: 4));
        if (res.statusCode != 200 && res.statusCode != 301 && res.statusCode != 302) {
          // If returned an ad-blocker sinkhole page (e.g. 403 or custom HTML)
          if (res.body.contains("Blocked") || res.body.contains("AdGuard") || res.body.contains("Pi-hole")) {
            return true;
          }
        }
      } on SocketException {
        return true;
      } on TimeoutException {
        // Ignored if DNS succeeded
      } catch (_) {}

      return false;
    } catch (_) {
      return false;
    }
  }

  /// Evaluates network status
  static Future<NetworkSecurityStatus> checkStatus() async {
    final connected = await isInternetConnected();
    if (!connected) {
      return NetworkSecurityStatus.noInternet;
    }

    final adBlocked = await isAdBlockerActive();
    if (adBlocked) {
      return NetworkSecurityStatus.adBlockerDetected;
    }

    return NetworkSecurityStatus.ok;
  }

  /// Ensures user has active internet and no ad blocker before proceeding.
  /// Shows appropriate blocking dialog if any issue is detected.
  /// Returns `true` only when both conditions are satisfied.
  ///
  /// Only runs when `require_internet_and_ads` is on in Remote Config. By
  /// default the vault opens offline and no network checks are made.
  Future<bool> ensureConnectionAndNoAdBlocker(BuildContext context) async {
    if (!RemoteConfigService.instance.requireInternetAndAds) return true;
    if (_isChecking) return true;
    _isChecking = true;

    try {
      while (true) {
        final status = await checkStatus();

        if (status == NetworkSecurityStatus.ok) {
          _isChecking = false;
          return true;
        }

        if (!context.mounted) return true;

        if (status == NetworkSecurityStatus.noInternet) {
          final resolved = await CodeLockNoInternetDialog.show(context);
          if (resolved != true) {
            continue;
          }
        } else if (status == NetworkSecurityStatus.adBlockerDetected) {
          if (!context.mounted) return true;
          final resolved = await CodeLockAdBlockerDialog.show(context);
          if (resolved != true) {
            continue;
          }
        }
      }
    } finally {
      _isChecking = false;
    }
  }
}
