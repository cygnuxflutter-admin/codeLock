import 'dart:convert';
import 'dart:io';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/ad_unit_validator.dart';
import 'package:code_lock/services/app_open_manager.dart';
import 'package:code_lock/services/interstitial_ad_manager.dart';
import 'package:code_lock/services/remote_config_service.dart';
import 'package:code_lock/widget/code_lock_banner_ad.dart';
import 'package:code_lock/widget/code_lock_native_ad.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFirebaseRemoteConfig implements FirebaseRemoteConfig {
  Map<String, dynamic> defaults = {};
  Map<String, String> remoteStrings = {};
  bool shouldThrowOnFetch = false;

  @override
  Future<void> setDefaults(Map<String, dynamic> defaultParameters) async {
    defaults = Map<String, dynamic>.from(defaultParameters);
  }

  @override
  Future<void> setConfigSettings(RemoteConfigSettings remoteConfigSettings) async {}

  @override
  Future<bool> fetchAndActivate() async {
    if (shouldThrowOnFetch) {
      throw Exception('Simulated offline fetch error');
    }
    return true;
  }

  @override
  String getString(String key) {
    if (remoteStrings.containsKey(key)) {
      return remoteStrings[key]!;
    }
    final def = defaults[key];
    return def is String ? def : '';
  }

  @override
  bool getBool(String key) {
    final def = defaults[key];
    return def is bool ? def : true;
  }

  @override
  int getInt(String key) {
    final def = defaults[key];
    return def is int ? def : 0;
  }

  @override
  Map<String, RemoteConfigValue> getAll() => <String, RemoteConfigValue>{};

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Simulates an AdService supplying specific Ad Unit IDs (test or live) to widgets.
class _FakeConfigurableAdService extends GetxService implements AdService {
  final String injectedBannerId;
  final String injectedNativeId;
  final String injectedRewardedId;

  _FakeConfigurableAdService({
    required this.injectedBannerId,
    required this.injectedNativeId,
    required this.injectedRewardedId,
  });

  @override
  bool get isAdsEnabled => true;

  @override
  bool get isBannerEnabled => true;

  @override
  bool get isNativeEnabled => true;

  @override
  bool get isRewardedEnabled => true;

  @override
  bool isScreenAdEnabled(String? screenName, String adType) => true;

  @override
  String get bannerAdUnitId => injectedBannerId;

  @override
  String get nativeAdUnitId => injectedNativeId;

  @override
  String get rewardedAdUnitId => injectedRewardedId;

  @override
  int get bannerTouchGatingSeconds => 1;

  @override
  int get userTier => 1;

  @override
  bool get isNativeCircuitBreakerActive => false;

  @override
  void triggerNativeCircuitBreaker() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const adsChannelName = 'plugins.flutter.io/google_mobile_ads';
  final List<String> recordedAdMethodCalls = <String>[];

