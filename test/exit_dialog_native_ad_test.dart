import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_exit_dialog.dart';
import 'package:code_lock/app/core/widgets/code_lock_native_ad.dart';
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
      expect(CodeLockNativeAd.heightForLayout(NativeLayout.compact), 140.0);
      expect(CodeLockNativeAd.heightForLayout(NativeLayout.medium), 320.0);
      expect(CodeLockNativeAd.heightForLayout(NativeLayout.large), 320.0);

      expect(CodeLockNativeAd.factoryIdForLayout(NativeLayout.compact), 'compactNativeAd');
      expect(CodeLockNativeAd.factoryIdForLayout(NativeLayout.medium), 'listNativeAd');
      expect(CodeLockNativeAd.factoryIdForLayout(NativeLayout.large), 'largeNativeAd');
    });
  });

  testWidgets('exit dialog never shows an ad and fits narrow screens',
      (WidgetTester tester) async {
    Get.put<AdService>(_FakeAdService());
    tester.view.physicalSize = const Size(320, 520);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: CodeLockExitDialog())),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.byType(CodeLockNativeAd), findsNothing);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Exit'), findsOneWidget);
  });
}
