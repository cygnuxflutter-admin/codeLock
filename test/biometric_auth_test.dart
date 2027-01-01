import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/core/utils/lifecycle.dart';
import 'package:code_lock/app/modules/home/home_screen.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_binding.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_controller.dart';
import 'package:code_lock/app/modules/settings/setting_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/modules/home/widgets/biometric_suggestion_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:local_auth/local_auth.dart';
// ignore: depend_on_referenced_packages
import 'package:local_auth_platform_interface/local_auth_platform_interface.dart'
    show LocalAuthPlatform;
import 'package:shared_preferences/shared_preferences.dart';

class _FakeVaultDb implements AppDataBase {
  _FakeVaultDb({
    required this.catRows,
    required this.titleRows,
  });

  final List<Map<String, dynamic>> catRows;
  final List<Map<String, dynamic>> titleRows;

  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    switch (table) {
      case Tables.catMain:
        return catRows.map((e) => Map<String, dynamic>.from(e)).toList();
      case Tables.titles:
        return titleRows.map((e) => Map<String, dynamic>.from(e)).toList();
      case Tables.descriptions:
        return <Map<String, dynamic>>[];
      default:
        return <Map<String, dynamic>>[];
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAdService extends GetxService implements AdService {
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
  void onActionClick({String? screenName, required VoidCallback onProceed}) {
    onProceed();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AndroidLocalAuth extends LocalAuthPlatform {
  List<BiometricType> enrolled = [];

  @override
  Future<bool> deviceSupportsBiometrics() async => true;

  @override
  Future<bool> isDeviceSupported() async => true;

  @override
  Future<List<BiometricType>> getEnrolledBiometrics() async => enrolled;
}

class _MockLocalAuthChannel {
  List<String> enrolled = <String>['fingerprint'];
  bool deviceSupported = true;
  bool authResult = true;
  PlatformException? authException;
  int authenticateCalls = 0;
  Map<Object?, Object?>? lastAuthArgs;

  void install() {
    const channel = MethodChannel('plugins.flutter.io/local_auth');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      switch (call.method) {
        case 'getAvailableBiometrics':
          return enrolled;
        case 'isDeviceSupported':
          return deviceSupported;
        case 'authenticate':
          authenticateCalls++;
          lastAuthArgs = call.arguments as Map<Object?, Object?>?;
          if (authException != null) {
            throw authException!;
          }
          return authResult;
        case 'stopAuthentication':
          return true;
        default:
          return null;
      }
    });
  }

  static void uninstall() {
    const channel = MethodChannel('plugins.flutter.io/local_auth');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const adsChannelName = 'plugins.flutter.io/google_mobile_ads';
  late _MockLocalAuthChannel mockLocalAuth;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      // The Premium screen was there today.
      SharedKey.paywallShownAt: '${DateTime.now().millisecondsSinceEpoch}',
      SharedKey.password: '1234',
      SharedKey.pass: false,
      SharedKey.isLogin: true,
    });
    await LocalData.init();
    await LanguageScreenController().getLanguages();
    await ThemeController.instance.resetToDefault();
    RemoteConfigService.instance.clearFallbackForTesting();
    BiometricService.instance.resetForTesting();

    mockLocalAuth = _MockLocalAuthChannel()..install();

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, (ByteData? message) async {
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    });
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    BiometricService.instance.resetForTesting();
    _MockLocalAuthChannel.uninstall();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, null);
    RemoteConfigService.instance.clearFallbackForTesting();
    await ThemeController.instance.resetToDefault();
    await Get.deleteAll(force: true);
    Get.reset();
  });

  group('BiometricService', () {
    test('detects enrolled fingerprint and face biometrics accurately',
        () async {
      mockLocalAuth.enrolled = ['fingerprint'];
      var availability =
          await BiometricService.instance.checkBiometricAvailability();
      expect(availability.isAvailable, isTrue);
      expect(availability.isEnrolled, isTrue);
      expect(availability.label, 'Fingerprint');
      expect(availability.icon, Icons.fingerprint_rounded);

      mockLocalAuth.enrolled = ['face'];
      availability =
          await BiometricService.instance.checkBiometricAvailability();
      expect(availability.isAvailable, isTrue);
      expect(availability.label, 'Face Unlock');
      expect(availability.icon, Icons.face_rounded);
      expect(availability.unlockName, 'Face Unlock');

      // Hardware present but nothing enrolled ('undefined' sentinel)
      mockLocalAuth.enrolled = ['undefined'];
      availability =
          await BiometricService.instance.checkBiometricAvailability();
      expect(availability.hasHardware, isTrue);
      expect(availability.isEnrolled, isFalse);
      expect(availability.isAvailable, isFalse);
    });

    test('names what the phone offers when Android only says weak or strong',
        () async {
      const channel = MethodChannel('com.neev.codelock/security');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      List<String> types = [];
      final phone = _AndroidLocalAuth();
      final before = LocalAuthPlatform.instance;
      LocalAuthPlatform.instance = phone;
      addTearDown(() => LocalAuthPlatform.instance = before);
      messenger.setMockMethodCallHandler(
          channel, (call) async => call.method == 'unlockTypes' ? types : null);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      Future<BiometricAvailability> check() =>
          BiometricService.instance.checkBiometricAvailability();

      phone.enrolled = [BiometricType.weak];
      types = ['face'];
      expect((await check()).label, 'Face Unlock');
      expect((await check()).icon, Icons.face_rounded);

      phone.enrolled = [BiometricType.weak, BiometricType.strong];
      types = ['face', 'fingerprint'];
      expect((await check()).label, 'Face or Fingerprint');
      expect((await check()).unlockName, 'Face or Fingerprint Unlock');

      types = ['fingerprint', 'faceMaybe'];
      expect((await check()).label, 'Fingerprint');
      expect((await check()).faceNotOffered, isTrue);

      types = [];
      expect((await check()).label, 'Biometrics');

      // A face the phone keeps for its own lock screen never counts.
      phone.enrolled = [];
      types = ['face'];
      expect((await check()).isAvailable, isFalse);
      expect((await check()).enrolledTypes, isEmpty);
    });

    const settingsTexts = {
      'Enabled • Unlock vault with Face or Fingerprint. '
          'Face unlock can be easier to fool than your passcode.': [
        'face',
        'fingerprint'
      ],
      'Enabled • Fingerprint only. '
          'Face Unlock is not set up, or your phone does not offer it to apps.': [
        'fingerprint',
        'faceMaybe'
      ],
      'Enabled • Unlock vault with Biometrics. '
          'Face unlock can be easier to fool than your passcode.': <String>[],
      'Enabled • Unlock vault with Fingerprint': ['fingerprint'],
    };
    for (final entry in settingsTexts.entries) {
      testWidgets('Settings on a small screen shows in full: ${entry.key}',
          (tester) async {
        Get.put<AdService>(_FakeAdService());
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        const channel = MethodChannel('com.neev.codelock/security');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(channel,
            (call) async => call.method == 'unlockTypes' ? entry.value : null);
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        final before = LocalAuthPlatform.instance;
        LocalAuthPlatform.instance = _AndroidLocalAuth()
          ..enrolled = [BiometricType.weak];
        addTearDown(() => LocalAuthPlatform.instance = before);
        await LocalData.setIsBiometric(true);

        await tester.pumpWidget(
            GetMaterialApp(key: UniqueKey(), home: Settingscreen()));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        final text = find.text(entry.key);
        expect(text, findsOneWidget);
        expect(
            tester
                .renderObject<RenderParagraph>(
                    find.descendant(of: text, matching: find.byType(RichText)))
                .didExceedMaxLines,
            isFalse);
        expect(tester.takeException(), isNull);
        SingletonTimer().stopTimer();
      });
    }

    test('returns accurate BiometricAuthStatus for success, cancel, and errors',
        () async {
      final adService = Get.put<AdService>(_FakeAdService());

      mockLocalAuth.authResult = true;
      final success = await BiometricService.instance.authenticateWithStatus();
      expect(success.isSuccess, isTrue);
      expect(success.status, BiometricAuthStatus.success);
      expect(mockLocalAuth.lastAuthArgs?['biometricOnly'], isTrue);
      expect(BiometricService.instance.wasRecentlyAuthenticating, isTrue);
      expect(adService.isIntentSuppressed, isTrue);

      mockLocalAuth.authResult = false;
      final cancelled =
          await BiometricService.instance.authenticateWithStatus();
      expect(cancelled.isSuccess, isFalse);
      expect(cancelled.status, BiometricAuthStatus.cancelled);

      mockLocalAuth.authException =
          PlatformException(code: 'LockedOut', message: 'Too many attempts');
      final lockedOut =
          await BiometricService.instance.authenticateWithStatus();
      expect(lockedOut.status, BiometricAuthStatus.lockedOut);

      mockLocalAuth.authException = PlatformException(
          code: 'PermanentlyLockedOut', message: 'Locked permanently');
      final permLocked =
          await BiometricService.instance.authenticateWithStatus();
      expect(permLocked.status, BiometricAuthStatus.permanentlyLockedOut);

      mockLocalAuth.authException = null;
      mockLocalAuth.enrolled = [];
      mockLocalAuth.deviceSupported = false;
      final notAvailable =
          await BiometricService.instance.authenticateWithStatus();
      expect(notAvailable.status, BiometricAuthStatus.notAvailable);
    });
  });

  group('AppLifecycleObserver biometric coordination', () {
    test('does not re-lock while authenticating or within grace window',
        () async {
      final adService = Get.put<AdService>(_FakeAdService());
      final observer = AppLifecycleObserver();
      observer.isFirstTime = false;
      isAdShown = false;

      // Simulate active intent suppression / recent auth
      mockLocalAuth.authResult = true;
      await BiometricService.instance.authenticateWithStatus();
      expect(BiometricService.instance.wasRecentlyAuthenticating, isTrue);
      expect(adService.isIntentSuppressed, isTrue);

      observer.didChangeAppLifecycleState(AppLifecycleState.paused);
      observer.didChangeAppLifecycleState(AppLifecycleState.resumed);

      // Should remain suppressed and not flip isAdShown to true via onResume()
      expect(isAdShown, isFalse);
    });
  });

  group('MasterPassword biometric integration', () {
    testWidgets(
        'shows biometric unlock controls in Passcode mode and unlocks on success',
        (WidgetTester tester) async {
      await LocalData.setIsBiometric(true);
      await LocalData.setIsPass(false);
      mockLocalAuth.enrolled = ['fingerprint'];
      mockLocalAuth.authResult = true;

      Get.put<AdService>(_FakeAdService());
      Get.put(MasterPasswordScreenController());

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.MasterPassword,
          getPages: [
            GetPage(
              name: AppRoutes.MasterPassword,
              page: () => const MasterPassword(),
            ),
            GetPage(
              name: AppRoutes.HomeScreen,
              page: () => const Scaffold(body: Text('Home Unlocked')),
            ),
          ],
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('biometric_keypad_button')), findsOneWidget);
      expect(find.textContaining('Unlock with'), findsNothing);
      expect(find.text('Enter passcode or use Fingerprint'), findsOneWidget);

      // Wait for the 350ms auto-prompt timer to fire and unlock to Home
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      expect(mockLocalAuth.authenticateCalls, 1);
      expect(find.text('Home Unlocked'), findsOneWidget);

      SingletonTimer().stopTimer();
      BiometricService.instance.resetForTesting();
    });

    testWidgets(
        'cancelled auto-prompt stays on Passcode screen without incrementing failed attempts',
        (WidgetTester tester) async {
      await LocalData.setIsBiometric(true);
      await LocalData.setIsPass(false);
      mockLocalAuth.enrolled = ['fingerprint'];
      mockLocalAuth.authResult = false;

      Get.put<AdService>(_FakeAdService());
      final controller = Get.put(MasterPasswordScreenController());

      await tester.pumpWidget(
        const GetMaterialApp(
          home: MasterPassword(),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));

      expect(mockLocalAuth.authenticateCalls, 1);
      expect(controller.failedAttempts.value, 0);
      expect(find.byKey(const Key('biometric_keypad_button')), findsOneWidget);

      // Typing a digit replaces biometric keypad icon with Clear icon
      await tester.tap(find.text('1'));
      await tester.pump();
      expect(find.byKey(const Key('biometric_keypad_button')), findsNothing);
      expect(find.byIcon(Icons.refresh_rounded), findsOneWidget);

      SingletonTimer().stopTimer();
      BiometricService.instance.resetForTesting();
    });

    group('the fingerprint window', () {
      Future<void> open(WidgetTester tester) async {
        await LocalData.setIsBiometric(true);
        await LocalData.setIsAutoLockEnabled(true);
        await LocalData.setIsSec(10.0);
        MasterPassword.resetLockVisibilityForTesting();
        mockLocalAuth.authResult = false;
        Get.put<AdService>(_FakeAdService());
        await tester.pumpWidget(GetMaterialApp(
          initialRoute: '/inside',
          getPages: [
            GetPage(
              name: '/inside',
              page: () => const Scaffold(body: Text('Inside')),
            ),
            GetPage(
              name: AppRoutes.MasterPassword,
              page: () => const MasterPassword(),
              binding: MasterPasswordScreenBinding(),
            ),
          ],
        ));
      }

      Future<void> wait(WidgetTester tester) async {
        for (var i = 0; i < 10; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      void send(WidgetTester tester, List<AppLifecycleState> states) =>
          states.forEach(tester.binding.handleAppLifecycleStateChanged);

      const leave = [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
      ];
      const comeBack = [
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ];

      Future<void> close(WidgetTester tester) async {
        SingletonTimer().stopTimer();
        BiometricService.instance.resetForTesting();
        MasterPassword.markUnlocked();
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 3));
      }

      testWidgets('waits for a tap after a lock inside the app',
          (tester) async {
        await open(tester);
        Get.offAllNamed(AppRoutes.MasterPassword,
            arguments: const {'askFingerprint': false});
        await wait(tester);
        expect(find.byType(MasterPassword), findsOneWidget);
        expect(mockLocalAuth.authenticateCalls, 0);

        // Coming back from another app asks by itself.
        send(tester, leave);
        send(tester, comeBack);
        await wait(tester);
        expect(mockLocalAuth.authenticateCalls, 1);

        // The window closing must not open it again.
        send(tester, leave);
        send(tester, comeBack);
        await wait(tester);
        expect(mockLocalAuth.authenticateCalls, 1);

        await tester.tap(find.byKey(const Key('biometric_keypad_button')));
        await wait(tester);
        expect(mockLocalAuth.authenticateCalls, 2);
        await close(tester);
      });

      testWidgets('waits for a tap when the lock timer runs out',
          (tester) async {
        await open(tester);
        SingletonTimer().startTimer();
        await tester.pump(const Duration(seconds: 11));
        await wait(tester);
        expect(find.byType(MasterPassword), findsOneWidget);
        expect(mockLocalAuth.authenticateCalls, 0);
        await close(tester);
      });

      testWidgets('opens on return when the timer ran out while away',
          (tester) async {
        await open(tester);
        SingletonTimer().startTimer();
        send(tester, leave);
        await tester.pump(const Duration(seconds: 11));
        send(tester, comeBack);
        await wait(tester);
        expect(find.byType(MasterPassword), findsOneWidget);
        expect(mockLocalAuth.authenticateCalls, 1);
        await close(tester);
      });

      testWidgets('waits for a tap before a protected change', (tester) async {
        await open(tester);
        MasterPassword.ask();
        await wait(tester);
        expect(find.byType(MasterPassword), findsOneWidget);
        expect(mockLocalAuth.authenticateCalls, 0);
        await close(tester);
      });
    });

    testWidgets(
        'Password mode shows biometric button and respects 3-attempt lockout',
        (WidgetTester tester) async {
      await LocalData.setIsBiometric(true);
      await LocalData.setIsPass(true);
      mockLocalAuth.enrolled = ['face'];
      mockLocalAuth.authResult = true;

      Get.put<AdService>(_FakeAdService());
      final controller = Get.put(MasterPasswordScreenController());

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.MasterPassword,
          getPages: [
            GetPage(
              name: AppRoutes.MasterPassword,
              page: () => const MasterPassword(),
            ),
            GetPage(
              name: AppRoutes.HomeScreen,
              page: () => const Scaffold(body: Text('Home Unlocked')),
            ),
          ],
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(
          find.byKey(const Key('biometric_password_button')), findsOneWidget);
      expect(find.textContaining('Unlock with'), findsNothing);
      expect(find.text('Enter password or use Face Unlock'), findsOneWidget);

      // Simulate 3-attempt lockout before tapping biometric button
      controller.isLocked.value = true;
      controller.remainingLockoutSeconds.value = 120;
      await tester.pump();

      // Auto-prompt must NOT unlock during lockout
      await tester.pump(const Duration(milliseconds: 450));
      expect(mockLocalAuth.authenticateCalls, 0);
      expect(find.text('Home Unlocked'), findsNothing);

      // Unlock lockout and tap biometric button manually
      controller.isLocked.value = false;
      controller.remainingLockoutSeconds.value = 0;
      await tester.pump();

      await tester
          .ensureVisible(find.byKey(const Key('biometric_password_button')));
      await tester.tap(find.byKey(const Key('biometric_password_button')));
      await tester.pumpAndSettle();

      expect(mockLocalAuth.authenticateCalls, 1);
      expect(find.text('Home Unlocked'), findsOneWidget);

      SingletonTimer().stopTimer();
      BiometricService.instance.resetForTesting();
    });
  });

  group('Settingscreen biometric toggle', () {
    testWidgets(
        'requires biometric verification to enable and allows disabling cleanly',
        (WidgetTester tester) async {
      Get.put<AdService>(_FakeAdService());
      mockLocalAuth.enrolled = ['fingerprint'];
      mockLocalAuth.authResult = false;

      await tester.pumpWidget(
        GetMaterialApp(
          home: Settingscreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Biometric Unlock'), findsOneWidget);
      expect(find.byKey(const Key('setting_button_badge')), findsOneWidget);
      expect(find.text('Recommended'), findsOneWidget);
      expect(find.byKey(const Key('biometric_unlock_switch')), findsOneWidget);
      expect(LocalData.getIsBiometric, isFalse);

      // Failed / cancelled verification keeps Biometric Unlock disabled
      await tester.tap(find.byKey(const Key('biometric_unlock_switch')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(mockLocalAuth.authenticateCalls, 1);
      expect(LocalData.getIsBiometric, isFalse);
      expect(find.text('Recommended'), findsOneWidget);

      // Successful verification enables Biometric Unlock and hides Recommended badge
      mockLocalAuth.authResult = true;
      await tester.tap(find.byKey(const Key('biometric_unlock_switch')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      expect(mockLocalAuth.authenticateCalls, 2);
      expect(LocalData.getIsBiometric, isTrue);
      expect(find.byKey(const Key('setting_button_badge')), findsNothing);

      // Tapping again disables Biometric Unlock without needing prompt and restores badge
      await tester.tap(find.byKey(const Key('biometric_unlock_switch')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      expect(mockLocalAuth.authenticateCalls, 2);
      expect(LocalData.getIsBiometric, isFalse);
      expect(find.text('Recommended'), findsOneWidget);

      SingletonTimer().stopTimer();
      BiometricService.instance.resetForTesting();
    });

    testWidgets(
        'keeps Biometric Unlock disabled when no biometrics are enrolled',
        (WidgetTester tester) async {
      Get.put<AdService>(_FakeAdService());
      mockLocalAuth.enrolled = ['undefined'];
      mockLocalAuth.deviceSupported = true;

      await tester.pumpWidget(
        GetMaterialApp(
          home: Settingscreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.text('Add fingerprint or face unlock in device settings'),
        findsOneWidget,
      );
      expect(find.byKey(const Key('setting_button_badge')), findsNothing);

      await tester.tap(find.byKey(const Key('biometric_unlock_switch')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));

      expect(mockLocalAuth.authenticateCalls, 0);
      expect(LocalData.getIsBiometric, isFalse);

      SingletonTimer().stopTimer();
      BiometricService.instance.resetForTesting();
    });
  });

  group('BiometricService setup suggestion eligibility', () {
    test(
        'returns availability only when device biometric is ON, logged in, app biometric is OFF, and not dismissed',
        () async {
      mockLocalAuth.enrolled = ['fingerprint'];
      mockLocalAuth.deviceSupported = true;
      await LocalData.setIsLogin(true);
      await LocalData.setIsBiometric(false);
      await LocalData.setIsBiometricSuggestionDismissed(false);

      final eligible =
          await BiometricService.instance.checkBiometricSetupSuggestion();
      expect(eligible, isNotNull);
      expect(eligible!.label, 'Fingerprint');

      // Already prompted this session -> suppressed
      BiometricService.instance.markSetupSuggestionPromptedThisSession();
      expect(
        await BiometricService.instance.checkBiometricSetupSuggestion(),
        isNull,
      );

      // Fresh session + already enabled in app -> suppressed
      BiometricService.instance.resetForTesting();
      await LocalData.setIsBiometric(true);
      expect(
        await BiometricService.instance.checkBiometricSetupSuggestion(),
        isNull,
      );

      // Fresh session + permanently dismissed -> suppressed
      await LocalData.setIsBiometric(false);
      await LocalData.setIsBiometricSuggestionDismissed(true);
      expect(
        await BiometricService.instance.checkBiometricSetupSuggestion(),
        isNull,
      );

      // Fresh session + not logged in -> suppressed
      await LocalData.setIsBiometricSuggestionDismissed(false);
      await LocalData.setIsLogin(false);
      expect(
        await BiometricService.instance.checkBiometricSetupSuggestion(),
        isNull,
      );

      // Fresh session + logged in + device biometric NOT enrolled -> suppressed
      await LocalData.setIsLogin(true);
      mockLocalAuth.enrolled = ['undefined'];
      expect(
        await BiometricService.instance.checkBiometricSetupSuggestion(),
        isNull,
      );
    });
  });

  group('HomeScreen biometric setup suggestion', () {
    List<Map<String, dynamic>> sampleCats() => [
          {
            'CAT_ID': 'cat_bank',
            'CAT_NAME': 'Bank Accounts',
            'CAT_IMG': 'i1',
            'OPENED_COUNT': '1',
          },
        ];

    List<Map<String, dynamic>> sampleTitles() => [
          {
            'CAT_ID': 'cat_bank',
            'TITLE_ID': 't_1',
            'TITLE_NAME': 'HDFC Bank',
            'OPENED_COUNT': '1',
          },
        ];

    testWidgets(
        'prompts on HomeScreen when device biometric is ON and enables biometric unlock on tap',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await LocalData.setIsLogin(true);
      await LocalData.setIsBiometric(false);
      await LocalData.setIsHomeCoachDone(true);
      await LocalData.setIsQuickGuideDismissed(true);

      mockLocalAuth.enrolled = ['fingerprint'];
      mockLocalAuth.authResult = true;

      Get.put<AdService>(_FakeAdService());
      final homeCtrl = Get.put(
        HomeScreenController(
          appDataBase: _FakeVaultDb(
            catRows: sampleCats(),
            titleRows: sampleTitles(),
          ),
        ),
      );

      await tester.pumpWidget(const GetMaterialApp(home: HomeScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      // Allow 450ms suggestion timer + sheet transition to settle
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Enable Fingerprint Unlock?'), findsOneWidget);
      expect(
        find.byKey(const Key('biometric_suggestion_enable_btn')),
        findsOneWidget,
      );

      await tester
          .tap(find.byKey(const Key('biometric_suggestion_enable_btn')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));

      expect(mockLocalAuth.authenticateCalls, 1);
      expect(LocalData.getIsBiometric, isTrue);
      expect(find.text('Enable Fingerprint Unlock?'), findsNothing);
      final bioChecklist = homeCtrl.insights.value!.checklist
          .firstWhere((c) => c.title == 'Biometric Unlock');
      expect(bioChecklist.completed, isTrue);

      SingletonTimer().stopTimer();
    });

    testWidgets(
        'does not prompt when device biometrics are not enrolled or already enabled in app',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await LocalData.setIsLogin(true);
      await LocalData.setIsBiometric(false);
      await LocalData.setIsHomeCoachDone(true);
      await LocalData.setIsQuickGuideDismissed(true);

      mockLocalAuth.enrolled = ['undefined'];
      mockLocalAuth.deviceSupported = true;

      Get.put<AdService>(_FakeAdService());
      Get.put(
        HomeScreenController(
          appDataBase: _FakeVaultDb(
            catRows: sampleCats(),
            titleRows: sampleTitles(),
          ),
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: HomeScreen(key: UniqueKey()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byKey(const Key('biometric_suggestion_enable_btn')),
          findsNothing);

      // Re-mount with device biometric ON and app biometric already ON
      await Get.delete<HomeScreenController>(force: true);
      BiometricService.instance.resetForTesting();
      mockLocalAuth.enrolled = ['face'];
      await LocalData.setIsBiometric(true);

      Get.put(
        HomeScreenController(
          appDataBase: _FakeVaultDb(
            catRows: sampleCats(),
            titleRows: sampleTitles(),
          ),
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: HomeScreen(key: UniqueKey()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));

      expect(find.byKey(const Key('biometric_suggestion_enable_btn')),
          findsNothing);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'Maybe Later snoozes current session while Dont ask again persists dismissal',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await LocalData.setIsLogin(true);
      await LocalData.setIsBiometric(false);
      await LocalData.setIsHomeCoachDone(true);
      await LocalData.setIsQuickGuideDismissed(true);

      mockLocalAuth.enrolled = ['face'];

      Get.put<AdService>(_FakeAdService());
      Get.put(
        HomeScreenController(
          appDataBase: _FakeVaultDb(
            catRows: sampleCats(),
            titleRows: sampleTitles(),
          ),
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: HomeScreen(key: UniqueKey()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        BiometricService.instance.hasPromptedSetupSuggestionThisSession,
        isTrue,
      );
      expect(
        find.byKey(const Key('biometric_suggestion_enable_btn')),
        findsOneWidget,
      );
      expect(find.text('Enable Face Unlock?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('biometric_suggestion_later_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Enable Face Unlock?'), findsNothing);
      expect(LocalData.getIsBiometricSuggestionDismissed, isFalse);
      expect(
        BiometricService.instance.hasPromptedSetupSuggestionThisSession,
        isTrue,
      );

      // Opening Vault Health Checkup -> Biometric Unlock opens the setup sheet directly
      await tester.tap(find.byKey(const Key('home_vault_health_chip')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Vault Health Checkup'), findsOneWidget);

      await tester.tap(find.text('Biometric Unlock'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Enable Face Unlock?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('biometric_suggestion_later_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      // Simulate new session and tap "Don't ask again"
      BiometricService.instance.resetForTesting();
      await Get.delete<HomeScreenController>(force: true);
      Get.put(
        HomeScreenController(
          appDataBase: _FakeVaultDb(
            catRows: sampleCats(),
            titleRows: sampleTitles(),
          ),
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: HomeScreen(key: UniqueKey()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pump(const Duration(milliseconds: 350));

      expect(
        BiometricService.instance.hasPromptedSetupSuggestionThisSession,
        isTrue,
      );
      expect(
        find.byKey(const Key('biometric_suggestion_enable_btn')),
        findsOneWidget,
      );
      expect(find.text('Enable Face Unlock?'), findsOneWidget);
      await tester
          .tap(find.byKey(const Key('biometric_suggestion_dismiss_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(LocalData.getIsBiometricSuggestionDismissed, isTrue);

      // Even in a fresh session, permanently dismissed suggestion does not return
      BiometricService.instance.resetForTesting();
      await Get.delete<HomeScreenController>(force: true);
      Get.put(
        HomeScreenController(
          appDataBase: _FakeVaultDb(
            catRows: sampleCats(),
            titleRows: sampleTitles(),
          ),
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: HomeScreen(key: UniqueKey()),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('Enable Face Unlock?'), findsNothing);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'waits for a requested tour to finish before showing biometric suggestion',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await LocalData.setIsLogin(true);
      await LocalData.setIsBiometric(false);
      await LocalData.setIsHomeCoachDone(false);
      await LocalData.setIsQuickGuideDismissed(true);

      mockLocalAuth.enrolled = ['fingerprint'];

      Get.put<AdService>(_FakeAdService());
      Get.put(
        HomeScreenController(
          appDataBase: _FakeVaultDb(
            catRows: sampleCats(),
            titleRows: const [],
          ),
        ),
      );

      await tester.pumpWidget(GetMaterialApp(
        home: const SizedBox(),
        getPages: [GetPage(name: '/home', page: () => const HomeScreen())],
      ));
      Get.offAllNamed('/home', arguments: {'startTour': true});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pump(const Duration(milliseconds: 600));

      // The tour appears first; biometric suggestion does not overlap
      expect(find.text('STEP 1 OF 4'), findsOneWidget);
      expect(find.text('Enable Fingerprint Unlock?'), findsNothing);

      await tester.tap(find.text('Skip'));
      await tester.pump();
      // Wait for tour completion scroll settle + 350ms biometric suggestion delay
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('STEP 1 OF 4'), findsNothing);
      expect(find.text('Enable Fingerprint Unlock?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('biometric_suggestion_later_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Enable Fingerprint Unlock?'), findsNothing);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'BiometricSuggestionSheet renders without overflow on compact and short screens in light & dark mode',
        (WidgetTester tester) async {
      final sizes = [const Size(320, 568), const Size(900, 500)];
      const availability = BiometricAvailability(
        hasHardware: true,
        isDeviceSupported: true,
        isEnrolled: true,
        enrolledTypes: [BiometricType.face, BiometricType.fingerprint],
      );

      for (final isDark in [false, true]) {
        await ThemeController.instance.setThemeMode(
          isDark ? AppThemeModeOption.dark : AppThemeModeOption.light,
        );
        for (final size in sizes) {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              home: Scaffold(
                body: Builder(
                  builder: (context) => ElevatedButton(
                    onPressed: () {
                      BiometricSuggestionSheet.show(
                        context,
                        availability: availability,
                      );
                    },
                    child: const Text('Show Sheet'),
                  ),
                ),
              ),
            ),
          );

          await tester.tap(find.text('Show Sheet'));
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(
              find.text('Enable Face or Fingerprint Unlock?'), findsOneWidget);

          final laterFinder =
              find.byKey(const Key('biometric_suggestion_later_btn'));
          await tester.ensureVisible(laterFinder);
          await tester.pumpAndSettle();
          await tester.tap(laterFinder);
          await tester.pumpAndSettle();
          expect(find.text('Enable Face or Fingerprint Unlock?'), findsNothing);
        }
      }
      SingletonTimer().stopTimer();
    });
  });

  group('Biometric reminders across Lock Screen and Home', () {
    List<Map<String, dynamic>> sampleCats() => [
          {
            'CAT_ID': 'cat_bank',
            'CAT_NAME': 'Bank Accounts',
            'CAT_IMG': 'i1',
            'OPENED_COUNT': '1',
          },
        ];

    testWidgets(
        'MasterPassword shows setup hint pill when biometric is OFF and queues Home setup sheet after PIN unlock',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await LocalData.setIsLogin(true);
      await LocalData.setIsBiometric(false);
      await LocalData.setIsPass(false);
      await LocalData.setIsHomeCoachDone(true);
      await LocalData.setIsQuickGuideDismissed(true);
      await LocalData.setIsBiometricSuggestionDismissed(false);
      BiometricService.instance.markSetupSuggestionPromptedThisSession();

      mockLocalAuth.enrolled = ['fingerprint'];
      mockLocalAuth.authResult = true;

      Get.put<AdService>(_FakeAdService());
      final lockCtrl = Get.put(MasterPasswordScreenController());
      Get.put(
        HomeScreenController(
          appDataBase: _FakeVaultDb(
            catRows: sampleCats(),
            titleRows: const [],
          ),
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.MasterPassword,
          getPages: [
            GetPage(
              name: AppRoutes.MasterPassword,
              page: () => const MasterPassword(),
            ),
            GetPage(
              name: AppRoutes.HomeScreen,
              page: () => const HomeScreen(),
            ),
          ],
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(
        find.byKey(const Key('biometric_setup_hint_pill')),
        findsOneWidget,
      );
      expect(find.text('Enable Fingerprint after unlock'), findsOneWidget);

      // Tapping hint queues setup without bypassing lock screen
      await tester
          .ensureVisible(find.byKey(const Key('biometric_setup_hint_pill')));
      await tester.tap(find.byKey(const Key('biometric_setup_hint_pill')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(BiometricService.instance.pendingSetupAfterUnlock, isTrue);
      expect(
        find.text('Unlock with PIN to enable Fingerprint'),
        findsOneWidget,
      );
      expect(find.byType(HomeScreen), findsNothing);

      // Entering PIN unlocks to Home and triggers queued BiometricSuggestionSheet
      for (final d in ['1', '2', '3', '4']) {
        await tester.ensureVisible(find.text(d));
        await tester.tap(find.text(d));
      }
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.text('Enable Fingerprint Unlock?'), findsOneWidget);

      await tester.tap(find.byKey(const Key('biometric_suggestion_later_btn')));
      await tester.pump(const Duration(milliseconds: 400));

      // Lockout hides hint pill cleanly
      expect(lockCtrl.isLocked.value, isFalse);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'MasterPassword shows setup hint pill in Password mode and hides when unavailable',
        (WidgetTester tester) async {
      await LocalData.setIsBiometric(false);
      await LocalData.setIsPass(true);
      mockLocalAuth.enrolled = ['face'];

      Get.put<AdService>(_FakeAdService());
      final lockCtrl = Get.put(MasterPasswordScreenController());

      await tester.pumpWidget(
        const GetMaterialApp(home: MasterPassword()),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(
        find.byKey(const Key('biometric_setup_hint_pill')),
        findsOneWidget,
      );
      expect(find.text('Enable Face Unlock after unlock'), findsOneWidget);

      lockCtrl.isLocked.value = true;
      await tester.pump();
      expect(
        find.byKey(const Key('biometric_setup_hint_pill')),
        findsNothing,
      );

      SingletonTimer().stopTimer();
    });

    testWidgets(
        'HomeScreen shows slim biometric banner and Settings dot badge; enable hides both and dismiss hides banner only',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await LocalData.setIsLogin(true);
      await LocalData.setIsBiometric(false);
      await LocalData.setIsHomeCoachDone(true);
      await LocalData.setIsQuickGuideDismissed(true);
      await LocalData.setIsBiometricBannerDismissed(false);
      await LocalData.setIsBiometricSuggestionDismissed(false);
      BiometricService.instance.markSetupSuggestionPromptedThisSession();

      mockLocalAuth.enrolled = ['fingerprint'];
      mockLocalAuth.authResult = true;

      Get.put<AdService>(_FakeAdService());
      Get.put(
        HomeScreenController(
          appDataBase: _FakeVaultDb(
            catRows: sampleCats(),
            titleRows: const [],
          ),
        ),
      );

      await tester.pumpWidget(const GetMaterialApp(home: HomeScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.byKey(const Key('home_settings_biometric_badge')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('home_biometric_reminder_banner')),
        findsOneWidget,
      );
      expect(find.text('Fingerprint Unlock is Off'), findsOneWidget);

      // Dismissing banner persists preference while keeping Settings dot badge
      await tester
          .tap(find.byKey(const Key('home_biometric_banner_dismiss_btn')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(LocalData.getIsBiometricBannerDismissed, isTrue);
      expect(
        find.byKey(const Key('home_biometric_reminder_banner')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('home_settings_biometric_badge')),
        findsOneWidget,
      );

      // Re-mount with banner un-dismissed and tap 1-tap Enable button
      await LocalData.setIsBiometricBannerDismissed(false);
      await Get.delete<HomeScreenController>(force: true);
      Get.put(
        HomeScreenController(
          appDataBase: _FakeVaultDb(
            catRows: sampleCats(),
            titleRows: const [],
          ),
        ),
      );

      await tester.pumpWidget(
        GetMaterialApp(home: HomeScreen(key: UniqueKey())),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.byKey(const Key('home_biometric_reminder_banner')),
        findsOneWidget,
      );

      await tester
          .tap(find.byKey(const Key('home_biometric_banner_enable_btn')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));

      expect(mockLocalAuth.authenticateCalls, 1);
      expect(LocalData.getIsBiometric, isTrue);
      expect(
        find.byKey(const Key('home_biometric_reminder_banner')),
        findsNothing,
      );
      expect(
        find.byKey(const Key('home_settings_biometric_badge')),
        findsNothing,
      );

      SingletonTimer().stopTimer();
    });
  });
}
