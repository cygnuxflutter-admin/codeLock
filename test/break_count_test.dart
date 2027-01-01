import 'dart:convert';

import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/modules/premium/premium_screen.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/ads/break_observer.dart';
import 'package:code_lock/app/data/services/ads/interstitial_ad_manager.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_containers.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final ads = InterstitialAdManager.instance;

  Future<void> start(WidgetTester tester,
      {bool isOn = true, Map<String, dynamic> panel = const {}}) async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    AdConsentService.instance.canRequestAds.value = true;
    RemoteConfigService.instance.setFallbackJsonForTesting(jsonEncode({
      'is_ads_enabled_android': true,
      'is_interstitial_enabled': isOn,
      // No ad is loaded in this test.
      'interstitial_breaks': 30,
      ...panel,
    }));
    ads.resetForTesting();
    addTearDown(() {
      ads.resetForTesting();
      RemoteConfigService.instance.clearFallbackForTesting();
      Get.reset();
    });
    GetPage page(String name, [HomeTab? tab]) => GetPage(
        name: name,
        page: () => Scaffold(
            bottomNavigationBar:
                tab == null ? null : CodeLockNavBar(current: tab)));
    await tester.pumpWidget(GetMaterialApp(
      navigatorObservers: [BreakObserver()],
      initialRoute: AppRoutes.HomeScreen,
      getPages: [
        page(AppRoutes.HomeScreen, HomeTab.home),
        page(AppRoutes.SafetyToolsScreen, HomeTab.safety),
        page(AppRoutes.BackupSettingsScreen, HomeTab.backup),
        page(AppRoutes.SettingScreen, HomeTab.settings),
        for (final name in [
          AppRoutes.HelpAboutScreen,
          AppRoutes.Infoaddvalue,
          AppRoutes.DescriptionScreen,
          AppRoutes.FieldScreen,
          AppRoutes.EditFieldScreen,
          AppRoutes.MasterPassword,
          AppRoutes.restoreScreen,
        ])
          page(name),
      ],
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String tab) async {
    await tester.tap(find.byKey(Key('nav_$tab')).last);
    await tester.pumpAndSettle();
  }

  Future<void> visit(WidgetTester tester, String route) async {
    Get.toNamed(route);
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  testWidgets('each tab counts once, plus does not', (tester) async {
    await start(tester);
    var expected = 0;
    for (final tab in ['safety', 'backup', 'settings', 'home']) {
      await tap(tester, tab);
      expect(ads.breakCount, ++expected, reason: tab);
    }
    await tap(tester, 'home');
    expect(ads.breakCount, 4, reason: 'already there');
    final events = <String>[];
    AnalyticsService.onEventForTesting = events.add;
    addTearDown(() => AnalyticsService.onEventForTesting = null);
    await tap(tester, 'add');
    expect(ads.breakCount, 4);
    expect(events, ['add_button_tap']);
    await tap(tester, 'settings');
    await tap(tester, 'add');
    expect(Get.currentRoute, AppRoutes.HomeScreen);
    expect(ads.breakCount, 5, reason: 'only the Settings tap');
    SingletonTimer().stopTimer();
  });

  testWidgets('going back counts, but not from records or the lock',
      (tester) async {
    await start(tester);
    for (final route in [
      AppRoutes.Infoaddvalue,
      AppRoutes.DescriptionScreen,
      AppRoutes.FieldScreen,
      AppRoutes.EditFieldScreen,
      AppRoutes.MasterPassword,
    ]) {
      await visit(tester, route);
      expect(ads.breakCount, 0, reason: route);
    }
    await visit(tester, AppRoutes.HelpAboutScreen);
    await visit(tester, AppRoutes.restoreScreen);
    expect(ads.breakCount, 2);
  });

  testWidgets('opening Premium counts, and going back from it', (tester) async {
    await start(tester);
    PremiumScreen.open();
    await tester.pumpAndSettle();
    expect(ads.breakCount, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(ads.breakCount, 2);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('nothing counts while interstitials are off', (tester) async {
    await start(tester, isOn: false);
    await tap(tester, 'settings');
    await tap(tester, 'home');
    expect(ads.breakCount, 0);
    SingletonTimer().stopTimer();
  });

  testWidgets('nothing counts when only the Premium screen may bring one',
      (tester) async {
    await start(tester, panel: {
      'screen_ads_config': {
        'screens': {
          for (final screen in [
            'information_screen', 'theme_screen', 'setting_screen',
            'safety_tools_screen', 'help_about_screen', 'language_screen',
          ])
            screen: {'interstitial': {'show': false}},
          'premium_screen': {'interstitial': {'show': true}},
        }
      }
    });
    await tap(tester, 'settings');
    await tap(tester, 'home');
    expect(ads.breakCount, 0);
    SingletonTimer().stopTimer();
  });

  testWidgets('after a failure the next request waits a minute',
      (tester) async {
    final asked = <int>[];
    final messenger = tester.binding.defaultBinaryMessenger;
    final channel = instanceManager.channel;
    messenger.setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'loadInterstitialAd') asked.add(call.arguments['adId']);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await start(tester,
        panel: {'interstitial_breaks': 2, 'interstitial_daily_cap_new': 3});
    var now = DateTime.now();
    ads.nowProvider = () => now;
    Future<void> fail() => messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall('onAdEvent', {
          'adId': asked.last,
          'eventName': 'onAdFailedToLoad',
          'loadAdError': LoadAdError(3, 'test', 'No fill', null),
        })),
        (_) {});

    ads.count();
    await tester.pump();
    expect(asked, hasLength(1));
    await fail();
    ads.count();
    now = now.add(const Duration(seconds: 59));
    ads.count();
    await tester.pump();
    expect(asked, hasLength(1));
    now = now.add(const Duration(seconds: 2));
    ads.count();
    await tester.pump();
    expect(asked, hasLength(2));
  });
}
