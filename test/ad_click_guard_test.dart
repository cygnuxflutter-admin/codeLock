import 'dart:convert';

import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_click_guard.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final guard = AdClickGuard.instance;
  final config = RemoteConfigService.instance;
  var time = DateTime(2027, 1, 1, 12);

  void publish([Map<String, dynamic>? protection]) =>
      config.setFallbackJsonForTesting(jsonEncode({
        'is_ads_enabled_android': true,
        for (final type in ['banner', 'native', 'interstitial', 'app_open', 'rewarded'])
          'is_${type}_enabled': true,
        if (protection != null) 'ad_click_protection': protection,
      }));

  Map<String, dynamic> protection({
    bool isOn = true,
    bool stopsAll = false,
    int hours = 24,
    int totalHour = 50,
    int totalDay = 100,
    Map<String, dynamic> banner = const {
      'enabled': true,
      'max_clicks_per_hour': 2,
      'max_clicks_per_day': 4,
    },
  }) =>
      {
        'enabled': isOn,
        'block_duration_hours': hours,
        'block_all_ads_on_any_limit': stopsAll,
        'global_max_clicks_per_hour': totalHour,
        'global_max_clicks_per_day': totalDay,
        'formats': {'banner': banner},
      };

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    AdConsentService.instance.canRequestAds.value = true;
    time = DateTime(2027, 1, 1, 12);
    guard.resetForTesting();
    guard.now = () => time;
    publish(protection());
  });
  tearDown(() {
    guard.resetForTesting();
    config.clearFallbackForTesting();
    AnalyticsService.onEventForTesting = null;
  });

  test('the second banner click in an hour stops banners only', () async {
    final events = <String>[];
    AnalyticsService.onEventForTesting = events.add;
    var told = 0;
    void listen() => told++;
    guard.addListener(listen);
    addTearDown(() => guard.removeListener(listen));

    await guard.recordClick('banner');
    expect(config.isScreenAdEnabled('safety_tools_screen', 'banner'), isTrue);
    expect(told, 0);
    await guard.recordClick('banner');
    expect(config.isBannerEnabled, isFalse);
    expect(config.isScreenAdEnabled('safety_tools_screen', 'banner'), isFalse);
    expect(config.isNativeEnabled, isTrue);
    expect(told, 1);
    expect(events, ['ad_click_limit_reached']);
  });

  test('ads come back after the time in the panel', () async {
    await guard.recordClick('banner');
    await guard.recordClick('banner');
    time = time.add(const Duration(hours: 23, minutes: 59));
    expect(config.isBannerEnabled, isFalse);
    time = time.add(const Duration(minutes: 2));
    expect(config.isBannerEnabled, isTrue);
    // The old clicks are forgotten too.
    await guard.recordClick('banner');
    expect(config.isBannerEnabled, isTrue);
  });

  test('slow clicks reach the limit of a day', () async {
    for (var i = 0; i < 3; i++) {
      await guard.recordClick('banner');
      time = time.add(const Duration(hours: 2));
    }
    expect(config.isBannerEnabled, isTrue);
    await guard.recordClick('banner');
    expect(config.isBannerEnabled, isFalse);
  });

  test('clicks on different ads together stop everything', () async {
    publish(protection(totalHour: 3));
    await guard.recordClick('banner');
    await guard.recordClick('native');
    expect(config.isNativeEnabled, isTrue);
    await guard.recordClick('rewarded');
    for (final isOn in [
      config.isBannerEnabled,
      config.isNativeEnabled,
      config.isInterstitialEnabled,
      config.isAppOpenEnabled,
      config.isRewardedEnabled,
    ]) {
      expect(isOn, isFalse);
    }
  });

  test('one type can stop all ads', () async {
    publish(protection(stopsAll: true));
    await guard.recordClick('banner');
    await guard.recordClick('banner');
    expect(config.isInterstitialEnabled, isFalse);
  });

  test('switched off in the panel, ads return at once and nothing is counted',
      () async {
    await guard.recordClick('banner');
    await guard.recordClick('banner');
    expect(config.isBannerEnabled, isFalse);
    publish(protection(isOn: false));
    expect(config.isBannerEnabled, isTrue);
    for (var i = 0; i < 9; i++) {
      await guard.recordClick('native');
    }
    publish(protection(totalHour: 9));
    expect(config.isNativeEnabled, isTrue);
  });

  test('a type without its own limit only counts in the total', () async {
    publish(protection(banner: {'enabled': false}));
    for (var i = 0; i < 9; i++) {
      await guard.recordClick('banner');
    }
    expect(config.isBannerEnabled, isTrue);
  });

  test('a stop is still there after a restart, and with a clock set back',
      () async {
    await guard.recordClick('banner');
    await guard.recordClick('banner');
    guard.resetForTesting();
    guard.now = () => time;
    await LocalData.init();
    expect(config.isBannerEnabled, isFalse);
    time = time.subtract(const Duration(hours: 5));
    expect(config.isBannerEnabled, isFalse);
  });

  test('without numbers from the panel the app uses its own', () async {
    publish();
    await guard.recordClick('app_open');
    expect(config.isAppOpenEnabled, isTrue);
    await guard.recordClick('app_open');
    expect(config.isAppOpenEnabled, isFalse);
    expect(config.isBannerEnabled, isTrue);
  });

  test('broken saved clicks or numbers do not stop the app', () async {
    await LocalData.setText(SharedKey.adClicks, '{"clicks":5,"stopped":[1]}');
    publish({'enabled': 'true', 'global_max_clicks_per_hour': 0, 'formats': 7});
    expect(config.isBannerEnabled, isTrue);
    await guard.recordClick('banner');
    expect(config.isBannerEnabled, isTrue);
    await guard.recordClick('banner');
    expect(config.isBannerEnabled, isFalse);
  });
}
