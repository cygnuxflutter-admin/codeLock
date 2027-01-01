import 'package:code_lock/app/modules/language/language_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_banner_ad.dart';
import 'package:code_lock/app/core/widgets/code_lock_native_ad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestEnabledAdService extends GetxService implements AdService {
  @override
  bool get isAdsEnabled => true;

  @override
  bool get isBannerEnabled => true;

  @override
  bool get isNativeEnabled => true;

  @override
  bool isScreenAdEnabled(String? screenName, String adType) => true;

  @override
  String get bannerAdUnitId => RemoteConfigService.testAndroidBanner;

  @override
  String get nativeAdUnitId => RemoteConfigService.testAndroidNative;

  @override
  int get bannerTouchGatingSeconds => 1;

  @override
  int get userTier => 3;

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
  final List<ByteData?> recordedMessages = <ByteData?>[];

  setUp(() async {
    recordedMessages.clear();
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    AdRequestGuard.instance.resetForTesting();
    AdUnitValidator.releaseModeOverrideForTesting = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, (ByteData? message) async {
      recordedMessages.add(message);
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    });
    Get.put<AdService>(_TestEnabledAdService());
  });

  tearDown(() async {
    AdRequestGuard.instance.resetForTesting();
    AdUnitValidator.releaseModeOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, null);
    await Get.deleteAll(force: true);
  });

  group('AdRequestGuard unit tests', () {
    test('blocks rapid back-in-back-in requests on the same screen until cooldown expires',
        () {
      DateTime fakeNow = DateTime(2026, 12, 7, 16, 35, 0);
      AdRequestGuard.instance.nowProviderForTesting = () => fakeNow;

      expect(
        AdRequestGuard.instance.tryConsumeSlot('banner', 'theme_screen'),
        isTrue,
      );
      expect(
        AdRequestGuard.instance.tryConsumeSlot('banner', 'theme_screen'),
        isFalse,
      );
      expect(
        AdRequestGuard.instance
            .remainingCooldownSeconds('banner', 'theme_screen'),
        15,
      );

      // Different screen or different ad type stays independent.
      expect(
        AdRequestGuard.instance.tryConsumeSlot('banner', 'description_screen'),
        isTrue,
      );
      expect(
        AdRequestGuard.instance.tryConsumeSlot('native', 'theme_screen'),
        isTrue,
      );

      // After 14s still blocked.
      fakeNow = fakeNow.add(const Duration(seconds: 14));
      expect(
        AdRequestGuard.instance.tryConsumeSlot('banner', 'theme_screen'),
        isFalse,
      );

      // After 15s cooldown clears.
      fakeNow = fakeNow.add(const Duration(seconds: 1));
      expect(
        AdRequestGuard.instance.tryConsumeSlot('banner', 'theme_screen'),
        isTrue,
      );
    });
  });

  testWidgets('a native ad far down the page is requested only when near',
      (WidgetTester tester) async {
    Widget page(double above) => GetMaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(children: [
                SizedBox(height: above),
                const CodeLockNativeAd(
                  screenName: 'setting_screen',
                  layoutType: NativeLayout.compact,
                ),
              ]),
            ),
          ),
        );
    bool requested() => AdRequestGuard.instance
        .remainingCooldownSeconds('native', 'setting_screen') > 0;

    await tester.pumpWidget(page(2000));
    await tester.pump(const Duration(seconds: 5));
    expect(requested(), isFalse);

    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, -600));
    await tester.pump();
    expect(requested(), isFalse);

    await tester.drag(
        find.byType(SingleChildScrollView), const Offset(0, -600));
    await tester.pump();
    expect(requested(), isTrue);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 250));
    AdRequestGuard.instance.resetForTesting();

    // Already on the screen: nothing to wait for.
    await tester.pumpWidget(page(100));
    await tester.pump();
    expect(requested(), isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 250));
  });

  group('CodeLockBannerAd and CodeLockNativeAd rapid navigation protection', () {
    testWidgets(
        'CodeLockBannerAd suppresses duplicate requests when re-entering the same screen rapidly and when keyboard opens',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            bottomNavigationBar: CodeLockBannerAd(
              screenName: 'theme_screen',
            ),
          ),
        ),
      );
      await tester.pump();

      final firstVisitCalls = recordedMessages.length;
      expect(firstVisitCalls, greaterThan(0));

      // Opening soft keyboard triggers MediaQuery didChangeDependencies rebuild;
      // must NOT trigger another banner ad request.
      await tester.pumpWidget(
        const GetMaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(360, 740),
              viewInsets: EdgeInsets.only(bottom: 280),
            ),
            child: Scaffold(
              bottomNavigationBar: CodeLockBannerAd(
                screenName: 'theme_screen',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(recordedMessages.length, equals(firstVisitCalls));

      // Simulate popping back & re-entering info_add_value_screen 2 more times rapidly.
      for (int i = 0; i < 2; i++) {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 250));
        final countAfterDispose = recordedMessages.length;

        await tester.pumpWidget(
          GetMaterialApp(
            home: Scaffold(
              bottomNavigationBar: CodeLockBannerAd(
                key: ValueKey('reenter_$i'),
                screenName: 'theme_screen',
              ),
            ),
          ),
        );
        await tester.pump();
        expect(recordedMessages.length, equals(countAfterDispose));
      }

      // A user who stays gets the banner once the pause is over.
      final countWhileWaiting = recordedMessages.length;
      AdRequestGuard.instance.nowProviderForTesting =
          () => DateTime.now().add(const Duration(seconds: 16));
      await tester.pump(const Duration(seconds: 16));
      await tester.pump();
      expect(recordedMessages.length, greaterThan(countWhileWaiting));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 250));
    });

    testWidgets('a shown banner stays after a failed refresh, and lets go '
        'while another screen covers it', (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      final channel = instanceManager.channel;
      int? id;
      messenger.setMockMethodCallHandler(channel, (call) async {
        if (call.method == 'loadBannerAd') id = call.arguments['adId'];
        return call.method.contains('Size') ? 50 : null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      Future<void> tell(String event, [LoadAdError? error]) =>
          messenger.handlePlatformMessage(
              channel.name,
              channel.codec.encodeMethodCall(MethodCall('onAdEvent',
                  {'adId': id, 'eventName': event, 'loadAdError': error})),
              (_) {});

      await tester.pumpWidget(const GetMaterialApp(
        home: Scaffold(
            bottomNavigationBar: CodeLockBannerAd(screenName: 'theme_screen')),
      ));
      await tester.pump();
      expect(id, isNotNull);
      await tell('onAdLoaded');
      await tester.pump();
      expect(find.byType(AdWidget), findsOneWidget);
      await tell('onAdFailedToLoad', LoadAdError(3, 'test', 'No fill', null));
      await tester.pump(const Duration(seconds: 2));
      expect(find.byType(AdWidget), findsOneWidget);

      Get.to(() => const Scaffold());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AdWidget, skipOffstage: false), findsNothing);
      Get.back();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(AdWidget), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 250));
    });

    testWidgets('no ad is asked for behind another screen, or while away',
        (tester) async {
      final ads = AdRequestGuard.instance;
      ads.tryConsumeSlot('banner', 'theme_screen');
      ads.tryConsumeSlot('native', 'language_screen');
      await tester.pumpWidget(const GetMaterialApp(
        home: Scaffold(
          body: CodeLockNativeAd(
              screenName: 'language_screen', layoutType: NativeLayout.compact),
          bottomNavigationBar: CodeLockBannerAd(screenName: 'theme_screen'),
        ),
      ));
      Get.to(() => const Scaffold());
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      ads.nowProviderForTesting =
          () => DateTime.now().add(const Duration(seconds: 16));
      await tester.pump(const Duration(seconds: 15));
      await tester.pump(const Duration(seconds: 30));
      expect(recordedMessages, isEmpty, reason: 'another screen covers both');

      Get.back();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump(const Duration(seconds: 10));
      expect(recordedMessages, isEmpty, reason: 'the app is not in front');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump();
      expect(recordedMessages, isNotEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 250));
    });

    testWidgets(
        'CodeLockNativeAd suppresses rapid back-in-back-in requests and collapses cooldown-skipped slot',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: CodeLockNativeAd(
              screenName: 'information_screen',
              layoutType: NativeLayout.medium,
            ),
          ),
        ),
      );
      await tester.pump();

      final firstNativeCalls = recordedMessages.length;
      expect(firstNativeCalls, greaterThan(0));

      // Pop and quickly re-enter information_screen within cooldown window.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 250));
      final countAfterDispose = recordedMessages.length;

      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: CodeLockNativeAd(
              key: ValueKey('native_reenter'),
              screenName: 'information_screen',
              layoutType: NativeLayout.medium,
            ),
          ),
        ),
      );
      await tester.pump();

      // No additional platform channel call was made, and skipped widget collapses cleanly.
      expect(recordedMessages.length, equals(countAfterDispose));
      expect(tester.getSize(find.byType(CodeLockNativeAd)), equals(Size.zero));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 250));
    });

    testWidgets(
        'Languagescreen places Native Ad inside scrollable ListView instead of fixing it at bottom',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const GetMaterialApp(
          home: Languagescreen(),
        ),
      );
      await tester.pump();

      final listFinder = find.byType(ListView);
      expect(listFinder, findsOneWidget);

      // Scroll until Deutsch and the Native Ad item at the end are built
      await tester.drag(listFinder, const Offset(0, -400));
      await tester.pump();

      expect(find.text('Deutsch'), findsOneWidget);
      expect(
        find.descendant(
          of: listFinder,
          matching: find.byType(CodeLockNativeAd),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 250));
    });
  });
}
