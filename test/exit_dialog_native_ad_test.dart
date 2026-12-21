import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/remote_config_service.dart';
import 'package:code_lock/widget/code_lock_exit_dialog.dart';
import 'package:code_lock/widget/code_lock_native_ad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAdService extends GetxService implements AdService {
  @override
  bool get isNativeEnabled => RemoteConfigService.instance.isNativeEnabled;

  @override
  bool isScreenAdEnabled(String? screenName, String adType) =>
      RemoteConfigService.instance.isScreenAdEnabled(screenName, adType);

  @override
  String get nativeAdUnitId => RemoteConfigService.instance.nativeAdUnitId;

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

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    RemoteConfigService.instance.clearFallbackForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, (ByteData? message) async {
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    });
  });

  tearDown(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, null);
    RemoteConfigService.instance.clearFallbackForTesting();
    await Get.deleteAll(force: true);
  });

  group('CodeLockNativeAd layout sizing and factory mapping', () {
    test('maps compact, medium, and large layouts to matching heights and factories', () {
      expect(CodeLockNativeAd.heightForLayout(NativeLayout.compact), 136.0);
      expect(CodeLockNativeAd.heightForLayout(NativeLayout.medium), 320.0);
      expect(CodeLockNativeAd.heightForLayout(NativeLayout.large), 320.0);

      expect(CodeLockNativeAd.factoryIdForLayout(NativeLayout.compact), 'compactNativeAd');
      expect(CodeLockNativeAd.factoryIdForLayout(NativeLayout.medium), 'listNativeAd');
      expect(CodeLockNativeAd.factoryIdForLayout(NativeLayout.large), 'largeNativeAd');
    });
  });

  group('CodeLockExitDialog native ad sizing', () {
    testWidgets('renders compact native ad at 136px height without overflow on narrow screens',
        (WidgetTester tester) async {
      Get.put<AdService>(_FakeAdService());

      tester.view.physicalSize = const Size(320, 520);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(320, 520),
              textScaler: TextScaler.linear(1.3),
            ),
            child: Scaffold(
              body: CodeLockExitDialog(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);

      final nativeAdFinder = find.byType(CodeLockNativeAd);
      expect(nativeAdFinder, findsOneWidget);

      final adSize = tester.getSize(nativeAdFinder);
      // 136px card height + 14px top margin = 150px
      expect(adSize.height, 150.0);
      // Dialog inner width = 320 - 40 (insetPadding) - 40 (padding) - 2.4 (border) = 237.6
      expect(adSize.width, closeTo(237.6, 0.01));

      expect(find.text('Exit CodeLock?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Exit'), findsOneWidget);

      // Unmount widget tree and allow delayed ad disposal timer to flush cleanly.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 250));
    });

    testWidgets('collapses native ad cleanly when exit_dialog native ad is disabled',
        (WidgetTester tester) async {
      RemoteConfigService.instance.setFallbackJsonForTesting('''
{
  "parameters": {
    "is_ads_enabled_android": { "defaultValue": { "value": "true" } },
    "is_native_enabled": { "defaultValue": { "value": "true" } },
    "screen_ads_config": {
      "defaultValue": {
        "value": "{\\"screens\\":{\\"exit_dialog\\":{\\"native\\":{\\"show\\":false}}}}"
      }
    }
  }
}
''');
      Get.put<AdService>(_FakeAdService());

      await tester.pumpWidget(
        const GetMaterialApp(
          home: Scaffold(
            body: CodeLockExitDialog(),
          ),
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      final adSize = tester.getSize(find.byType(CodeLockNativeAd));
      expect(adSize.height, 0.0);
    });
  });
}
