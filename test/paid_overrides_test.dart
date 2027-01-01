import 'dart:convert';
import 'dart:io';

import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/ads/app_open_manager.dart';
import 'package:code_lock/app/data/services/ads/install_source.dart';
import 'package:code_lock/app/data/services/security/native_security.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ZeroConfig implements FirebaseRemoteConfig {
  @override
  String getString(String key) => '0';

  @override
  int getInt(String key) => 0;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final config = RemoteConfigService.instance;
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  const channel = MethodChannel('com.neev.codelock/security');

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    AdConsentService.instance.canRequestAds.value = true;
  });

  tearDown(() {
    config.clearFallbackForTesting();
    NativeSecurity.isAvailable = false;
    messenger.setMockMethodCallHandler(channel, null);
  });

  void use(Map<String, Object> values) =>
      config.setFallbackJsonForTesting(jsonEncode(values));

  test('only users from a campaign count as paid', () {
    for (final referrer in [
      'gclid=Cj0KCQ&utm_source=google',
      'gad_source=2&gbraid=0AAA',
      'utm_source=google&utm_medium=cpc&utm_campaign=x',
      'utm_source=apps.facebook.com&utm_campaign=fb4a',
      'utm_medium=Paid_Social&utm_source=tiktok',
      'utm_source%3Dx=1&utm_medium=CPI',
    ]) {
      expect(InstallSource.isPaidReferrer(referrer), isTrue, reason: referrer);
    }
    for (final referrer in [
      '',
      'utm_source=google-play&utm_medium=organic',
      'utm_source=(not%20set)&utm_medium=(not%20set)',
      'utm_source=whatsapp&utm_medium=share',
      'utm_source=blog&utm_medium=email&gclid=',
      'broken=%zz',
    ]) {
      expect(InstallSource.isPaidReferrer(referrer), isFalse, reason: referrer);
    }
  });

  test('asks Play until it answers, then never again', () async {
    NativeSecurity.isAvailable = true;
    int calls = 0;
    String? answer;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'installReferrer');
      calls++;
      return answer;
    });
    expect(await InstallSource.load(), '');
    expect(InstallSource.isPaid, isFalse);
    answer = 'gclid=1';
    expect(await InstallSource.load(), InstallSource.paid);
    answer = '';
    expect(await InstallSource.load(), InstallSource.paid);
    expect(calls, 2);
    expect(InstallSource.isPaid, isTrue);
  });

  test('overrides change only what they name, and only for paid users',
      () async {
    use({
      'interstitial_daily_cap_regular': 3,
      'interstitial_min_interval_seconds': 180,
      'is_banner_enabled': true,
      'force_update_config': {'min_required_version': '1.0.0'},
      'paid_overrides': {
        'interstitial_daily_cap_new': 1,
        'interstitial_daily_cap_regular': 5,
        'interstitial_breaks': 1,
        'is_banner_enabled': false,
        'force_update_config': {'min_required_version': '9.0.0'},
        'app_open_min_interval_minutes': 'soon',
        'screens': {
          'theme_screen': {
            'interstitial': {'show': true}
          },
          'information_screen': {
            'native': {'interval_count': 8}
          },
          'master_password_screen': {
            'banner': {'show': true}
          },
        },
      },
    });

    void expectNormal() {
      expect(config.interstitialCapNew, 0);
      expect(config.interstitialCapRegular, 3);
      expect(config.isBannerEnabled, isTrue);
      expect(config.isScreenAdEnabled('theme_screen', 'interstitial'), isFalse);
      expect(config.getScreenNativeInterval('information_screen'), 6);
    }

    expectNormal();
    await LocalData.setInstallSource(InstallSource.organic);
    expectNormal();

    await LocalData.setInstallSource(InstallSource.paid);
    expect(config.interstitialCapNew, 1);
    expect(config.interstitialCapRegular, 5);
    expect(config.isBannerEnabled, isFalse);
    expect(config.isScreenAdEnabled('theme_screen', 'interstitial'), isTrue);
    expect(config.getScreenNativeInterval('information_screen'), 8);
    // Not named, so as for everyone.
    expect(config.interstitialMinIntervalSeconds, 180);
    expect(config.interstitialCapLearning, 2);
    expect(config.isScreenAdEnabled('information_screen', 'native'), isTrue);
    expect(config.isScreenAdEnabled('theme_screen', 'rewarded'), isTrue);
    // The limits of the app hold, and a wrong value is ignored.
    expect(config.interstitialBreaks, 2);
    expect(config.appOpenMinIntervalMinutes, 120);
    expect(
        config.isScreenAdEnabled('master_password_screen', 'banner'), isFalse);
    expect(config.minRequiredVersion, '1.0.0');
  });

  test('a paid user can have ad units of their own', () async {
    AdUnitValidator.releaseModeOverrideForTesting = true;
    addTearDown(() => AdUnitValidator.releaseModeOverrideForTesting = null);
    const normal = 'ca-app-pub-1111111111111111/1111111111';
    const paid = 'ca-app-pub-1111111111111111/2222222222';
    use({
      'android_banner_id': normal,
      'android_native_id': normal,
      'paid_overrides': {
        'android_banner_id': paid,
        'android_native_id': 'wrong',
      },
    });
    expect(config.bannerAdUnitId, normal);
    await LocalData.setInstallSource(InstallSource.paid);
    expect(config.bannerAdUnitId, paid);
    expect(config.nativeAdUnitId, normal);

    // This one is normally read from foreground_app_open first.
    use({
      'foreground_app_open': {'app_open_ad': normal},
      'paid_overrides': {'android_app_open_id': paid},
    });
    expect(AppOpenManager.instance.effectiveAdUnitId, paid);
    await LocalData.setInstallSource(InstallSource.organic);
    expect(AppOpenManager.instance.effectiveAdUnitId, normal);
  });

  test('0 set in Firebase itself turns the splash ad off', () {
    config.mockRemoteConfig = _ZeroConfig();
    addTearDown(() => config.mockRemoteConfig = null);
    expect(config.splashScreenAdsManage, 0);
  });

  test('broken or empty overrides leave the normal values', () async {
    await LocalData.setInstallSource(InstallSource.paid);
    for (final overrides in ['{}', '', '{broken', '[1]', '{"screens":3}']) {
      use({
        'interstitial_daily_cap_regular': 3,
        'paid_overrides': overrides,
      });
      expect(config.interstitialCapRegular, 3, reason: overrides);
      expect(config.isScreenAdEnabled('information_screen', 'interstitial'),
          isTrue);
    }
    config.setFallbackJsonForTesting(
        File('firebase_remote_config_template.json').readAsStringSync());
    expect(config.interstitialCapNew, 0);
    expect(config.interstitialCapRegular, 3);
  });
}
