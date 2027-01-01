import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/splash/loading_screen.dart';
import 'package:code_lock/app/modules/policy/policy_screen.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_controller.dart';
import 'package:code_lock/app/modules/splash/splash_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAdService extends GetxService implements AdService {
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const adsChannelName = 'plugins.flutter.io/google_mobile_ads';

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      SharedKey.password: '1234',
      SharedKey.pass: false,
    });
    await LocalData.init();
    await ThemeController.instance.resetToDefault();
    RemoteConfigService.instance.clearFallbackForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, (ByteData? message) async {
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    });
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, null);
    RemoteConfigService.instance.clearFallbackForTesting();
    await ThemeController.instance.resetToDefault();
    await Get.deleteAll(force: true);
  });

  testWidgets('MasterPassword renders redesigned Passcode UI in Light and Dark mode',
      (WidgetTester tester) async {
    Get.put<AdService>(_FakeAdService());
    final controller = Get.put(MasterPasswordScreenController());

    await tester.pumpWidget(
      const GetMaterialApp(
        home: MasterPassword(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Enter your 4-digit master passcode'), findsOneWidget);
    expect(find.text('Your vault is on this device'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('0'), findsOneWidget);

    // Verify elements are horizontally centered across the full viewport width
    final screenCenterX = tester.getSize(find.byType(MasterPassword)).width / 2;
    expect(
      tester.getCenter(find.text('Enter your 4-digit master passcode')).dx,
      closeTo(screenCenterX, 1.5),
    );
    expect(
      tester.getCenter(find.text('0')).dx,
      closeTo(screenCenterX, 1.5),
    );
    expect(
      tester.getCenter(find.text('Your vault is on this device')).dx,
      closeTo(screenCenterX, 15.0),
    );

    // Switch to Dark mode and verify reactive rebuild
    await ThemeController.instance.setThemeMode(AppThemeModeOption.dark);
    await tester.pump(const Duration(milliseconds: 250));
    expect(ThemeController.instance.isDark, isTrue);

    // Trigger failed attempts pill update
    controller.failedAttempts.value = 1;
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('2 of 3 attempts left'), findsOneWidget);

    // Trigger lockout state
    controller.remainingLockoutSeconds.value = 120;
    controller.isLocked.value = true;
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('App Locked (3 Failed Attempts)'), findsOneWidget);
    expect(find.text('02:00'), findsOneWidget);
  });

  testWidgets('MasterPassword renders redesigned Password mode UI without overflow',
      (WidgetTester tester) async {
    await LocalData.setIsPass(true);
    Get.put<AdService>(_FakeAdService());
    Get.put(MasterPasswordScreenController());

    await tester.pumpWidget(
      const GetMaterialApp(
        home: MasterPassword(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Master Password'), findsOneWidget);
    expect(find.text('Unlocks your vault'), findsOneWidget);
    expect(find.text('Unlock Vault'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LoadingScreen shows the brand and moves on without a fake wait',
      (WidgetTester tester) async {
    await LocalData.setAcceptedPolicyVersion(PolicyScreen.version);
    Get.put<AdService>(_FakeAdService());

    await tester.pumpWidget(
      GetMaterialApp(
        home: const LoadingScreen(),
        getPages: [
          GetPage(
            name: AppRoutes.OnboardingScreen,
            page: () => const Scaffold(body: Text('Onboarding')),
          ),
          GetPage(
            name: AppRoutes.StartScreen,
            page: () => const Scaffold(body: Text('Start')),
          ),
          GetPage(
            name: AppRoutes.MasterPassword,
            page: () => const Scaffold(body: Text('Lock')),
          ),
        ],
      ),
    );
    expect(find.text('CodeLock'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LoadingScreen), findsNothing);
  });

  testWidgets('SplashScreen keeps the mark centred, where the launch screen has it',
      (WidgetTester tester) async {
    Get.put<AdService>(_FakeAdService());

    await tester.pumpWidget(
      const GetMaterialApp(
        home: SplashScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('CodeLock'), findsOneWidget);
    expect(
      tester.getCenter(find.byType(Image)),
      tester.getCenter(find.byType(SplashScreen)),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1000));
  });
}