  setUp(() async {
    recordedAdMethodCalls.clear();
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    AdUnitValidator.releaseModeOverrideForTesting = null;
    AdUnitValidator.resetLoggedWarningsForTesting();
    RemoteConfigService.instance.mockRemoteConfig = null;
    RemoteConfigService.instance.clearFallbackForTesting();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
      adsChannelName,
      (ByteData? message) async {
        recordedAdMethodCalls.add('google_mobile_ads_message');
        return const StandardMethodCodec().encodeSuccessEnvelope(null);
      },
    );
  });

  tearDown(() async {
    AdUnitValidator.releaseModeOverrideForTesting = null;
    AdUnitValidator.resetLoggedWarningsForTesting();
    RemoteConfigService.instance.mockRemoteConfig = null;
    RemoteConfigService.instance.clearFallbackForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, null);
    await Get.deleteAll(force: true);
  });

  group('AdUnitValidator unit tests', () {
    test('detects all official Google sample/test ad unit IDs', () {
      const testIds = [
        RemoteConfigService.testAndroidBanner,
        RemoteConfigService.testIOSBanner,
        RemoteConfigService.testAndroidInterstitial,
        RemoteConfigService.testIOSInterstitial,
        RemoteConfigService.testAndroidAppOpen,
        RemoteConfigService.testIOSAppOpen,
        RemoteConfigService.testAndroidNative,
        RemoteConfigService.testIOSNative,
        RemoteConfigService.testAndroidRewarded,
        RemoteConfigService.testIOSRewarded,
        ' CA-APP-PUB-3940256099942544/6300978111 ',
        'ca-app-pub-3940256099942544~3347511713',
        'ca-app-pub-3940256099942544/9999999999',
      ];

      for (final id in testIds) {
        expect(AdUnitValidator.isTestAdUnitId(id), isTrue, reason: 'Failed for $id');
        expect(AdUnitValidator.isValidLiveAdUnitId(id), isFalse, reason: 'Live check failed for $id');
      }
    });

    test('validates live AdMob unit IDs and rejects malformed or App IDs', () {
      expect(
        AdUnitValidator.isValidLiveAdUnitId('ca-app-pub-7915560734124811/1234567890'),
        isTrue,
      );
      expect(
        AdUnitValidator.isValidLiveAdUnitId('  ca-app-pub-7915560734124811/9876543210  '),
        isTrue,
      );

      // App ID (~ instead of /) must be rejected as an Ad Unit ID
      expect(
        AdUnitValidator.isValidLiveAdUnitId('ca-app-pub-7915560734124811~4055084946'),
        isFalse,
      );

      // Placeholders, empty, all-zeros must be rejected
      expect(AdUnitValidator.isValidLiveAdUnitId(null), isFalse);
      expect(AdUnitValidator.isValidLiveAdUnitId(''), isFalse);
      expect(AdUnitValidator.isValidLiveAdUnitId('   '), isFalse);
      expect(AdUnitValidator.isValidLiveAdUnitId('YOUR_BANNER_ID'), isFalse);
      expect(AdUnitValidator.isValidLiveAdUnitId('ca-app-pub-xxxxxxxxxxxxxxxx/yyyyyyyyyy'), isFalse);
      expect(AdUnitValidator.isValidLiveAdUnitId('ca-app-pub-0000000000000000/1234567890'), isFalse);
      expect(AdUnitValidator.isValidLiveAdUnitId('ca-app-pub-7915560734124811/0000000000'), isFalse);
    });
  });

  group('Release build RemoteConfig & AppOpenManager ad validation', () {
    test('blocks test ad IDs in Remote Config and returns empty string in release mode', () {
      AdUnitValidator.releaseModeOverrideForTesting = true;
      final rc = RemoteConfigService.instance;

      rc.setFallbackJsonForTesting(jsonEncode({
        'parameters': {
          'android_banner_id': {'defaultValue': {'value': RemoteConfigService.testAndroidBanner}},
          'android_interstitial_id': {'defaultValue': {'value': RemoteConfigService.testAndroidInterstitial}},
          'android_app_open_id': {'defaultValue': {'value': RemoteConfigService.testAndroidAppOpen}},
          'android_native_id': {'defaultValue': {'value': RemoteConfigService.testAndroidNative}},
          'android_rewarded_id': {'defaultValue': {'value': RemoteConfigService.testAndroidRewarded}},
          'ios_banner_id': {'defaultValue': {'value': RemoteConfigService.testIOSBanner}},
          'ios_interstitial_id': {'defaultValue': {'value': RemoteConfigService.testIOSInterstitial}},
          'ios_app_open_id': {'defaultValue': {'value': RemoteConfigService.testIOSAppOpen}},
          'ios_native_id': {'defaultValue': {'value': RemoteConfigService.testIOSNative}},
          'ios_rewarded_id': {'defaultValue': {'value': RemoteConfigService.testIOSRewarded}},
          'foreground_app_open': {
            'defaultValue': {
              'value': jsonEncode({
                'enabled': true,
                'app_open_ad': RemoteConfigService.testAndroidAppOpen,
              }),
            },
          },
        },
      }));

      expect(rc.bannerAdUnitId, isEmpty);
      expect(rc.interstitialAdUnitId, isEmpty);
      expect(rc.appOpenAdUnitId, isEmpty);
      expect(rc.nativeAdUnitId, isEmpty);
      expect(rc.rewardedAdUnitId, isEmpty);
      expect(AppOpenManager.instance.effectiveAdUnitId, isEmpty);
    });

    test('never falls back to test IDs when Remote Config is empty or invalid in release mode', () {
      AdUnitValidator.releaseModeOverrideForTesting = true;
      final rc = RemoteConfigService.instance;

      rc.setFallbackJsonForTesting(jsonEncode({
        'parameters': {
          'android_banner_id': {'defaultValue': {'value': ''}},
          'android_interstitial_id': {'defaultValue': {'value': 'ca-app-pub-7915560734124811~4055084946'}},
          'android_app_open_id': {'defaultValue': {'value': 'placeholder'}},
          'android_native_id': {'defaultValue': {'value': ''}},
          'android_rewarded_id': {'defaultValue': {'value': 'null'}},
        },
      }));

      expect(rc.bannerAdUnitId, isEmpty);
      expect(rc.interstitialAdUnitId, isEmpty);
      expect(rc.appOpenAdUnitId, isEmpty);
      expect(rc.nativeAdUnitId, isEmpty);
      expect(rc.rewardedAdUnitId, isEmpty);
      expect(AppOpenManager.instance.effectiveAdUnitId, isEmpty);
    });

    test('returns live ad unit IDs in release mode when valid live IDs are configured', () {
      AdUnitValidator.releaseModeOverrideForTesting = true;
      final rc = RemoteConfigService.instance;

      const liveBanner = 'ca-app-pub-7915560734124811/1111111111';
      const liveInter = 'ca-app-pub-7915560734124811/2222222222';
      const liveAppOpen = 'ca-app-pub-7915560734124811/3333333333';
      const liveNative = 'ca-app-pub-7915560734124811/4444444444';
      const liveRewarded = 'ca-app-pub-7915560734124811/5555555555';

      rc.setFallbackJsonForTesting(jsonEncode({
        'parameters': {
          'android_banner_id': {'defaultValue': {'value': liveBanner}},
          'android_interstitial_id': {'defaultValue': {'value': liveInter}},
          'android_app_open_id': {'defaultValue': {'value': liveAppOpen}},
          'android_native_id': {'defaultValue': {'value': liveNative}},
          'android_rewarded_id': {'defaultValue': {'value': liveRewarded}},
          'ios_banner_id': {'defaultValue': {'value': liveBanner}},
          'ios_interstitial_id': {'defaultValue': {'value': liveInter}},
          'ios_app_open_id': {'defaultValue': {'value': liveAppOpen}},
          'ios_native_id': {'defaultValue': {'value': liveNative}},
          'ios_rewarded_id': {'defaultValue': {'value': liveRewarded}},
          'foreground_app_open': {
            'defaultValue': {
              'value': jsonEncode({
                'enabled': true,
                'app_open_ad': liveAppOpen,
              }),
            },
          },
        },
      }));

      expect(rc.bannerAdUnitId, equals(liveBanner));
      expect(rc.interstitialAdUnitId, equals(liveInter));
      expect(rc.appOpenAdUnitId, equals(liveAppOpen));
      expect(rc.nativeAdUnitId, equals(liveNative));
      expect(rc.rewardedAdUnitId, equals(liveRewarded));
      expect(AppOpenManager.instance.effectiveAdUnitId, equals(liveAppOpen));
    });

    test('AppOpenManager rejects test ID inside foreground_app_open and falls back to live app_open_id', () {
      AdUnitValidator.releaseModeOverrideForTesting = true;
      const liveAppOpen = 'ca-app-pub-7915560734124811/3333333333';

      RemoteConfigService.instance.setFallbackJsonForTesting(jsonEncode({
        'parameters': {
          'android_app_open_id': {'defaultValue': {'value': liveAppOpen}},
          'ios_app_open_id': {'defaultValue': {'value': liveAppOpen}},
          'foreground_app_open': {
            'defaultValue': {
              'value': jsonEncode({
                'enabled': true,
                'app_open_ad': RemoteConfigService.testAndroidAppOpen,
              }),
            },
          },
        },
      }));

      expect(AppOpenManager.instance.effectiveAdUnitId, equals(liveAppOpen));
    });

    test('RemoteConfigService.init() sets empty ad ID defaults in release mode even if fetch fails', () async {
      AdUnitValidator.releaseModeOverrideForTesting = true;
      final fakeRc = _FakeFirebaseRemoteConfig()..shouldThrowOnFetch = true;
      RemoteConfigService.instance.mockRemoteConfig = fakeRc;

      await RemoteConfigService.instance.init();

      expect(fakeRc.defaults[RemoteConfigService.keyAndroidBannerId], equals(''));
      expect(fakeRc.defaults[RemoteConfigService.keyAndroidInterstitialId], equals(''));
      expect(fakeRc.defaults[RemoteConfigService.keyAndroidAppOpenId], equals(''));
      expect(fakeRc.defaults[RemoteConfigService.keyAndroidNativeId], equals(''));
      expect(fakeRc.defaults[RemoteConfigService.keyAndroidRewardedId], equals(''));

      final fgMap = jsonDecode(fakeRc.defaults[RemoteConfigService.keyForegroundAppOpen] as String)
          as Map<String, dynamic>;
      expect(fgMap['app_open_ad'], equals(''));

      expect(RemoteConfigService.instance.bannerAdUnitId, isEmpty);
      expect(RemoteConfigService.instance.interstitialAdUnitId, isEmpty);
      expect(RemoteConfigService.instance.appOpenAdUnitId, isEmpty);
      expect(RemoteConfigService.instance.nativeAdUnitId, isEmpty);
      expect(RemoteConfigService.instance.rewardedAdUnitId, isEmpty);
      expect(AppOpenManager.instance.effectiveAdUnitId, isEmpty);
    });

    test('debug mode still uses Google test ad unit IDs safely', () {
      AdUnitValidator.releaseModeOverrideForTesting = false;
      final rc = RemoteConfigService.instance;

      expect(AdUnitValidator.isTestAdUnitId(rc.bannerAdUnitId), isTrue);
      expect(AdUnitValidator.isTestAdUnitId(rc.interstitialAdUnitId), isTrue);
      expect(AdUnitValidator.isTestAdUnitId(rc.appOpenAdUnitId), isTrue);
      expect(AdUnitValidator.isTestAdUnitId(rc.nativeAdUnitId), isTrue);
      expect(AdUnitValidator.isTestAdUnitId(rc.rewardedAdUnitId), isTrue);
      expect(AdUnitValidator.isTestAdUnitId(AppOpenManager.instance.effectiveAdUnitId), isTrue);
    });
  });

  group('Ad widgets and managers enforce release live-only guards', () {
    testWidgets('CodeLockBannerAd and CodeLockNativeAd collapse and never request test ads in release mode',
        (WidgetTester tester) async {
      AdUnitValidator.releaseModeOverrideForTesting = true;
      Get.put<AdService>(_FakeConfigurableAdService(
        injectedBannerId: RemoteConfigService.testAndroidBanner,
        injectedNativeId: RemoteConfigService.testAndroidNative,
        injectedRewardedId: RemoteConfigService.testAndroidRewarded,
      ));

      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                CodeLockBannerAd(screenName: 'loading_screen'),
                CodeLockNativeAd(screenName: 'home_screen'),
              ],
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.getSize(find.byType(CodeLockBannerAd)), equals(Size.zero));
      expect(tester.getSize(find.byType(CodeLockNativeAd)), equals(Size.zero));
      expect(recordedAdMethodCalls, isEmpty);
    });

    testWidgets('CodeLockNativeAd attempts loading when valid live ID is supplied in release mode',
        (WidgetTester tester) async {
      AdUnitValidator.releaseModeOverrideForTesting = true;
      Get.put<AdService>(_FakeConfigurableAdService(
        injectedBannerId: 'ca-app-pub-7915560734124811/1111111111',
        injectedNativeId: 'ca-app-pub-7915560734124811/4444444444',
        injectedRewardedId: 'ca-app-pub-7915560734124811/5555555555',
      ));

      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: CodeLockNativeAd(
              screenName: 'exit_dialog',
              layoutType: NativeLayout.compact,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(
        tester.getSize(find.byType(CodeLockNativeAd)).height,
        greaterThan(0),
      );
      expect(recordedAdMethodCalls, isNotEmpty);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 250));
    });

    testWidgets('InterstitialAdManager skips test ads and proceeds immediately without loader in release mode',
        (WidgetTester tester) async {
      AdUnitValidator.releaseModeOverrideForTesting = true;
      RemoteConfigService.instance.setFallbackJsonForTesting(jsonEncode({
        'parameters': {
          'android_interstitial_id': {
            'defaultValue': {'value': RemoteConfigService.testAndroidInterstitial},
          },
          'interstitial_clicks_first_time_user': {'defaultValue': {'value': '1'}},
        },
      }));

      await tester.pumpWidget(const GetMaterialApp(home: Scaffold(body: SizedBox())));

      bool actionProceeded = false;
      InterstitialAdManager.instance.onActionClick(
        screenName: 'home_screen',
        onProceed: () => actionProceeded = true,
      );
      expect(actionProceeded, isTrue);
      expect(Get.isDialogOpen, isFalse);

      bool directProceeded = false;
      InterstitialAdManager.instance.showDirectInterstitial(
        screenName: 'start_screen',
        onProceed: () => directProceeded = true,
      );
      expect(directProceeded, isTrue);
      expect(Get.isDialogOpen, isFalse);
      expect(recordedAdMethodCalls, isEmpty);
    });

    test('AppOpenManager.showSplashAdWithTimeout proceeds immediately when no live ID in release mode', () {
      AdUnitValidator.releaseModeOverrideForTesting = true;
      RemoteConfigService.instance.setFallbackJsonForTesting(jsonEncode({
        'parameters': {
          'android_app_open_id': {'defaultValue': {'value': RemoteConfigService.testAndroidAppOpen}},
          'android_interstitial_id': {'defaultValue': {'value': RemoteConfigService.testAndroidInterstitial}},
        },
      }));

      bool proceeded = false;
      AppOpenManager.instance.showSplashAdWithTimeout(
        timeout: const Duration(seconds: 5),
        onProceed: () => proceeded = true,
      );

      expect(proceeded, isTrue);
      expect(recordedAdMethodCalls, isEmpty);
    });

    testWidgets('AdService.showRewardedAd does not load test ads in release mode and grants callback cleanly',
        (WidgetTester tester) async {
      AdUnitValidator.releaseModeOverrideForTesting = true;
      RemoteConfigService.instance.setFallbackJsonForTesting(jsonEncode({
        'parameters': {
          'android_rewarded_id': {'defaultValue': {'value': RemoteConfigService.testAndroidRewarded}},
        },
      }));

      final adService = AdService();
      bool rewardEarned = false;

      await tester.pumpWidget(
        GetMaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  adService.showRewardedAd(
                    screenName: 'setting_screen',
                    context: context,
                    onRewardEarned: () => rewardEarned = true,
                  );
                },
                child: const Text('Backup'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Backup'));
      await tester.pump();

      expect(rewardEarned, isTrue);
      expect(recordedAdMethodCalls, isEmpty);
    });

    test('AndroidManifest.xml does not use Google test AdMob APPLICATION_ID', () {
      final manifestFile = File('android/app/src/main/AndroidManifest.xml');
      if (manifestFile.existsSync()) {
        final content = manifestFile.readAsStringSync();
        expect(
          content.contains(AdUnitValidator.googleTestPublisherId),
          isFalse,
          reason: 'AndroidManifest.xml must use the live AdMob APPLICATION_ID, not the test ID.',
        );
      }
    });
  });
}
