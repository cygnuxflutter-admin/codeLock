import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/modules/loading_screen/loading_screen.dart';
import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/modules/master_password/master_password_screen_controller.dart';
import 'package:code_lock/modules/splash_screen.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/remote_config_service.dart';
import 'package:code_lock/services/theme_controller.dart';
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

    expect(find.text('PRIVATE VAULT PROTECTED'), findsOneWidget);
    expect(find.text('Enter your 4-digit master passcode'), findsOneWidget);
    expect(find.text('AES-256 Bit Encrypted Vault'), findsOneWidget);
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
      tester.getCenter(find.text('PRIVATE VAULT PROTECTED')).dx,
      closeTo(screenCenterX, 10.0),
    );
    expect(
      tester.getCenter(find.text('AES-256 Bit Encrypted Vault')).dx,
      closeTo(screenCenterX, 15.0),
    );

    // Switch to Dark mode and verify reactive rebuild
    await ThemeController.instance.setThemeMode(AppThemeModeOption.dark);
    await tester.pump(const Duration(milliseconds: 250));
    expect(ThemeController.instance.isDark, isTrue);

    // Trigger failed attempts pill update
    controller.failedAttempts.value = 1;
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('2 OF 3 ATTEMPTS LEFT'), findsOneWidget);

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
    expect(find.text('Decrypt local database keys'), findsOneWidget);
    expect(find.text('Unlock Vault'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('LoadingScreen renders orbital dial, padlock, and stage chips cleanly',
      (WidgetTester tester) async {
    Get.put<AdService>(_FakeAdService());

    await tester.pumpWidget(
      const GetMaterialApp(
        home: LoadingScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 900));

    expect(find.text('%'), findsOneWidget);
    expect(find.text('Storage'), findsOneWidget);
    expect(find.text('AES-256'), findsOneWidget);
    expect(find.text('Verify'), findsOneWidget);
    expect(find.text('End-to-End Encrypted Vault'), findsOneWidget);
    expect(tester.takeException(), isNull);

    final screenCenterX = tester.getSize(find.byType(LoadingScreen)).width / 2;
    expect(
      tester.getCenter(find.text('End-to-End Encrypted Vault')).dx,
      closeTo(screenCenterX, 12.0),
    );
    expect(
      tester.getCenter(find.byType(CustomPaint).first).dx,
      closeTo(screenCenterX, 1.5),
    );

    // Advance to 100% + shackle unlock animation and verify shackle is not clipped
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 550));

    expect(find.text('Vault Ready • Access Granted!'), findsOneWidget);

    final shackleBox = tester.getRect(
      find.byKey(const Key('loading_padlock_shackle')),
    );
    final dialBox = tester.getRect(find.byType(CustomPaint).first);
    expect(shackleBox.top, greaterThan(dialBox.top + 38));

    final shackleTransform = tester.widget<Transform>(
      find.byKey(const Key('loading_padlock_shackle')),
    );
    expect(shackleTransform.alignment, Alignment.bottomLeft);
    expect(
      find.descendant(
        of: find.byKey(const Key('loading_padlock_shackle')),
        matching: find.byType(CustomPaint),
      ),
      findsOneWidget,
    );

    final padlockStack = tester.widget<Stack>(
      find.ancestor(
        of: find.byKey(const Key('loading_padlock_shackle')),
        matching: find.byType(Stack),
      ).first,
    );
    expect(padlockStack.clipBehavior, Clip.none);

    // Dispose widget tree and flush the 700ms post-unlock timer cleanly
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 800));
  });

  testWidgets('SplashScreen renders orbital security rings and branding cleanly',
      (WidgetTester tester) async {
    Get.put<AdService>(_FakeAdService());

    await tester.pumpWidget(
      const GetMaterialApp(
        home: SplashScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1200));

    expect(find.text('Secure Vault • Encrypted • Private'), findsOneWidget);
    expect(find.text('AES-256 MILITARY GRADE'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Flush past the 2200ms Future.delayed safely with empty tree so no pending timer remains
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 2500));
  });
}
