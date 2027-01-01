import 'dart:io';

import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/policy/policy_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/ads/ad_block_guard.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/widgets/ad_block_gate.dart';
import 'package:code_lock/app/core/widgets/assistant_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final guard = AdBlockGuard.instance;
  final premium = PremiumService.instance.isActive;
  var isOn = true;
  var looked = 0;

  void panel(bool check) => RemoteConfigService.instance
      .setFallbackJsonForTesting('{"is_ad_blocker_check_enabled": $check, '
          '"is_ads_enabled_android": true}');

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await LocalData.setAcceptedPolicyVersion(PolicyScreen.version);
    isOn = true;
    looked = 0;
    AdBlockGuard.detect = () async {
      looked++;
      return isOn;
    };
    AdBlockGuard.areAdsReached = () async => false;
    panel(true);
  });

  tearDown(() {
    AnalyticsService.onEventForTesting = null;
    premium.value = false;
    guard.isBlocked.value = false;
    RemoteConfigService.instance.clearFallbackForTesting();
    Get.reset();
  });

  test('looks only when the panel asks, and never for a buyer', () async {
    await guard.check();
    expect(guard.isBlocked.value, isTrue);
    panel(false);
    await guard.check();
    expect(guard.isBlocked.value, isFalse, reason: 'switched off');
    panel(true);
    premium.value = true;
    await guard.check();
    expect(guard.isBlocked.value, isFalse);
    premium.value = false;
    await LocalData.setAcceptedPolicyVersion(0);
    await guard.check();
    expect(guard.isBlocked.value, isFalse, reason: 'terms not accepted yet');
    expect(looked, 1);
  });

  test('without a value from the panel nobody is stopped', () {
    RemoteConfigService.instance.clearFallbackForTesting();
    expect(RemoteConfigService.instance.isAdBlockerCheckOn, isFalse);
  });

  test('only a clear refusal counts as blocked', () {
    for (final dead in ['0.0.0.0', '127.0.0.1', '::', '::1']) {
      expect(AdBlockGuard.isDeadEnd(InternetAddress(dead)), isTrue);
    }
    expect(AdBlockGuard.isDeadEnd(InternetAddress('142.250.77.66')), isFalse);
    expect(AdBlockGuard.isRefusal(7), isTrue);
    expect(AdBlockGuard.isRefusal(111), isTrue);
    for (final weak in [null, 2, 101, 110, 113]) {
      expect(AdBlockGuard.isRefusal(weak), isNull);
    }
  });

  Future<void> start(WidgetTester tester, String route) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final observer = AssistantButtonObserver();
    Widget page(String text) => Scaffold(body: Center(child: Text(text)));
    await tester.pumpWidget(GetMaterialApp(
      navigatorObservers: [observer],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: const TextScaler.linear(1.6)),
        child: AdBlockGate(observer: observer, child: child!),
      ),
      initialRoute: route,
      getPages: [
        GetPage(name: AppRoutes.HomeScreen, page: () => page('Vault')),
        GetPage(name: AppRoutes.MasterPassword, page: () => page('Lock')),
      ],
    ));
    await tester.pumpAndSettle();
  }

  final again = find.byKey(const Key('ad_block_again'));

  testWidgets('covers the vault until the blocker is off', (tester) async {
    await start(tester, AppRoutes.HomeScreen);
    expect(again, findsNothing);
    await guard.check();
    await tester.pumpAndSettle();
    expect(again, findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(again, findsOneWidget, reason: 'Back does not close it');
    await tester.ensureVisible(again);
    await tester.tap(again);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ad_block_still')), findsOneWidget);
    isOn = false;
    await tester.ensureVisible(again);
    await tester.tap(again);
    await tester.pumpAndSettle();
    expect(again, findsNothing);
    expect(find.text('Vault'), findsOneWidget);
    SingletonTimer().stopTimer();
  });

  testWidgets('leaves the lock screen free, and a buyer', (tester) async {
    await start(tester, AppRoutes.MasterPassword);
    await guard.check();
    await tester.pumpAndSettle();
    expect(again, findsNothing);
    Get.offAllNamed(AppRoutes.HomeScreen);
    await tester.pumpAndSettle();
    expect(again, findsOneWidget);
    premium.value = true;
    await tester.pumpAndSettle();
    expect(again, findsNothing);
  });

  testWidgets('tells how many saw the notice and turned the blocker off',
      (tester) async {
    final events = <String>[];
    AnalyticsService.onEventForTesting = events.add;
    // Ends what an earlier test has shown.
    await LocalData.setFlag(SharedKey.adBlockerNoticed, true);
    AdBlockGuard.areAdsReached = () async => true;
    isOn = false;
    await guard.check();
    events.clear();

    isOn = true;
    await start(tester, AppRoutes.HomeScreen);
    await guard.check();
    await tester.pumpAndSettle();
    // Behind the lock screen and back again is still the same notice.
    Get.toNamed(AppRoutes.MasterPassword);
    await tester.pumpAndSettle();
    Get.back();
    await tester.pumpAndSettle();
    expect(events, ['ad_blocker_shown']);

    AdBlockGuard.areAdsReached = () async => false;
    isOn = false;
    await guard.check();
    expect(events, ['ad_blocker_shown'], reason: 'only the internet is off');
    AdBlockGuard.areAdsReached = () async => true;
    await guard.check();
    await guard.check();
    expect(events, ['ad_blocker_shown', 'ad_blocker_turned_off']);
    await tester.pumpAndSettle();
  });
}
