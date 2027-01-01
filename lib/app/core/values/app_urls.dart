import 'package:flutter/foundation.dart';

/// Every web address the app uses. To move the app to another server, change
/// [liveServer] and build again: nothing else has to change.
class AppUrls {
  AppUrls._();

  // ---------------------------------------------------------------- Base URL

  /// The live CodeLock server, for example 'https://api.example.com'. It must
  /// start with https. While it is empty, the released app asks no server and
  /// uses Firebase alone.
  static const String liveServer = '';

  /// The server on this computer, for a debug build. A phone on USB reaches it
  /// after `adb reverse tcp:4100 tcp:4100`.
  static const String localServer = 'http://127.0.0.1:4100';

  /// The server of this build. `--dart-define=CODELOCK_SERVER=https://...`
  /// takes another one for a single build.
  static const String baseUrl = String.fromEnvironment('CODELOCK_SERVER',
      defaultValue: kDebugMode ? localServer : liveServer);

  // ------------------------------------- APIs, added to the end of [baseUrl]

  /// GET: ads, limits, free and Premium modules, app update.
  static const String config = '/v1/config';

  /// POST: has a purchase checked with Google Play.
  static const String verifyPurchase = '/v1/purchases/verify';

  // ------------------------------------------- Pages outside, opened by a tap

  static const String _package = 'com.neev.codelock';

  static const String playStore =
      'https://play.google.com/store/apps/details?id=$_package';

  static String playStoreOf(String package) =>
      'https://play.google.com/store/apps/details?id=$package';

  static String manageSubscription(String productId) =>
      'https://play.google.com/store/account/subscriptions'
      '?sku=$productId&package=$_package';

  static const String googleAdData =
      'https://policies.google.com/technologies/partner-sites';

  static const String cyberCrime = 'https://cybercrime.gov.in';
}
