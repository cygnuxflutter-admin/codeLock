import 'dart:convert';

import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/ads/app_open_manager.dart';
import 'package:code_lock/app/data/services/config/config_server.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Firebase implements FirebaseRemoteConfig {
  _Firebase(this.values, {this.isOffline = false});
  final Map<String, String> values;
  final bool isOffline;

  @override
  Future<void> setDefaults(Map<String, dynamic> defaultParameters) async {}
  @override
  Future<void> setConfigSettings(RemoteConfigSettings settings) async {}
  @override
  Future<bool> fetchAndActivate() async =>
      isOffline ? throw Exception('offline') : true;
  @override
  String getString(String key) => values[key] ?? '';
  @override
  bool getBool(String key) => values[key] == 'true';
  @override
  int getInt(String key) => int.tryParse(values[key] ?? '') ?? 0;
  @override
  Map<String, RemoteConfigValue> getAll() => {};
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// What the admin panel publishes, with [changes] laid over it.
String published([Map<String, dynamic> changes = const {}]) => jsonEncode({
      'version': 3,
      'config': {
        'is_ads_enabled_android': true,
        'is_ads_enabled_ios': true,
        'is_banner_enabled': true,
        'interstitial_daily_cap_regular': 3,
        'screen_ads_config': {
          'screens': {
            'theme_screen': {
              'banner': {'show': true}
            }
          }
        },
        'paid_overrides': {},
        'force_update_config': {'latest_version': '2.0.0', 'update_title': '₹ નવું'},
        ...changes,
      },
    });

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final config = RemoteConfigService.instance;

  // Firebase says the opposite of the panel wherever both have a value.
  final firebaseValues = {
    'code_lock_config': jsonEncode({
      'is_ads_enabled_android': true,
      'is_ads_enabled_ios': true,
      'is_banner_enabled': false,
      'interstitial_daily_cap_regular': 9,
      'splash_timeout_seconds': 7,
      'force_update_config': {'latest_version': '9.0.0'},
    }),
  };

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    AdConsentService.instance.canRequestAds.value = true;
    config.mockRemoteConfig = _Firebase(firebaseValues);
  });

  tearDown(() {
    ConfigServer.clientForTesting = null;
    config.clearFallbackForTesting();
    config.mockRemoteConfig = null;
  });

  Future<void> openApp(Future<http.Response> Function(http.Request) answer) {
    config.clearFallbackForTesting();
    ConfigServer.clientForTesting = MockClient(answer);
    return config.init();
  }

  Future<http.Response> ok(String body) async => http.Response.bytes(
      utf8.encode(body), 200,
      headers: {'content-type': 'application/json'});

  test('the admin panel wins over Firebase, which fills the gaps', () async {
    Uri? asked;
    await openApp((request) {
      asked = request.url;
      return ok(published());
    });
    expect(asked!.path, '/v1/config');
    expect(asked!.hasQuery, isFalse);
    expect(config.isBannerEnabled, isTrue);
    expect(config.isScreenAdEnabled('theme_screen', 'banner'), isTrue);
    expect(config.interstitialCapRegular, 3);
    expect(config.latestVersion, '2.0.0');
    expect(config.updateTitle, '₹ નવું');
    expect(config.splashTimeoutSeconds, 7);
  });

  test('a published change reaches the app at the next start', () async {
    await openApp((_) => ok(published()));
    expect(config.isBannerEnabled, isTrue);
    await openApp((_) => ok(published({'is_banner_enabled': false})));
    expect(config.isBannerEnabled, isFalse);
    await openApp((_) => ok(published({'is_ads_enabled_android': false,
        'is_ads_enabled_ios': false})));
    expect(config.isAdsEnabled, isFalse);
  });

  test('without the server the last settings stay in use', () async {
    await openApp((_) => ok(published({'interstitial_daily_cap_regular': 1})));
    config.mockRemoteConfig = _Firebase(firebaseValues, isOffline: true);
    await openApp((_) => throw http.ClientException('offline'));
    expect(config.interstitialCapRegular, 1);
    expect(config.isBannerEnabled, isTrue);
  });

  test('Firebase is used when the server never gave settings', () async {
    final bad = <Future<http.Response> Function()>[
      () async => throw http.ClientException('offline'),
      () async => http.Response('{"error":"down"}', 503),
      () => ok('<html>Sign in to this Wi-Fi</html>'),
      () => ok('{"config":{}}'),
      () => ok('[]'),
    ];
    for (final answer in bad) {
      await openApp((_) => answer());
      expect(config.isInitialized, isTrue);
      expect(config.isBannerEnabled, isFalse);
      expect(config.interstitialCapRegular, 9);
      expect(ConfigServer.saved, isEmpty);
    }
  });

  test('live ad units come from the panel, test ones never do', () async {
    AdUnitValidator.releaseModeOverrideForTesting = true;
    addTearDown(() => AdUnitValidator.releaseModeOverrideForTesting = null);
    String unit(int n) => 'ca-app-pub-1234567890123456/${1000000000 + n}';
    Map<String, String> units(String banner, String appOpen) => {
          for (final platform in ['android', 'ios']) ...{
            '${platform}_banner_id': banner,
            '${platform}_app_open_id': appOpen,
          }
        };
    config.mockRemoteConfig = _Firebase({
      ...units(unit(1), unit(2)),
      'foreground_app_open': jsonEncode({'app_open_ad': unit(3)}),
    });

    await openApp((_) => ok(published(units(unit(4), unit(5)))));
    expect(config.bannerAdUnitId, unit(4));
    expect(AppOpenManager.instance.effectiveAdUnitId, unit(5));

    await openApp((_) => ok(published(units(
        RemoteConfigService.testAndroidBanner,
        RemoteConfigService.testAndroidAppOpen))));
    expect(config.bannerAdUnitId, unit(1));
    expect(AppOpenManager.instance.effectiveAdUnitId, unit(3));
  });

  test('only a safe address is used', () {
    Uri? uri(String address, {bool isDebug = false}) =>
        ConfigServer.configUri(address, isDebug: isDebug);
    expect(uri('https://api.example.com/').toString(),
        'https://api.example.com/v1/config');
    expect(uri('http://api.example.com'), isNull);
    expect(uri(''), isNull);
    expect(uri('http://127.0.0.1:4100', isDebug: true).toString(),
        'http://127.0.0.1:4100/v1/config');
  });
}
