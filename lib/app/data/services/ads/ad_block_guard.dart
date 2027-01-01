import 'dart:async';
import 'dart:io';

import 'package:code_lock/app/modules/policy/policy_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/network_log.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:flutter/foundation.dart';

/// Finds out whether something on the phone stops Google's ads, such as an ad
/// blocker app or a private DNS. Runs only while the admin panel asks for it.
///
/// A wrong answer would lock somebody out of their own passwords. So it says
/// "blocked" only when every ad address is refused, another address works, and
/// both are still so a moment later. Without internet, or on a slow
/// connection, the app stays open.
class AdBlockGuard {
  AdBlockGuard._();
  static final AdBlockGuard instance = AdBlockGuard._();

  static const List<String> _adHosts = [
    'googleads.g.doubleclick.net',
    'pagead2.googlesyndication.com',
  ];
  static const String _otherHost = 'www.google.com';
  static const Duration _limit = Duration(seconds: 5);

  final ValueNotifier<bool> isBlocked = ValueNotifier(false);
  Future<void>? _running;

  @visibleForTesting
  static Future<bool> Function() detect = _detect;

  /// Looks again. Calls at the same time share one check.
  Future<void> check() => _running ??= _check().whenComplete(() {
        _running = null;
      });

  Future<void> _check() async {
    if (!RemoteConfigService.instance.isAdBlockerCheckOn ||
        !PolicyScreen.isAccepted) {
      isBlocked.value = false;
      return;
    }
    NetworkLog.record(NetworkUse.adBlocker);
    final found = await detect();
    // It may have been switched off, or Premium bought, in the meantime.
    isBlocked.value = found && RemoteConfigService.instance.isAdBlockerCheckOn;
    if (!found &&
        LocalData.getFlag(SharedKey.adBlockerNoticed) &&
        await areAdsReached()) {
      await LocalData.setFlag(SharedKey.adBlockerNoticed, false);
      _isReported = false;
      AnalyticsService.instance.logCustomEvent(name: 'ad_blocker_turned_off');
    }
  }

  bool _isReported = false;

  /// The user sees the notice. Counted once each time the app runs, as the
  /// notice also comes back after the lock screen.
  void noticeShown() {
    if (_isReported) return;
    _isReported = true;
    // Kept, because many turn the blocker off and start the app again.
    LocalData.setFlag(SharedKey.adBlockerNoticed, true);
    AnalyticsService.instance.logCustomEvent(name: 'ad_blocker_shown');
  }

  /// No internet is not the same as an ad blocker that was turned off.
  @visibleForTesting
  static Future<bool> Function() areAdsReached =
      () async => await _isRefused(_adHosts.first) == false;

  static Future<bool> _detect() async {
    if (!await _areAdsRefused()) return false;
    await Future.delayed(const Duration(seconds: 1));
    return _areAdsRefused();
  }

  static Future<bool> _areAdsRefused() async {
    final ads = await Future.wait(_adHosts.map(_isRefused));
    // After the ads, so that internet lost in between does not count.
    return ads.every((refused) => refused == true) &&
        await _isRefused(_otherHost) == false;
  }

  /// Null when it cannot be told.
  static Future<bool?> _isRefused(String host) async {
    try {
      final found = await InternetAddress.lookup(host).timeout(_limit);
      if (found.isEmpty || found.every(isDeadEnd)) return true;
      final socket = await SecureSocket.connect(host, 443, timeout: _limit);
      socket.destroy();
      return false;
    } on HandshakeException {
      return true;
    } on SocketException catch (error) {
      return isRefusal(error.osError?.errorCode);
    } catch (_) {
      return null;
    }
  }

  /// Blockers answer with an address that leads nowhere.
  @visibleForTesting
  static bool isDeadEnd(InternetAddress address) =>
      address.isLoopback || address.rawAddress.every((byte) => byte == 0);

  /// "No such name" (7 on Android, 8 on iPhone) and a connection refused or cut
  /// off (111 and 104, 61 and 54). Anything else can be a weak connection.
  @visibleForTesting
  static bool? isRefusal(int? code) =>
      const {7, 8, 111, 104, 61, 54}.contains(code) ? true : null;
}
