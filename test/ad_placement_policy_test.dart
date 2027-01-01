import 'dart:convert';

import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/ads/ad_placement_policy.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/ads/app_open_manager.dart';
import 'package:code_lock/app/data/services/ads/interstitial_ad_manager.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/widgets/natural_break_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final config = RemoteConfigService.instance;
  final interstitials = InterstitialAdManager.instance;

  /// [daysAgo] is when the app was first opened.
  Future<void> setLaunches(int count, {int daysAgo = 30}) async {
    SharedPreferences.setMockInitialValues({
      'appLaunchCount': count,
      'firstLaunchTimestamp': DateTime.now()
          .subtract(Duration(days: daysAgo))
          .millisecondsSinceEpoch,
    });
    await LocalData.init();
  }

  setUp(() async {
    config.clearFallbackForTesting();
    interstitials.resetForTesting();
    AdConsentService.instance.canRequestAds.value = true;
    await setLaunches(3);
  });

  tearDown(() {
    config.clearFallbackForTesting();
    interstitials.resetForTesting();
    AdConsentService.instance.canRequestAds.value = true;
  });

  test('Remote Config cannot enable any ad on a sensitive screen', () {
    const formats = ['banner', 'native', 'interstitial', 'rewarded', 'app_open'];
    config.setFallbackJsonForTesting(jsonEncode({
      'parameters': {
        'screen_ads_config': {
          'defaultValue': {
            'value': jsonEncode({
              'screens': {
                for (final screen in AdPlacementPolicy.adFreeScreens)
                  screen: {
                    for (final format in formats) format: {'show': true}
                  }
              }
            })
          }
        }
      }
    }));

    for (final screen in AdPlacementPolicy.adFreeScreens) {
      for (final format in formats) {
        expect(config.isScreenAdEnabled(screen, format), isFalse,
            reason: '$format on $screen');
      }
    }
    expect(config.isScreenAdEnabled('home_screen', 'native'), isTrue);
  });

  test('screens to read or browse may show a native or banner ad', () {
    const nativeScreens = [
      'home_screen',
      'information_screen',
      'setting_screen',
      'language_screen',
      'disclaimer_screen',
    ];
    const bannerScreens = [
      'description_screen',
      'theme_screen',
      'safety_tools_screen',
      'policy_screen',
      'help_about_screen',
    ];
    for (final screen in nativeScreens) {
      expect(AdPlacementPolicy.isAllowed(screen, 'native'), isTrue,
          reason: screen);
    }
    for (final screen in bannerScreens) {
      expect(AdPlacementPolicy.isAllowed(screen, 'banner'), isTrue,
          reason: screen);
    }
  });

  test('the panel switches each new ad off on its own', () {
    const ads = {
      'empty_category_screen': 'banner',
      'lost_phone_screen': 'banner',
      'number_change_screen': 'banner',
      'number_list_screen': 'banner',
      'privacy_proof_screen': 'banner',
      'privacy_ads_screen': 'banner',
      'simple_mode_setup_screen': 'banner',
      'backup_test_screen': 'native',
      'backup_test_result_screen': 'native',
      'privacy_test_screen': 'native',
      'business_vault_screen': 'native',
    };
    for (final off in ads.keys) {
      config.setFallbackJsonForTesting(jsonEncode({
        'screen_ads_config': {
          'screens': {
            for (final ad in ads.entries)
              ad.key: {
                ad.value: {'show': ad.key != off}
              }
          }
        }
      }));
      for (final ad in ads.entries) {
        expect(config.isScreenAdEnabled(ad.key, ad.value), ad.key != off,
            reason: '${ad.key} while $off is off');
      }
    }
  });

  test('only leaving a record list can bring an interstitial', () {
    expect(config.isScreenAdEnabled('information_screen', 'interstitial'),
        isTrue);
    for (final screen in [
      'home_screen',
      'theme_screen',
      'description_screen',
      'setting_screen',
      'safety_tools_screen',
    ]) {
      expect(config.isScreenAdEnabled(screen, 'interstitial'), isFalse,
          reason: screen);
    }

    // An older Remote Config that says nothing about it keeps it off, too.
    config.setFallbackJsonForTesting(jsonEncode({
      'screen_ads_config': {
        'screens': {
          'theme_screen': {
            'banner': {'show': true}
          },
          'description_screen': {
            'interstitial': {'show': true}
          },
        }
      }
    }));
    expect(config.isScreenAdEnabled('theme_screen', 'interstitial'), isFalse);
    expect(config.isScreenAdEnabled('description_screen', 'interstitial'),
        isFalse);
    expect(config.isScreenAdEnabled('information_screen', 'interstitial'),
        isTrue);
  });

  test('passcode, first start, forms, restore and exit stay ad free', () {
    for (final screen in [
      'start_screen',
      'onboarding_screen',
      'info_add_value_screen',
      'field_screen',
      'edit_field_screen',
      'master_password_screen',
      'change_codelock_screen',
      'restore_screen',
      'exit_dialog',
      'loading_screen',
    ]) {
      for (final format in ['banner', 'native', 'interstitial', 'app_open']) {
        expect(AdPlacementPolicy.isAllowed(screen, format), isFalse,
            reason: '$format on $screen');
      }
    }
    expect(AdPlacementPolicy.isAllowed('home_screen', 'interstitial'), isFalse);
    expect(AdPlacementPolicy.isAllowed('splash_screen', 'interstitial_fallback'),
        isFalse);
  });

  test('no ad is allowed until consent is settled', () {
    AdConsentService.instance.canRequestAds.value = false;
    expect(config.isScreenAdEnabled('home_screen', 'native'), isFalse);
    expect(AppOpenManager.instance.isEligibleForColdStart, isFalse);
  });

  test('the records above the first list ad come from the panel', () {
    expect(config.nativeFirstAfter, 2);
    config.setFallbackJsonForTesting(jsonEncode({'native_first_after': 5}));
    expect(config.nativeFirstAfter, 5);
  });

  test('list ads keep their distance and stop at the cap', () {
    // The records an ad follows, counted from 1.
    List<int> after(int count, {int first = 2, int interval = 6}) => [
          for (int i = 0; i < count; i++)
            if (AdPlacementPolicy.showsListAdAfter(i, count,
                first: first, interval: interval))
              i + 1
        ];
    expect(after(0), isEmpty);
    expect(after(1), [1]);
    expect(after(2), [2]);
    expect(after(7), [2]);
    expect(after(8), [2, 8]);
    expect(after(50), [2, 8]);
    expect(after(50, first: 4, interval: 10), [4, 14]);
    expect(after(3, first: 4), [3]);
    // Never closer than the app allows.
    expect(after(50, first: 0, interval: 1), [2, 8]);
  });

  test('interstitials follow the days since install and the daily cap',
      () async {
    Future<int> shownInOneDay(int daysAgo) async {
      // Many launches do not make somebody a regular user.
      await setLaunches(20, daysAgo: daysAgo);
      int shown = 0;
      while (interstitials.isWithinFrequencyLimits && shown < 10) {
        await LocalData.recordInterstitialShown(DateTime.now());
        shown++;
      }
      return shown;
    }

    expect(await shownInOneDay(0), 0);
    expect(await shownInOneDay(1), 0);
    expect(await shownInOneDay(2), 2);
    expect(await shownInOneDay(6), 2);
    expect(await shownInOneDay(7), 3);
    expect(await shownInOneDay(30), 3);

    interstitials.nowProvider =
        () => DateTime.now().add(const Duration(days: 1));
    expect(interstitials.isWithinFrequencyLimits, isTrue);
  });

  test('an unknown or future first launch counts as a new user', () async {
    SharedPreferences.setMockInitialValues({'appLaunchCount': 20});
    await LocalData.init();
    expect(interstitials.userTier, 1);
    await setLaunches(20, daysAgo: -5);
    expect(interstitials.userTier, 1);
  });

  test('two full-screen ads never follow each other, also after a restart',
      () async {
    await LocalData.setLastFullScreenAdTimestamp(
        DateTime.now().millisecondsSinceEpoch);
    expect(interstitials.isWithinFrequencyLimits, isFalse);
    expect(AppOpenManager.instance.isEligibleForColdStart, isFalse);

    interstitials.nowProvider =
        () => DateTime.now().add(const Duration(seconds: 181));
    expect(interstitials.isWithinFrequencyLimits, isTrue);
    expect(AppOpenManager.instance.isEligibleForColdStart, isTrue);
  });

  test('cold-start ad skips the first launch and recent repeats', () async {
    final manager = AppOpenManager.instance;
    int ago(Duration time) =>
        DateTime.now().subtract(time).millisecondsSinceEpoch;
    expect(manager.isEligibleForColdStart, isTrue);
    await LocalData.setLastAppOpenAdTimestamp(ago(const Duration(minutes: 119)));
    expect(manager.isEligibleForColdStart, isFalse);
    await LocalData.setLastAppOpenAdTimestamp(ago(const Duration(minutes: 121)));
    expect(manager.isEligibleForColdStart, isTrue);
    await setLaunches(1);
    expect(manager.isEligibleForColdStart, isFalse);
  });

  test('a new user gets one cold-start ad a day', () async {
    final manager = AppOpenManager.instance;
    for (final daysAgo in [0, 30]) {
      await setLaunches(5, daysAgo: daysAgo);
      expect(manager.isEligibleForColdStart, isTrue);
      await LocalData.recordAppOpenShown(DateTime.now());
      // Long enough ago for the gap, but still today.
      await LocalData.setLastAppOpenAdTimestamp(DateTime.now()
          .subtract(const Duration(hours: 5))
          .millisecondsSinceEpoch);
      expect(manager.isEligibleForColdStart, daysAgo == 30);
    }
  });

  test('a placement can have its own ad unit, in release only', () {
    const own = 'ca-app-pub-7915560734124811/1234567890';
    config.setFallbackJsonForTesting(jsonEncode({
      'screen_ads_config': {
        'screens': {
          'home_screen': {
            'native': {'show': true, 'android_unit_id': own}
          },
          'setting_screen': {
            'native': {
              'show': true,
              'android_unit_id': RemoteConfigService.testAndroidNative,
            }
          },
        }
      }
    }));
    addTearDown(() => AdUnitValidator.releaseModeOverrideForTesting = null);

    AdUnitValidator.releaseModeOverrideForTesting = true;
    expect(config.screenAdUnitId('home_screen', 'native'), own);
    expect(config.screenAdUnitId('home_screen', 'banner'), isEmpty);
    expect(config.screenAdUnitId('setting_screen', 'native'), isEmpty,
        reason: 'test ads never reach a release');
    expect(config.screenAdUnitId('missing', 'native'), isEmpty);
    expect(config.screenAdUnitId(null, 'native'), isEmpty);

    AdUnitValidator.releaseModeOverrideForTesting = false;
    expect(config.screenAdUnitId('home_screen', 'native'), isEmpty);
  });

  testWidgets('leaving never pops a lock screen that appeared on top',
      (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigator,
      home: const Text('home'),
    ));
    navigator.currentState!.push(MaterialPageRoute(
      builder: (_) => const NaturalBreakScope(
        screenName: 'information_screen',
        child: Text('records'),
      ),
    ));
    await tester.pumpAndSettle();

    Get.put<AdService>(_NoopAdService());
    addTearDown(() => Get.deleteAll(force: true));
    // Simulate the ad closing after auto-lock pushed the lock screen.
    final scope = tester.state(find.byType(NaturalBreakScope));
    navigator.currentState!
        .push(MaterialPageRoute(builder: (_) => const Text('locked')));
    await tester.pumpAndSettle();
    (scope as dynamic).popIfCurrent();
    await tester.pumpAndSettle();
    expect(find.text('locked'), findsOneWidget);

    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    await navigator.currentState!.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}

class _NoopAdService extends GetxService implements AdService {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
