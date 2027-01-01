import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/core/utils/lifecycle.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen_controller.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_binding.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/modules/settings/setting_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SilentAdService extends GetxService implements AdService {
  @override
  bool isShowingAd = false;

  @override
  bool isIntentSuppressed = false;

  @override
  bool get wasAdRecentlyDismissed => false;

  @override
  bool get isBannerEnabled => false;

  @override
  bool get isNativeEnabled => false;

  @override
  bool isScreenAdEnabled(String? screenName, String adType) => false;

  @override
  String get bannerAdUnitId => '';

  @override
  String get nativeAdUnitId => '';

  @override
  bool get isNativeCircuitBreakerActive => false;

  @override
  void triggerNativeCircuitBreaker() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeBankFormDb implements AppDataBase {
  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    if (table == Tables.catMain) {
      return [
        {
          'CAT_ID': 'cat_bank',
          'CAT_IMG': 'i1',
          'CAT_NAME': 'Bank Accounts',
          'OPENED_COUNT': '0',
        },
      ];
    }
    if (table == Tables.subCat) {
      return [
        {
          'CAT_ID': 'cat_bank',
          'SUB_ID': 'sub_acc',
          'SUB_NAME': 'Account Number',
          'SUB_FIELD_TYPE': '0',
          'IS_MANDATORY': '0',
        },
      ];
    }
    return <Map<String, dynamic>>[];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const adsChannelName = 'plugins.flutter.io/google_mobile_ads';
  const localAuthChannelName = 'plugins.flutter.io/local_auth';

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      SharedKey.password: '1234',
      SharedKey.pass: false,
      SharedKey.isLogin: true,
      SharedKey.sec: 30.0,
    });
    await LocalData.init();
    await LanguageScreenController().getLanguages();
    await ThemeController.instance.resetToDefault();
    RemoteConfigService.instance.clearFallbackForTesting();
    BiometricService.instance.resetForTesting();
    isAdShown = false;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, (ByteData? message) async {
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(localAuthChannelName),
            (MethodCall call) async {
      switch (call.method) {
        case 'getAvailableBiometrics':
          return <String>[];
        case 'isDeviceSupported':
          return false;
        default:
          return null;
      }
    });
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    BiometricService.instance.resetForTesting();
    MasterPassword.resetLockVisibilityForTesting();
    isAdShown = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel(localAuthChannelName), null);
    RemoteConfigService.instance.clearFallbackForTesting();
    await ThemeController.instance.resetToDefault();
    Get.reset();
  });

  test('LocalData auto-lock flag defaults to true and preserves interval',
      () async {
    expect(LocalData.getIsAutoLockEnabled, isTrue);
    expect(LocalData.getIsSec, 30.0);

    await LocalData.setIsAutoLockEnabled(false);
    expect(LocalData.getIsAutoLockEnabled, isFalse);
    expect(LocalData.getIsSec, 30.0);

    await LocalData.setIsAutoLockEnabled(true);
    expect(LocalData.getIsAutoLockEnabled, isTrue);
    expect(LocalData.getIsSec, 30.0);
  });

  testWidgets(
      'SingletonTimer does not lock inside app when auto-lock timer is OFF, and locks when ON',
      (WidgetTester tester) async {
    await LocalData.setIsSec(10.0);
    await LocalData.setIsAutoLockEnabled(false);

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.HomeScreen,
        getPages: [
          GetPage(
            name: AppRoutes.HomeScreen,
            page: () => const Scaffold(body: Text('Inside Vault')),
          ),
          GetPage(
            name: AppRoutes.MasterPassword,
            page: () => const Scaffold(body: Text('Vault Locked')),
          ),
        ],
      ),
    );
    await tester.pump();

    SingletonTimer().startTimer();
    detectOnTap();

    // Even after 2 minutes idle inside the app, it stays unlocked when timer is OFF
    await tester.pump(const Duration(seconds: 120));
    expect(find.text('Inside Vault'), findsOneWidget);
    expect(find.text('Vault Locked'), findsNothing);

    // Turning timer back ON restores inactivity lock after configured interval
    await LocalData.setIsAutoLockEnabled(true);
    SingletonTimer().startTimer();
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();

    expect(find.text('Vault Locked'), findsOneWidget);
  });

  testWidgets('a full-screen ad holds off the lock, but not for ever',
      (WidgetTester tester) async {
    await LocalData.setIsSec(10.0);
    final ads = Get.put<AdService>(_SilentAdService());
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.HomeScreen,
        getPages: [
          GetPage(
            name: AppRoutes.HomeScreen,
            page: () => const Scaffold(body: Text('Inside Vault')),
          ),
          GetPage(
            name: AppRoutes.MasterPassword,
            page: () => const Scaffold(body: Text('Vault Locked')),
          ),
        ],
      ),
    );
    await tester.pump();

    ads.isShowingAd = true;
    await LocalData.markAdShowing(
        adType: 'rewarded', screenName: 'theme_screen', unitId: 'x');
    SingletonTimer().startTimer();
    await tester.pump(const Duration(seconds: 28));
    expect(find.text('Vault Locked'), findsNothing);

    // The user gets the full time again after the ad, and no more than that.
    ads.isShowingAd = false;
    SingletonTimer().restartAfterAd();
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Vault Locked'), findsNothing);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text('Vault Locked'), findsOneWidget);

    // Closing an ad over the lock starts nothing.
    SingletonTimer().restartAfterAd();
    Get.back();
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 30));
    expect(find.text('Vault Locked'), findsNothing);

    // A phone left with an ad open still locks.
    ads.isShowingAd = true;
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setInt(
        SharedKey.activeAdStartTime,
        DateTime.now()
            .subtract(const Duration(minutes: 3))
            .millisecondsSinceEpoch);
    SingletonTimer().startTimer();
    await tester.pump(const Duration(seconds: 11));
    await tester.pumpAndSettle();
    expect(find.text('Vault Locked'), findsOneWidget);
  });

  testWidgets(
      'AppLifecycleObserver still locks on background and resume when auto-lock timer is OFF',
      (WidgetTester tester) async {
    Get.put<AdService>(_SilentAdService());
    await LocalData.setIsLogin(true);
    await LocalData.setIsAutoLockEnabled(false);

    final observer = AppLifecycleObserver();
    expect(observer.isFirstTime, isTrue);

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.HomeScreen,
        getPages: [
          GetPage(
            name: AppRoutes.HomeScreen,
            page: () => const Scaffold(body: Text('Inside Vault')),
          ),
          GetPage(
            name: AppRoutes.MasterPassword,
            page: () => const Scaffold(body: Text('Vault Locked On Resume')),
          ),
          GetPage(
            name: AppRoutes.StartScreen,
            page: () => const Scaffold(body: Text('Start Screen')),
          ),
        ],
      ),
    );
    await tester.pump();

    expect(find.text('Inside Vault'), findsOneWidget);

    // Move app to background, then return to foreground
    observer.didChangeAppLifecycleState(AppLifecycleState.paused);
    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text('Vault Locked On Resume'), findsOneWidget);
    expect(Get.currentRoute, AppRoutes.MasterPassword);

    // Unmount widget tree before NetworkSecurityService finishes its 4s lookup timeout
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });

  for (final isFreshStart in [false, true]) {
    testWidgets(
        'locks when the phone was left during an ad that has closed'
        '${isFreshStart ? ', right after a fresh start' : ''}',
        (WidgetTester tester) async {
      Get.put<AdService>(_SilentAdService());
      await LocalData.setIsLogin(true);
      await LocalData.setIsAutoLockEnabled(false);
      int millisAway = 300;
      const channel = MethodChannel('com.neev.codelock/security');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel,
          (call) async => call.method == 'takeTimeAway' ? millisAway : null);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      await tester.pumpWidget(GetMaterialApp(
        initialRoute: AppRoutes.HomeScreen,
        getPages: [
          GetPage(
            name: AppRoutes.HomeScreen,
            page: () => const Scaffold(body: Text('Inside Vault')),
          ),
          GetPage(
            name: AppRoutes.MasterPassword,
            page: () => const Scaffold(body: Text('Locked')),
          ),
        ],
      ));
      await tester.pump();
      // The app was locked and opened before, and the pause came during the ad,
      // so it was not noted.
      final observer = AppLifecycleObserver()..isFirstTime = isFreshStart;
      isAdShown = !isFreshStart;
      if (!isFreshStart) {
        observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
        await tester.pumpAndSettle();
        expect(find.text('Inside Vault'), findsOneWidget);
      }

      millisAway = 5000;
      observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(find.text('Locked'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 10));
    });
  }

  testWidgets(
      'Settingscreen toggles auto-lock timer OFF and ON cleanly without overflow',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put<AdService>(_SilentAdService());
    await LocalData.setIsSec(30.0);
    await LocalData.setIsAutoLockEnabled(true);

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.SettingScreen,
        getPages: [
          GetPage(
            name: AppRoutes.SettingScreen,
            page: () => Settingscreen(),
          ),
          GetPage(
            name: AppRoutes.MasterPassword,
            page: () => const Scaffold(body: Text('Locked Screen')),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('auto_lock_timer_switch')), findsOneWidget);
    expect(find.byKey(const Key('auto_lock_interval_slider')), findsOneWidget);
    expect(find.byKey(const Key('auto_lock_interval_badge')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('auto_lock_interval_badge')),
        matching: find.text('30s'),
      ),
      findsOneWidget,
    );
    expect(find.text('Lock app after 30s of inactivity'), findsOneWidget);

    // Scroll to the switch and turn inactivity timer OFF
    final switchFinder = find.byKey(const Key('auto_lock_timer_switch'));
    await tester.ensureVisible(switchFinder);
    await tester.pump();
    await tester.tap(switchFinder);
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(LocalData.getIsAutoLockEnabled, isFalse);
    expect(find.byKey(const Key('auto_lock_interval_slider')), findsNothing);
    expect(
      find.text('Timer off • Locks on background or close'),
      findsOneWidget,
    );

    // Sitting idle for 60s on Settings does NOT trigger lock when timer is OFF
    await tester.pump(const Duration(seconds: 60));
    expect(find.text('Locked Screen'), findsNothing);

    // Turn timer back ON and verify 30s interval is preserved
    await tester.ensureVisible(switchFinder);
    await tester.pump();
    await tester.tap(switchFinder);
    await tester.pump();

    expect(LocalData.getIsAutoLockEnabled, isTrue);
    expect(find.byKey(const Key('auto_lock_interval_slider')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('auto_lock_interval_badge')),
        matching: find.text('30s'),
      ),
      findsOneWidget,
    );
    SingletonTimer().stopTimer();
  });

  testWidgets(
      'Background resume lock preserves Infoaddvalue unsaved details, blocks Back bypass, and avoids double-pushing',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put<AdService>(_SilentAdService());
    await LocalData.setIsLogin(true);
    await LocalData.setIsBiometric(false);
    await LocalData.setIsPass(false);
    await LocalData.setIsAutoLockEnabled(true);
    await LocalData.setIsSec(15.0);

    final observer = AppLifecycleObserver();
    observer.isFirstTime = false;

    final formCtrl = Get.put(
      InfoAddValueScreenController(
        appDataBase: _FakeBankFormDb(),
        initialArgs: {'catId': 'cat_bank', 'catName': 'Bank Accounts'},
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.Infoaddvalue,
        getPages: [
          GetPage(
            name: AppRoutes.Infoaddvalue,
            page: () => Infoaddvalue(),
          ),
          GetPage(
            name: AppRoutes.MasterPassword,
            page: () => const MasterPassword(),
            binding: MasterPasswordScreenBinding(),
          ),
          GetPage(
            name: AppRoutes.HomeScreen,
            page: () => const Scaffold(body: Text('Home Fallback')),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    // Type bank details on InfoAddValueScreen before moving to background
    final infoFields = find.descendant(
      of: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == 'Info_textField',
      ),
      matching: find.byType(TextField),
    );
    await tester.enterText(infoFields.at(0), 'sbi');
    await tester.enterText(infoFields.at(1), '1234567890');
    await tester.pump();

    expect(formCtrl.titleController.text, 'Sbi');
    expect(formCtrl.dataIn[0].controller?.text, '1234567890');

    // Move app to background, then resume -> locks with MasterPassword overlay
    observer.didChangeAppLifecycleState(AppLifecycleState.paused);
    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));

    expect(MasterPassword.isLockVisible, isTrue);
    expect(find.byType(MasterPassword), findsOneWidget);
    expect(Get.currentRoute, AppRoutes.MasterPassword);

    // System Back cannot bypass MasterPassword; it opens Exit dialog instead
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text('Exit CodeLock?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(MasterPassword), findsOneWidget);

    // Returning from background again while already locked does not stack another MasterPassword
    observer.didChangeAppLifecycleState(AppLifecycleState.paused);
    observer.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.byType(MasterPassword), findsOneWidget);

    // Unlock with PIN -> pops right back to Infoaddvalue with typed details intact
    for (final digit in ['1', '2', '3', '4']) {
      await tester.tap(find.text(digit));
    }
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 450));

    expect(MasterPassword.isLockVisible, isFalse);
    expect(find.byType(Infoaddvalue), findsOneWidget);
    expect(find.text('Home Fallback'), findsNothing);
    expect(formCtrl.titleController.text, 'Sbi');
    expect(formCtrl.dataIn[0].controller?.text, '1234567890');

    SingletonTimer().stopTimer();
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets(
      'SingletonTimer inactivity lock preserves Infoaddvalue details across multiple lock cycles',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put<AdService>(_SilentAdService());
    await LocalData.setIsLogin(true);
    await LocalData.setIsBiometric(false);
    await LocalData.setIsPass(false);
    await LocalData.setIsAutoLockEnabled(true);
    await LocalData.setIsSec(15.0);

    final formCtrl = Get.put(
      InfoAddValueScreenController(
        appDataBase: _FakeBankFormDb(),
        initialArgs: {'catId': 'cat_bank', 'catName': 'Bank Accounts'},
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.Infoaddvalue,
        getPages: [
          GetPage(
            name: AppRoutes.Infoaddvalue,
            page: () => Infoaddvalue(),
          ),
          GetPage(
            name: AppRoutes.MasterPassword,
            page: () => const MasterPassword(),
            binding: MasterPasswordScreenBinding(),
          ),
          GetPage(
            name: AppRoutes.HomeScreen,
            page: () => const Scaffold(body: Text('Home Fallback')),
          ),
        ],
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final infoFields = find.descendant(
      of: find.byWidgetPredicate(
        (w) => w.runtimeType.toString() == 'Info_textField',
      ),
      matching: find.byType(TextField),
    );
    await tester.enterText(infoFields.at(0), 'sbi');
    await tester.enterText(infoFields.at(1), '1234567890');
    await tester.pump();

    for (var cycle = 0; cycle < 2; cycle++) {
      await tester.pump(const Duration(seconds: 16));
      await tester.pump(const Duration(milliseconds: 450));
      expect(MasterPassword.isLockVisible, isTrue);
      expect(find.byType(MasterPassword), findsOneWidget);

      for (final digit in ['1', '2', '3', '4']) {
        await tester.tap(find.text(digit));
      }
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 450));

      expect(MasterPassword.isLockVisible, isFalse);
      expect(find.byType(Infoaddvalue), findsOneWidget);
      expect(formCtrl.titleController.text, 'Sbi');
      expect(formCtrl.dataIn[0].controller?.text, '1234567890');
    }

    SingletonTimer().stopTimer();
  });
}
