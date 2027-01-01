import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SilentAdService extends GetxService implements AdService {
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
      SharedKey.paywallShownAt: '${DateTime.now().millisecondsSinceEpoch}',
      SharedKey.password: '1234',
      SharedKey.pass: false,
      SharedKey.isBiometric: false,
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

  Widget buildTestApp() {
    Get.put<AdService>(_SilentAdService());
    Get.put(MasterPasswordScreenController());
    return GetMaterialApp(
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
    );
  }

  group('MasterPassword keypad fast typing and feedback', () {
    testWidgets('registers overlapping multi-thumb fast taps reliably',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pump();

      // Simulate two-thumb rapid overlapping taps without waiting between keys:
      // thumb 1 presses '1', thumb 2 presses '2' before thumb 1 lifts, etc.
      final g1 = await tester.startGesture(tester.getCenter(find.text('1')));
      final g2 = await tester.startGesture(tester.getCenter(find.text('2')));
      await g1.up();
      final g3 = await tester.startGesture(tester.getCenter(find.text('3')));
      await g2.up();
      final g4 = await tester.startGesture(tester.getCenter(find.text('4')));
      await g3.up();
      await g4.up();

      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Home Unlocked'), findsOneWidget);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'does not drop fast taps when finger shifts beyond touch slop',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pump();

      for (final digit in ['1', '2', '3', '4']) {
        final gesture =
            await tester.startGesture(tester.getCenter(find.text(digit)));
        // Move > 18px (kTouchSlop) before releasing, which InkWell would cancel.
        await gesture.moveBy(const Offset(0, 26));
        await gesture.up();
      }

      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Home Unlocked'), findsOneWidget);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'tapping outer edge of keypad cell still registers (no dead gap)',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pump();

      for (final digit in ['1', '2', '3', '4']) {
        final rect =
            tester.getRect(find.byKey(ValueKey<String>('keypad_digit_$digit')));
        // Tap near the left inner padding edge outside the 76px visual circle.
        await tester.tapAt(Offset(rect.left + 4, rect.center.dy));
      }

      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Home Unlocked'), findsOneWidget);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'wrong PIN shows simple inline feedback without blocking immediate fast retry',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pump();

      // Enter wrong PIN fast
      for (final digit in ['9', '9', '9', '9']) {
        await tester.tap(find.text(digit));
      }
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('2 of 3 attempts left'), findsOneWidget);
      expect(find.text('Incorrect passcode. Please try again.'), findsOneWidget);
      // No bottom toast text covering the keypad
      expect(find.textContaining('Incorrect code.'), findsNothing);

      // Immediately enter correct PIN fast without waiting for shake to finish
      for (final digit in ['1', '2', '3', '4']) {
        await tester.tap(find.text(digit));
      }
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Home Unlocked'), findsOneWidget);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'backspace during brief verification beat cancels submission and allows correction',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pump();
      final controller = Get.find<MasterPasswordScreenController>();

      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('3'));
      await tester.tap(find.text('9'));
      await tester.pump(const Duration(milliseconds: 30));

      // User catches typo within verification beat and taps Backspace, then '4'
      await tester
          .tap(find.byKey(const ValueKey<String>('backspace_keypad_button')));
      await tester.pump(const Duration(milliseconds: 20));
      await tester.tap(find.text('4'));

      await tester.pump(const Duration(milliseconds: 120));
      await tester.pumpAndSettle();

      expect(controller.failedAttempts.value, 0);
      expect(find.text('Home Unlocked'), findsOneWidget);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'shows immediate tap highlight on pointer down without scroll delay',
        (WidgetTester tester) async {
      await tester.pumpWidget(buildTestApp());
      await tester.pump();

      final buttonFinder =
          find.byKey(const ValueKey<String>('keypad_digit_5'));
      final decorFinder = find.descendant(
        of: buttonFinder,
        matching: find.byType(DecoratedBox),
      );

      // Before press, tint overlay color is transparent
      final DecoratedBox initialTintBox =
          tester.widgetList<DecoratedBox>(decorFinder).last;
      final Color initialColor =
          (initialTintBox.decoration as BoxDecoration).color!;
      expect(initialColor.a, 0.0);

      // On pointer down (0ms elapsed), highlight activates immediately
      final gesture =
          await tester.startGesture(tester.getCenter(find.text('5')));
      await tester.pump();

      final DecoratedBox pressedTintBox =
          tester.widgetList<DecoratedBox>(decorFinder).last;
      final Color pressedColor =
          (pressedTintBox.decoration as BoxDecoration).color!;
      expect(pressedColor.a, greaterThan(0.0));

      // On pointer up + 120ms, highlight fades back cleanly
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 120));
      final DecoratedBox releasedTintBox =
          tester.widgetList<DecoratedBox>(decorFinder).last;
      final Color releasedColor =
          (releasedTintBox.decoration as BoxDecoration).color!;
      expect(releasedColor.a, 0.0);
    });
  });
}
