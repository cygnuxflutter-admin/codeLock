import 'dart:convert';

import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_consent_service.dart';
import 'package:code_lock/services/ad_placement_policy.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/app_open_manager.dart';
import 'package:code_lock/services/interstitial_ad_manager.dart';
import 'package:code_lock/services/remote_config_service.dart';
import 'package:code_lock/widget/natural_break_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final config = RemoteConfigService.instance;
  final interstitials = InterstitialAdManager.instance;

  Future<void> setLaunches(int count) async {
    SharedPreferences.setMockInitialValues({'appLaunchCount': count});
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

  test('every non-sensitive screen may show a native or banner ad', () {
    const nativeScreens = [
      'onboarding_screen',
      'home_screen',
      'information_screen',
      'setting_screen',
      'language_screen',
      'disclaimer_screen',
    ];
    const bannerScreens = [
      'description_screen',
      'info_add_value_screen',
      'field_screen',
      'edit_field_screen',
      'theme_screen',
      'safety_tools_screen',
      'policy_screen',
    ];
    for (final screen in nativeScreens) {
      expect(AdPlacementPolicy.isAllowed(screen, 'native'), isTrue,
          reason: screen);
    }
    for (final screen in bannerScreens) {
      expect(AdPlacementPolicy.isAllowed(screen, 'banner'), isTrue,
          reason: screen);
    }
    for (final screen in [
      'information_screen',
      'theme_screen',
      'description_screen',
      'setting_screen',
      'safety_tools_screen',
    ]) {
      expect(AdPlacementPolicy.isAllowed(screen, 'interstitial'), isTrue,
          reason: screen);
    }
  });

  test('passcode, restore and exit stay ad free', () {
    for (final screen in [
      'start_screen',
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

  test('list ads keep their distance and stop at the cap', () {
    List<int> slots(int count, int interval) => [
          for (int i = 0; i < count; i++)
            if (AdPlacementPolicy.showsListAdAfter(i, count, interval)) i
        ];
    expect(slots(0, 2), isEmpty);
    expect(slots(1, 2), [0]);
    expect(slots(4, 2), [3]);
    expect(slots(6, 2), [5]);
    expect(slots(50, 2), [5, 11]);
    expect(slots(50, 10), [9, 19]);
  });

  test('interstitials respect first launch and the daily cap', () async {
    expect(interstitials.isWithinFrequencyLimits, isTrue);
    for (int i = 0; i < config.interstitialDailyCap; i++) {
      await LocalData.recordInterstitialShown(DateTime.now());
    }
    expect(interstitials.isWithinFrequencyLimits, isFalse);
    interstitials.nowProvider =
        () => DateTime.now().add(const Duration(days: 1));
    expect(interstitials.isWithinFrequencyLimits, isTrue);

    await setLaunches(1);
    expect(interstitials.isWithinFrequencyLimits, isFalse);
  });

  test('cold-start ad skips the first launch and recent repeats', () async {
    expect(AppOpenManager.instance.isEligibleForColdStart, isTrue);
    await LocalData.setLastAppOpenAdTimestamp(
        DateTime.now().millisecondsSinceEpoch);
    expect(AppOpenManager.instance.isEligibleForColdStart, isFalse);
    await setLaunches(1);
    expect(AppOpenManager.instance.isEligibleForColdStart, isFalse);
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
