import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/routes/get_page.dart';
import 'package:code_lock/app/modules/home/home_screen.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/safety/safety_tools_screen.dart';
import 'package:code_lock/app/modules/settings/setting_screen.dart';
import 'package:code_lock/app/modules/settings/backup_settings_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/modules/premium/paywall.dart';
import 'package:code_lock/app/modules/premium/premium_popup.dart';
import 'package:code_lock/app/modules/premium/premium_screen.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/rating/rating_service.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Vault implements AppDataBase {
  @override
  Future<List<Map<String, dynamic>>> query(String table) async => [
        if (table == Tables.catMain) ...[
          {'CAT_ID': 'F_1504088646698269', 'CAT_IMG': '', 'CAT_NAME': 'Cars', 'OPENED_COUNT': '3'},
          {'CAT_ID': 'F_1504089494579229', 'CAT_IMG': '', 'CAT_NAME': 'Tax', 'OPENED_COUNT': '2'},
          {'CAT_ID': 'F_1504089740577283', 'CAT_IMG': '', 'CAT_NAME': 'Passport', 'OPENED_COUNT': '1'},
        ],
        if (table == Tables.titles)
          {'CAT_ID': 'F_1504089740577283', 'TITLE_ID': 't', 'TITLE_NAME': 'Mine', 'OPENED_COUNT': '1'},
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Store implements InAppReview {
  int asked = 0;

  @override
  Future<bool> isAvailable() async => true;

  @override
  Future<void> requestReview() async => asked++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await LanguageScreenController().getLanguages();
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      SharedKey.isQuickGuideDismissed: true,
      SharedKey.isHomeCoachDone: true,
    });
    await LocalData.init();
    RemoteConfigService.instance.clearFallbackForTesting();
    Paywall.now = DateTime.now;
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    PremiumService.instance.isActive.value = false;
    RemoteConfigService.instance.clearFallbackForTesting();
    Paywall.now = DateTime.now;
    await Get.deleteAll(force: true);
    Get.clearRouteTree();
    Get.reset();
  });

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 300));
    }
    SingletonTimer().stopTimer();
  }

  Future<void> start(WidgetTester tester,
      {Size size = const Size(390, 844), double text = 1}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Get.put(HomeScreenController(appDataBase: _Vault()));
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: '/unlock',
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(text)),
        child: child!,
      ),
      getPages: [
        ...getpages.where((page) => page.name != AppRoutes.SplashScreen),
        GetPage(name: '/unlock', page: () => const Scaffold(body: Text('Lock'))),
      ],
    ));
    await tester.pump();
  }

  test('the Premium screen comes back after the days of the panel', () async {
    final day = DateTime(2026, 12, 31);
    Paywall.now = () => day;
    expect(Paywall.isDue, isTrue);
    await LocalData.setText(
        SharedKey.paywallShownAt, '${day.millisecondsSinceEpoch}');
    Paywall.now = () => day.add(const Duration(days: 2, hours: 23));
    expect(Paywall.isDue, isFalse);
    Paywall.now = () => day.add(const Duration(days: 3));
    expect(Paywall.isDue, isTrue);
    void panel(String json) =>
        RemoteConfigService.instance.setFallbackJsonForTesting(json);
    panel('{"paywall_every_days": 7}');
    expect(Paywall.isDue, isFalse);
    panel('{"is_paywall_enabled": false, "paywall_every_days": 1}');
    expect(Paywall.isDue, isFalse);
    panel('{"is_premium_visible": false, "paywall_every_days": 1}');
    expect(Paywall.isDue, isFalse);
    RemoteConfigService.instance.clearFallbackForTesting();
    PremiumService.instance.isActive.value = true;
    expect(Paywall.isDue, isFalse);
  });

  testWidgets('unlocking leads over the Premium screen to Home',
      (tester) async {
    await start(tester);
    Paywall.openHome();
    await settle(tester);
    expect(find.byType(PremiumScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byType(PremiumScreen), findsNothing);
    Paywall.openHome();
    await settle(tester);
    expect(find.byType(PremiumScreen), findsNothing);
    // Google Play never tells a price in a test.
    await tester.pump(const Duration(seconds: 11));
  });

  for (final small in [false, true]) {
    testWidgets('the bar opens the main screens, small phone: $small',
        (tester) async {
      await start(tester,
          size: small ? const Size(320, 568) : const Size(390, 844),
          text: small ? 1.6 : 1);
      Get.offAllNamed(AppRoutes.HomeScreen);
      await settle(tester);
      Future<void> tap(String tab) async {
        await tester.tap(find.byKey(Key('nav_$tab')).last);
        await settle(tester);
        expect(tester.takeException(), isNull);
      }

      await tap('safety');
      expect(find.byType(SafetyToolsScreen), findsOneWidget);
      await tap('backup');
      expect(find.byType(BackupSettingsScreen), findsOneWidget);
      expect(find.byType(SafetyToolsScreen), findsNothing);
      await tap('settings');
      expect(find.byType(Settingscreen), findsOneWidget);
      final premium = tester.getTopLeft(find.byKey(const Key('premium_setting')));
      expect(premium.dy, lessThan(small ? 200 : 160), reason: 'it comes first');
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.byType(Settingscreen), findsNothing);
      expect(find.byType(HomeScreen), findsOneWidget);
      await tap('settings');
      await tap('home');
      expect(find.byType(Settingscreen), findsNothing);
      for (final from in ['home', 'settings']) {
        if (from != 'home') await tap(from);
        await tap('add');
        expect(find.text('What would you like to add?'), findsOneWidget);
        expect(find.byType(Settingscreen), findsNothing);
        await tester.binding.handlePopRoute();
        await settle(tester);
        expect(find.text('What would you like to add?'), findsNothing);
      }
      await tester.tap(find.byKey(const Key('home_premium')));
      await settle(tester);
      expect(find.byType(PremiumScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
      // Google Play never tells a price in a test.
      await tester.pump(const Duration(seconds: 11));
    });
  }

  testWidgets('a locked category asks, one with records opens',
      (tester) async {
    final events = <String>[];
    AnalyticsService.onEventForTesting = events.add;
    addTearDown(() => AnalyticsService.onEventForTesting = null);
    await start(tester, size: const Size(390, 2000));
    Get.offAllNamed(AppRoutes.HomeScreen);
    await settle(tester);
    expect(find.byKey(const Key('category_lock'), skipOffstage: false),
        findsOneWidget);
    expect(find.text('Passport'), findsOneWidget);
    await tester.tap(find.text('Tax'));
    // The vault is asked for records in real time.
    await tester.runAsync(() => Future.delayed(const Duration(seconds: 1)));
    await settle(tester);
    expect(find.text('Tax is locked'), findsOneWidget);
    await tester.tap(find.byKey(const Key('gate_not_now')));
    await settle(tester);
    expect(events, ['locked_category_prompt', 'locked_category_not_now']);
    PremiumService.instance.isActive.value = true;
    await settle(tester);
    expect(find.byKey(const Key('category_lock'), skipOffstage: false),
        findsNothing);
  });

  testWidgets('the popup replaces the Premium screen, never for a new user',
      (tester) async {
    final events = <String>[];
    AnalyticsService.onEventForTesting = events.add;
    addTearDown(() => AnalyticsService.onEventForTesting = null);
    final popup = find.byType(PremiumPopup);
    void panel({bool screen = false, bool popup = true}) =>
        RemoteConfigService.instance.setFallbackJsonForTesting(
            '{"is_paywall_enabled": $screen, '
            '"is_premium_popup_enabled": $popup}');
    Future<void> unlock({bool isNewUser = false}) async {
      Get.offAllNamed('/unlock');
      await settle(tester);
      Paywall.openHome(isNewUser: isNewUser);
      await settle(tester);
    }

    final day = DateTime(2026, 12, 31);
    Paywall.now = () => day;
    panel();
    await start(tester, size: const Size(360, 640), text: 1.3);
    await unlock(isNewUser: true);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(popup, findsNothing);
    final home = Get.find<HomeScreenController>();
    final records = [...home.titles];
    expect(records, isNotEmpty);

    home.titles.clear();
    await unlock();
    expect(popup, findsNothing, reason: 'no record yet');
    home.titles.addAll(records);
    panel(popup: false);
    await unlock();
    expect(popup, findsNothing);

    panel();
    await unlock();
    expect(popup, findsOneWidget);
    expect(find.byType(PremiumScreen), findsNothing);
    await tester.ensureVisible(find.byKey(const Key('popup_not_now')));
    await tester.tap(find.byKey(const Key('popup_not_now')));
    await settle(tester);
    expect(popup, findsNothing);
    Paywall.now = () => day.add(const Duration(days: 2));
    await unlock();
    expect(popup, findsNothing);

    Paywall.now = () => day.add(const Duration(days: 3));
    await unlock();
    expect(popup, findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('popup_premium')));
    await tester.tap(find.byKey(const Key('popup_premium')));
    await settle(tester);
    expect(find.byType(PremiumScreen), findsOneWidget);
    expect(events.where((event) => event.startsWith('premium_popup')), [
      'premium_popup_shown', 'premium_popup_not_now', //
      'premium_popup_shown', 'premium_popup_open',
    ]);

    Paywall.now = () => day.add(const Duration(days: 6));
    panel(screen: true);
    await unlock();
    expect(find.byType(PremiumScreen), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(popup, findsNothing, reason: 'never both');
    Paywall.now = () => day.add(const Duration(days: 9));
    panel();
    PremiumService.instance.isActive.value = true;
    await unlock();
    expect(popup, findsNothing);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('a rating is asked at the visit of the panel', (tester) async {
    final store = _Store();
    RatingService.store = store;
    final day = DateTime(2026, 12, 31);
    Paywall.now = RatingService.now = () => day;
    addTearDown(() {
      RatingService.store = InAppReview.instance;
      RatingService.now = DateTime.now;
    });
    void panel({bool isOn = true, bool popup = false, int visits = 3}) =>
        RemoteConfigService.instance.setFallbackJsonForTesting(
            '{"is_paywall_enabled": false, "is_rating_enabled": $isOn, '
            '"is_premium_popup_enabled": $popup, '
            '"rating_after_visits": $visits}');
    Future<int> visit({bool isNewUser = false}) async {
      Get.offAllNamed('/unlock');
      await settle(tester);
      Paywall.openHome(isNewUser: isNewUser);
      await settle(tester);
      await tester.pump(const Duration(seconds: 1));
      SingletonTimer().stopTimer();
      return store.asked;
    }

    panel();
    await start(tester);
    expect(await visit(isNewUser: true), 0);
    expect(await visit(), 0);
    final home = Get.find<HomeScreenController>();
    final records = [...home.titles];
    home.titles.clear();
    expect(await visit(), 0, reason: 'no record yet');
    home.titles.addAll(records);
    panel(isOn: false);
    expect(await visit(), 0);
    panel(visits: 9);
    expect(await visit(), 0);
    panel(popup: true);
    expect(await visit(), 0);
    expect(find.byType(PremiumPopup), findsOneWidget);
    await tester.tap(find.byKey(const Key('popup_not_now')));
    await settle(tester);
    expect(await visit(), 1, reason: 'the popup had its turn');
    expect(await visit(), 1);
    RatingService.now = () => day.add(const Duration(days: 29));
    expect(await visit(), 1);
    RatingService.now = () => day.add(const Duration(days: 30));
    expect(await visit(), 2);
    await tester.pump(const Duration(seconds: 11));
  });

  testWidgets('with Premium hidden nothing of it is seen', (tester) async {
    RemoteConfigService.instance
        .setFallbackJsonForTesting('{"is_premium_visible": false}');
    await start(tester);
    Paywall.openHome();
    await settle(tester);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.byKey(const Key('home_premium')), findsNothing);
    await tester.tap(find.byKey(const Key('nav_settings')));
    await settle(tester);
    expect(find.byKey(const Key('premium_setting')), findsNothing);
  });
}
