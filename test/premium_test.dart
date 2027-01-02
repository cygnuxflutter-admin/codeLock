import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/modules/premium/premium_screen.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/modules/premium/module_gate.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/premium/premium_store.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/data/services/config/update_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Store implements PremiumStore {
  final StreamController<StorePurchase> _updates =
      StreamController.broadcast(sync: true);
  Map<PremiumPlan, String> pricesNow = {PremiumPlan.lifetime: '₹999.00'};
  List<StorePurchase> mine = [];
  bool isSilent = false;
  int finished = 0;

  /// What the payment window ends with.
  StoreState result = StoreState.bought;

  StorePurchase receipt(StoreState state,
          {PremiumPlan plan = PremiumPlan.lifetime, bool? renews}) =>
      StorePurchase(state,
          plan: plan,
          renews: renews,
          token: plan.renews ? 'receipt-${plan.name}' : 'receipt',
          finish: () async => finished++);

  void tell(StorePurchase purchase) => _updates.add(purchase);

  @override
  Stream<StorePurchase> get updates => _updates.stream;
  @override
  Future<Map<PremiumPlan, String>> prices() async => pricesNow;
  @override
  Future<List<StorePurchase>> owned() async =>
      isSilent ? throw StateError('offline') : mine;
  @override
  Future<bool> buy(PremiumPlan plan) async {
    final bought = receipt(result, plan: plan, renews: plan.renews);
    if (result == StoreState.bought) mine = [...mine, bought];
    scheduleMicrotask(() => tell(bought));
    return true;
  }
}

class _Ads extends GetxService implements AdService {
  int shown = 0;
  bool isWatched = true;
  bool isOn = true;

