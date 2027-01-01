import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/routes/get_page.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/onboarding/onboarding_binding.dart';
import 'package:code_lock/app/modules/onboarding/onboarding_controller.dart';
import 'package:code_lock/app/modules/onboarding/onboarding_screen.dart';
import 'package:code_lock/app/modules/start/start_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_banner_ad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOnboardingAdService extends GetxService implements AdService {
  @override
  bool get isBannerEnabled => false;

  @override
  bool get isNativeEnabled => false;

  @override
  bool isScreenAdEnabled(String? screenName, String adType) => false;

  @override
  String get bannerAdUnitId => '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await LanguageScreenController().getLanguages();
  });

  tearDown(() async {
    await Get.deleteAll(force: true);
    Get.reset();
  });

  testWidgets('onboarding is a single page that goes straight to vault setup',
      (WidgetTester tester) async {
    Get.put<AdService>(_FakeOnboardingAdService());

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.OnboardingScreen,
        getPages: getpages,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(OnboardingController.totalPages, 1);
    expect(AppRoutes.onboardingRoutes, [AppRoutes.OnboardingScreen]);
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text("Private by design"), findsOneWidget);
    expect(find.text("One vault for\nwhat matters"), findsOneWidget);
    expect(find.text("Next"), findsNothing);
    expect(find.text("1/1"), findsNothing);
    expect(find.byKey(const ValueKey('onboarding_dot_0')), findsNothing);
    expect(find.byType(CodeLockBannerAd), findsNothing);
    expect(find.textContaining("Biometric"), findsNothing);
    expect(find.textContaining("Fingerprint"), findsNothing);
    expect(LocalData.getIsOnboardingDone, isFalse);

    await tester.tap(find.text("Get Started • Set Up Vault"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(LocalData.getIsOnboardingDone, isTrue);
    expect(find.byType(StartScreen), findsOneWidget);
    expect(Get.currentRoute, AppRoutes.StartScreen);
  });

  testWidgets('onboarding opened from Settings returns cleanly to Settings',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'isLogin': true});
    await LocalData.init();

    Get.put<AdService>(_FakeOnboardingAdService());

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/dummy_settings',
        getPages: [
          GetPage(
            name: '/dummy_settings',
            page: () => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Get.toNamed(
                    AppRoutes.OnboardingScreen,
                    arguments: {'fromSettings': true},
                  ),
                  child: const Text('Open Tour'),
                ),
              ),
            ),
          ),
          ...getpages,
        ],
      ),
    );

    await tester.tap(find.text('Open Tour'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text("Live Tour"), findsOneWidget);
    expect(find.text("Launch Live Home Tour"), findsOneWidget);
    expect(find.text("Done • Back to Settings"), findsOneWidget);

    await tester.tap(find.text("Done • Back to Settings"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Open Tour'), findsOneWidget);
  });

  testWidgets('OnboardingScreen works cleanly even without AdService registered',
      (WidgetTester tester) async {
    OnboardingBinding().dependencies();
    expect(Get.isRegistered<OnboardingController>(), isTrue);

    await tester.pumpWidget(
      const GetMaterialApp(
        home: OnboardingScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text("Get Started • Set Up Vault"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the onboarding page renders without overflow on compact screens',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put<AdService>(_FakeOnboardingAdService());

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.OnboardingScreen,
        getPages: getpages,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    expect(find.byType(OnboardingScreen), findsOneWidget);
  });
}