  @override
  bool isIntentSuppressed = false;
  @override
  bool get isRewardedEnabled => isOn;
  @override
  String get rewardedAdUnitId => 'ca-app-pub-3940256099942544/5224354917';
  @override
  void showRewardedAd({
    String? screenName,
    required BuildContext context,
    required VoidCallback onRewardEarned,
    VoidCallback? onFailed,
    String? loadingMessage,
  }) {
    shown++;
    isWatched ? onRewardEarned() : onFailed?.call();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  final premium = PremiumService.instance;
  late _Store store;
  late _Ads ads;
  late List<Map<String, dynamic>> asked;
  http.Response answer = http.Response('', 503);

  http.Response active(bool isActive, {DateTime? until}) => http.Response(
      jsonEncode({
        'premium': {
          'active': isActive,
          'expiry_date': until?.toUtc().toIso8601String(),
        }
      }),
      200);

  void publish(Map<String, dynamic> modules) =>
      RemoteConfigService.instance.setFallbackJsonForTesting(jsonEncode({
        'is_ads_enabled_android': true,
        'module_access': modules,
      }));

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await LanguageScreenController().getLanguages();
    RemoteConfigService.instance.clearFallbackForTesting();
    ModuleAccess.now = DateTime.now;
    PremiumService.now = DateTime.now;
    store = _Store();
    ads = _Ads();
    Get.put<AdService>(ads);
    premium.useForTesting(store);
    UpdateService.instance.mockCurrentVersion = '1.1.0';
    asked = [];
    answer = active(true);
    PremiumService.clientForTesting = MockClient((request) async {
      expect(request.url.path, '/v1/purchases/verify');
      asked.add(jsonDecode(request.body) as Map<String, dynamic>);
      return answer;
    });
  });

  tearDown(() {
    premium.useForTesting(null);
    premium.isActive.value = false;
    PremiumService.clientForTesting = null;
    RemoteConfigService.instance.clearFallbackForTesting();
    Get.reset();
  });

  Future<bool> may(AppModule module, {String scope = ''}) async =>
      (await ModuleAccess.check(module, scope: scope)).isAllowed;

  group('Buying', () {
    test('turns ads off and is kept for the next start', () async {
      publish({});
      AdConsentService.instance.canRequestAds.value = true;
      expect(ThemeController.instance.isProThemesUnlocked, isFalse);
      expect(await premium.buy(PremiumPlan.lifetime), BuyResult.bought);
      expect(premium.isActive.value, isTrue);
      expect(store.finished, 1, reason: 'or Google gives the money back');
      expect(RemoteConfigService.instance.isAdsEnabled, isFalse);
      expect(ThemeController.instance.isProThemesUnlocked, isTrue);
      expect(asked.single['purchase_token'], 'receipt');
      expect(
          asked.single['install_id'],
          matches(RegExp(r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-'
              r'[89ab][0-9a-f]{3}-[0-9a-f]{12}$')));
      expect(LocalData.getFlag(SharedKey.premiumActive), isTrue);
      await premium.start();
      expect(premium.isActive.value, isTrue);
      expect(asked, hasLength(1), reason: 'the server is asked only once');
    });

    test('closing, waiting and a refused receipt give nothing', () async {
      store.result = StoreState.cancelled;
      expect(await premium.buy(PremiumPlan.lifetime), BuyResult.cancelled);
      store.result = StoreState.waiting;
      expect(await premium.buy(PremiumPlan.lifetime), BuyResult.waiting);
      expect(premium.isActive.value, isFalse);
      expect(asked, isEmpty);
      for (final refusal in [http.Response('', 400), active(false)]) {
        answer = refusal;
        store.result = StoreState.bought;
        expect(await premium.buy(PremiumPlan.lifetime), BuyResult.failed);
        expect(premium.isActive.value, isFalse);
      }
      expect(store.finished, 0);
    });

    test('a payment that arrives later starts it', () async {
      store.result = StoreState.waiting;
      await premium.buy(PremiumPlan.lifetime);
      store.tell(store.receipt(StoreState.bought));
      await pumpEventQueue();
      expect(premium.isActive.value, isTrue);
      expect(store.finished, 1);
    });

    test('works without the server, which hears of it later', () async {
      answer = http.Response('', 503);
      expect(await premium.buy(PremiumPlan.lifetime), BuyResult.bought);
      answer = active(true);
      await premium.start();
      expect(asked, hasLength(2));
      await premium.start();
      expect(asked, hasLength(2));
    });

    test('a refund ends it, no answer from the store does not', () async {
      await premium.buy(PremiumPlan.lifetime);
      store.isSilent = true;
      expect(await premium.restore(), isFalse);
      expect(premium.isActive.value, isTrue);
      store
        ..isSilent = false
        ..mine = [];
      expect(await premium.restore(), isTrue);
      expect(premium.isActive.value, isFalse);
      expect(LocalData.getFlag(SharedKey.premiumActive), isFalse);
    });

    test('"already owned" restores it', () async {
      store
        ..result = StoreState.failed
        ..mine = [store.receipt(StoreState.bought)];
      expect(await premium.buy(PremiumPlan.lifetime), BuyResult.bought);
    });
  });

  group('A plan that renews', () {
    final end = DateTime(2027, 1, 30, 10);
    void today(DateTime date) => PremiumService.now = () => date;

    setUp(() async {
      today(DateTime(2026, 12, 31));
      answer = active(true, until: end);
      expect(await premium.buy(PremiumPlan.monthly), BuyResult.bought);
      expect(asked.single['product_id'], 'codelock_premium_monthly');
    });

    test('is checked again after each paid period', () async {
      expect(premium.status!.until, end);
      expect(premium.status!.renews, isTrue);
      await premium.start();
      expect(asked, hasLength(1));
      today(end.add(const Duration(minutes: 1)));
      final next = DateTime(2027, 3, 1);
      answer = active(true, until: next);
      await premium.start();
      expect(asked, hasLength(2));
      expect(premium.status!.until, next);
    });

    test('stays after cancelling and ends when Google says so', () async {
      store.mine = [
        store.receipt(StoreState.bought,
            plan: PremiumPlan.monthly, renews: false)
      ];
      await premium.start();
      expect(premium.isActive.value, isTrue);
      expect(premium.status!.renews, isFalse);
      today(end.add(const Duration(minutes: 1)));
      answer = active(false);
      await premium.start();
      expect(premium.isActive.value, isFalse);
      expect(premium.status, isNull);
      store.mine = [];
      await premium.start();
      expect(premium.isActive.value, isFalse);
    });

    test('ends 3 days late when nobody can be asked', () async {
      store.isSilent = true;
      today(end.add(const Duration(days: 2)));
      await premium.start();
      expect(premium.isActive.value, isTrue);
      today(end.add(const Duration(days: 4)));
      await premium.start();
      expect(premium.isActive.value, isFalse);
    });

    test('goes on when only the server is silent', () async {
      today(end.add(const Duration(days: 9)));
      answer = http.Response('', 503);
      await premium.start();
      expect(premium.isActive.value, isTrue);
    });

    test('gives way to Lifetime, with a warning while it renews', () async {
      answer = active(true);
      expect(await premium.buy(PremiumPlan.lifetime), BuyResult.bought);
      expect(premium.status!.plan, PremiumPlan.lifetime);
      expect(premium.status!.until, isNull);
      expect(premium.status!.other, PremiumPlan.monthly);
      await premium.start();
      expect(premium.status!.other, PremiumPlan.monthly);
      store.tell(store.mine.first);
      await pumpEventQueue();
      expect(premium.status!.plan, PremiumPlan.lifetime);
      store.mine = [store.mine.last];
      await premium.start();
      expect(premium.status!.other, isNull);
    });
  });

  group('Limits', () {
    test('of the plan: free, then videos, then only Lifetime', () async {
      expect(await may(AppModule.newRecord), isTrue);
      expect(await may(AppModule.numberChange), isFalse);
      for (int videos = 0; videos <= 3; videos++) {
        expect(await may(AppModule.newCategory), isTrue);
        await ModuleAccess.use(AppModule.newCategory);
        final check = await ModuleAccess.check(AppModule.newCategory);
        expect(check.isAllowed, isFalse);
        expect(check.adsLeft, videos < 3 ? 1 : 0);
        if (videos < 3) await ModuleAccess.adWatched(AppModule.newCategory);
      }
      await premium.buy(PremiumPlan.lifetime);
      for (final module in AppModule.values) {
        expect(await may(module), isTrue, reason: module.key);
      }
    });

    test('fields are counted for each category', () async {
      Future<bool> next(int pending, String scope) async =>
          (await ModuleAccess.check(AppModule.newField,
                  scope: scope, pending: pending))
              .isAllowed;
      expect(await next(2, ModuleAccess.unsaved), isTrue);
      expect(await next(3, ModuleAccess.unsaved), isFalse);
      await ModuleAccess.adWatched(AppModule.newField,
          scope: ModuleAccess.unsaved);
      expect(await next(3, ModuleAccess.unsaved), isTrue);
      await ModuleAccess.categorySaved('A', ['1', '2', '3', '4']);
      expect(await next(0, 'A'), isFalse);
      expect(
          (await ModuleAccess.check(AppModule.newField,
                  scope: 'A', removed: ['1']))
              .isAllowed,
          isTrue);
      expect(await next(2, 'B'), isTrue);
      expect(await next(3, ModuleAccess.unsaved), isFalse,
          reason: 'the video went with category A');
      expect(await may(AppModule.newCategory), isFalse);
    });

    test('a backup is free again after the days of the panel', () async {
      publish({
        'backup_export': {
          'access': 'limited', 'free': 1, 'per_ad': 1, 'reset_days': 7,
        },
      });
      final start = DateTime(2026, 12, 30);
      ModuleAccess.now = () => start;
      await ModuleAccess.use(AppModule.backup);
      final check = await ModuleAccess.check(AppModule.backup);
      expect(check.isAllowed, isFalse);
      expect(check.freeAgainInDays, 7);
      ModuleAccess.now = () => start.add(const Duration(days: 6, hours: 23));
      expect((await ModuleAccess.check(AppModule.backup)).freeAgainInDays, 1);
      ModuleAccess.now = () => start.add(const Duration(days: 7));
      expect(await may(AppModule.backup), isTrue);
    });

    test('follow the admin panel', () async {
      publish({
        'new_record': {'access': 'limited', 'free': 2, 'per_ad': 5},
        'new_category': {'access': 'free'},
        'backup_export': {'access': 'premium'},
      });
      await ModuleAccess.use(AppModule.newRecord);
      expect(await may(AppModule.newRecord), isTrue);
      await ModuleAccess.use(AppModule.newRecord);
      expect(await may(AppModule.newRecord), isFalse);
      await ModuleAccess.adWatched(AppModule.newRecord);
      for (int i = 0; i < 5; i++) {
        expect(await may(AppModule.newRecord), isTrue);
        await ModuleAccess.use(AppModule.newRecord);
      }
      expect(await may(AppModule.newRecord), isFalse);
      await ModuleAccess.use(AppModule.newCategory);
      expect(await may(AppModule.newCategory), isTrue);
      expect(await may(AppModule.backup), isFalse);
      expect(await may(AppModule.numberChange), isFalse,
          reason: 'not published, so as the app came');
    });

    test('open with a video, with Premium or with both, as the panel says',
        () async {
      Map<String, dynamic> rule(String unlock) => {
            'new_category': {
              'access': 'limited', 'free': 0, 'per_ad': 1,
              'unlock': unlock, 'ads_needed': 2, 'max_ads': 3,
            }
          };
      publish(rule('premium'));
      expect((await ModuleAccess.check(AppModule.newCategory)).adsLeft, 0);
      publish(rule('ad'));
      expect((await ModuleAccess.check(AppModule.newCategory)).adsLeft, 2);
      await ModuleAccess.adWatched(AppModule.newCategory);
      expect(await may(AppModule.newCategory), isFalse);
      expect((await ModuleAccess.check(AppModule.newCategory)).adsLeft, 1);
      await ModuleAccess.adWatched(AppModule.newCategory);
      expect(await may(AppModule.newCategory), isTrue);
      await ModuleAccess.use(AppModule.newCategory);
      expect((await ModuleAccess.check(AppModule.newCategory)).adsLeft, 0,
          reason: 'a third video alone would give nothing');
    });

    test('lock the categories of the panel, never one with records', () {
      const cars = 'F_1504088646698269', tax = 'F_1504089494579229';
      bool locked(String id, {bool hasRecords = false}) =>
          ModuleAccess.isCategoryLocked(id, hasRecords: hasRecords);
      expect([locked(cars), locked(tax)], [false, true]);
      expect(locked(tax, hasRecords: true), isFalse);
      RemoteConfigService.instance
          .setFallbackJsonForTesting(jsonEncode({'locked_categories': [cars]}));
      expect([locked(cars), locked(tax)], [true, false]);
      ModuleAccess.adWatched(AppModule.lockedCategory, scope: cars);
      expect(locked(cars), isFalse);
      RemoteConfigService.instance.setFallbackJsonForTesting(jsonEncode({
        'module_access': {'locked_category': {'access': 'free'}}
      }));
      expect(locked(tax), isFalse);
      RemoteConfigService.instance.clearFallbackForTesting();
      premium.isActive.value = true;
      expect(locked(tax), isFalse);
    });

    test('a locked category can ask for its videos at each opening', () async {
      const tax = 'F_1504089494579229';
      bool locked({bool hasRecords = false}) =>
          ModuleAccess.isCategoryLocked(tax, hasRecords: hasRecords);
      Map<String, dynamic> rule(bool isEveryTime, [String unlock = 'both']) => {
            'locked_category': {
              'access': 'limited', 'free': 0, 'per_ad': 1, 'ads_needed': 2,
              'unlock': unlock, 'every_time': isEveryTime, 'reset_days': 1,
            }
          };
      publish(rule(true));
      expect(locked(), isTrue);
      expect(locked(hasRecords: true), isFalse, reason: 'from before the lock');
      await ModuleAccess.categoryOpened(tax);
      expect(locked(hasRecords: true), isFalse, reason: 'and it stays so');
      for (int time = 0; time < 2; time++) {
        await ModuleAccess.adWatched(AppModule.lockedCategory, scope: tax);
        expect(locked(), isTrue);
        await ModuleAccess.adWatched(AppModule.lockedCategory, scope: tax);
        expect(locked(), isFalse);
        await ModuleAccess.categoryOpened(tax);
        expect([locked(), locked(hasRecords: true)], [true, true]);
      }
      publish(rule(true, 'premium'));
      expect(locked(hasRecords: true), isFalse);
      publish(rule(false));
      expect(locked(), isFalse, reason: 'watched once is enough again');
      publish(rule(true));
      premium.isActive.value = true;
      expect(locked(), isFalse);
    });

    test('are not used on iPhone, where Lifetime is not sold', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(await may(AppModule.numberChange), isTrue);
      debugDefaultTargetPlatformOverride = null;
    });

    test('count only what is still in the vault', () async {
      final folder = await Directory.systemTemp.createTemp('limits');
      await Directory('${folder.path}/app_data').create();
      await File('assets/Pocket.sqlite')
          .copy('${folder.path}/app_data/Pocket.sqlite');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'),
              (_) async => folder.path);
      final database = await DataBaseHelper().dataBase;
      expect(await may(AppModule.restore), isTrue);
      await ModuleAccess.use(AppModule.restore);
      expect(await may(AppModule.restore), isTrue, reason: 'the vault is empty');
      await database.insert(Tables.titles, {'TITLE_ID': 'mine', 'CAT_ID': 'c', 'TITLE_NAME': 'Mine', 'OPENED_COUNT': '0'});
      expect(await may(AppModule.restore), isFalse);
      await ModuleAccess.use(AppModule.business, ids: ['mine']);
      expect(await may(AppModule.business), isFalse);
      await database.delete(Tables.titles);
      expect(await may(AppModule.business), isTrue);
      await DataBaseHelper().close();
      await folder.delete(recursive: true);
      // The next test must not look for a vault in the deleted folder.
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'), null);
    });
  });

  group('Screens', () {
    int opened = 0;

    Future<void> show(WidgetTester tester, AppModule module) async {
      opened = 0;
      await tester.pumpWidget(GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  openModule(context, module, onAllowed: () => opened++),
              child: const Text('go'),
            ),
          ),
        ),
      ));
    }

    Future<void> tap(WidgetTester tester, Object what) async {
      final finder = what is Key ? find.byKey(what) : find.text('$what');
      await tester.ensureVisible(finder);
      await tester.tap(finder);
      await tester.pumpAndSettle();
      SingletonTimer().stopTimer();
    }

    const watch = Key('gate_watch_ad'), lifetime = Key('gate_premium');

    testWidgets('a video opens the module once more', (tester) async {
      await show(tester, AppModule.newCategory);
      await tap(tester, 'go');
      expect(opened, 1);
      await ModuleAccess.use(AppModule.newCategory);
      await tap(tester, 'go');
      expect(find.text('You have used your free categories'), findsOneWidget);
      await tap(tester, const Key('gate_not_now'));
      expect(opened, 1);
      ads.isWatched = false;
      await tap(tester, 'go');
      await tap(tester, watch);
      expect(opened, 1);
      expect(find.textContaining('No video could be loaded'), findsOneWidget);
      ads.isWatched = true;
      await tap(tester, 'go');
      await tap(tester, watch);
      expect(opened, 2);
      expect(ads.shown, 2);
    });

    testWidgets('with a video every time, each opening asks again',
        (tester) async {
      publish({
        'locked_category': {
          'access': 'limited', 'free': 0, 'per_ad': 1, 'every_time': true,
        }
      });
      const tax = 'F_1504089494579229';
      opened = 0;
      await tester.pumpWidget(GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openModule(context, AppModule.lockedCategory,
                  scope: tax, name: 'Tax', onAllowed: () => opened++),
              child: const Text('go'),
            ),
          ),
        ),
      ));
      // The vault is asked for records in real time.
      Future<void> tapUntil(Object what, bool Function() isDone) async {
        await tap(tester, what);
        for (int i = 0; i < 100 && !isDone(); i++) {
          await tester.runAsync(
              () => Future.delayed(const Duration(milliseconds: 50)));
          await tester.pumpAndSettle();
        }
      }

      bool isAsked() => find.byKey(watch).evaluate().isNotEmpty;
      for (int time = 1; time <= 3; time++) {
        await tapUntil('go', isAsked);
        expect(find.textContaining('each time you open it'), findsOneWidget);
        await tapUntil(watch, () => opened == time);
        expect([opened, ads.shown], [time, time]);
      }
      await tapUntil('go', isAsked);
      await tap(tester, const Key('gate_not_now'));
      expect(opened, 3);
    });

    testWidgets('without internet saved records are not kept from the user',
        (tester) async {
      publish({
        'locked_category': {
          'access': 'limited', 'free': 0, 'per_ad': 1, 'every_time': true,
        }
      });
      const tax = 'F_1504089494579229';
      late Directory folder;
      await tester.runAsync(() async {
        folder = await Directory.systemTemp.createTemp('records');
        await Directory('${folder.path}/app_data').create();
        await File('assets/Pocket.sqlite')
            .copy('${folder.path}/app_data/Pocket.sqlite');
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
                const MethodChannel('plugins.flutter.io/path_provider'),
                (_) async => folder.path);
        await (await DataBaseHelper().dataBase).insert(Tables.titles, {
          'TITLE_ID': 'mine', 'CAT_ID': tax, 'TITLE_NAME': 'Mine',
          'OPENED_COUNT': '0',
        });
        await ModuleAccess.adWatched(AppModule.lockedCategory, scope: tax);
        await ModuleAccess.categoryOpened(tax);
        final check =
            await ModuleAccess.check(AppModule.lockedCategory, scope: tax);
        expect([check.isAllowed, check.hasRecords], [false, true]);
      });
      int opens = 0;
      await tester.pumpWidget(GetMaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => openModule(context, AppModule.lockedCategory,
                  scope: tax, name: 'Tax', onAllowed: () => opens++),
              child: const Text('go'),
            ),
          ),
        ),
      ));
      Future<void> waitFor(bool Function() isDone) async {
        for (int i = 0; i < 100 && !isDone(); i++) {
          await tester.runAsync(
              () => Future.delayed(const Duration(milliseconds: 50)));
          await tester.pumpAndSettle();
        }
      }

      ads.isWatched = false;
      await tap(tester, 'go');
      await waitFor(() => find.byKey(watch).evaluate().isNotEmpty);
      await tap(tester, watch);
      expect(opens, 1, reason: 'the video could not be loaded');
      ads.isOn = false;
      await tap(tester, 'go');
      await waitFor(() => opens == 2);
      expect(opens, 2, reason: 'not only for money');
      await tester.runAsync(() async {
        await DataBaseHelper().close();
        await folder.delete(recursive: true);
      });
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'), null);
    });

    testWidgets('two videos are counted one by one', (tester) async {
      publish({
        'new_category': {
          'access': 'limited', 'free': 0, 'per_ad': 1, 'ads_needed': 2,
          'unlock': 'ad',
        }
      });
      await show(tester, AppModule.newCategory);
      await tap(tester, 'go');
      expect(find.text('Watch video 1 of 2'), findsOneWidget);
      expect(find.byKey(lifetime), findsNothing);
      await tap(tester, watch);
      expect(opened, 0);
      expect(find.textContaining('1 of 2 videos watched'), findsOneWidget);
      await tap(tester, watch);
      expect(opened, 1);
    });

    testWidgets('with Premium hidden a video opens everything', (tester) async {
      RemoteConfigService.instance.setFallbackJsonForTesting(jsonEncode({
        'is_ads_enabled_android': true,
        'is_premium_visible': false,
      }));
      expect(PremiumService.isShown, isFalse);
      await show(tester, AppModule.numberChange);
      await tap(tester, 'go');
      expect(find.byKey(lifetime), findsNothing);
      await tap(tester, watch);
      expect(opened, 1);
      await ModuleAccess.use(AppModule.numberChange);
      ads.isOn = false;
      await tap(tester, 'go');
      expect(opened, 2, reason: 'nothing else could open it');
      premium.isActive.value = true;
      expect(PremiumService.isShown, isTrue, reason: 'a buyer keeps it');
    });

    testWidgets('without video ads only Lifetime is offered', (tester) async {
      ads.isOn = false;
      await ModuleAccess.use(AppModule.newCategory);
      await show(tester, AppModule.newCategory);
      await tap(tester, 'go');
      expect(find.byKey(watch), findsNothing);
      expect(find.byKey(lifetime), findsOneWidget);
    });

    testWidgets('buying from the popup opens the module', (tester) async {
      await show(tester, AppModule.numberChange);
      await tap(tester, 'go');
      expect(find.byKey(watch), findsNothing);
      await tap(tester, lifetime);
      await tap(tester, 'Get Lifetime for ₹999.00');
      expect(find.text('You have Premium'), findsOneWidget);
      expect(find.byKey(const Key('premium_buy')), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      Get.back();
      await tester.pumpAndSettle();
      expect(opened, 1);
    });

    testWidgets('tells what the buy button leads to', (tester) async {
      final events = <String>[];
      AnalyticsService.onEventForTesting = events.add;
      addTearDown(() => AnalyticsService.onEventForTesting = null);
      await ModuleAccess.use(AppModule.newCategory);
      await show(tester, AppModule.newCategory);
      store.result = StoreState.cancelled;
      await tap(tester, 'go');
      expect(events, isEmpty, reason: 'only locked categories are counted');
      await tap(tester, lifetime);
      await tap(tester, 'Get Lifetime for ₹999.00');
      store.result = StoreState.bought;
      await tap(tester, 'Get Lifetime for ₹999.00');
      expect(events, [
        'premium_buy_tap',
        'premium_buy_cancelled',
        'premium_buy_tap',
        'premium_buy_bought',
      ]);
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('a plan that renews is shown with its end, and upgraded',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final end = DateTime.now().add(const Duration(days: 30));
      store.pricesNow = {
        PremiumPlan.monthly: '₹99.00',
        PremiumPlan.lifetime: '₹999.00',
      };
      answer = active(true, until: end);
      await premium.buy(PremiumPlan.monthly);
      await tester.pump(const Duration(seconds: 3));
      Widget screen() => GetMaterialApp(
            key: UniqueKey(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.6)),
              child: child!,
            ),
            home: const PremiumScreen(),
          );
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      expect(
          find.textContaining('Monthly plan. It renews on '
              '${DateFormat('d MMM yyyy').format(end)}.'),
          findsOneWidget);
      expect(find.byKey(const Key('premium_manage')), findsOneWidget);
      expect(find.byKey(const Key('premium_buy')), findsNothing);
      answer = active(true);
      await premium.buy(PremiumPlan.lifetime);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpWidget(screen());
      await tester.pumpAndSettle();
      expect(find.textContaining('Your Monthly plan still renews'),
          findsOneWidget);
      expect(find.byKey(const Key('premium_buy')), findsNothing);
    });

    testWidgets('the Lifetime screen fits a small phone with big text',
        (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      store.pricesNow = {};
      await tester.pumpWidget(GetMaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: const PremiumScreen(),
      ));
      await tester.pumpAndSettle();
      store.pricesNow = {PremiumPlan.lifetime: '₹999.00'};
      await tap(tester, 'Not available now. Try again');
      expect(find.text('Get Lifetime for ₹999.00'), findsOneWidget);
      // The letters tests are drawn with are twice as wide as real ones, so the
      // message would be taller than the phone.
      await tester.runAsync(() async {
        final font = File('${Platform.environment['FLUTTER_ROOT']}'
            '/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf');
        final bytes = await font.readAsBytes();
        await (FontLoader('Roboto')
              ..addFont(Future.value(ByteData.view(bytes.buffer))))
            .load();
      });
      await tap(tester, const Key('premium_restore'));
      expect(find.textContaining('No purchase was found'), findsOneWidget);
    });
  });
}
