import 'package:code_lock/app_routes.dart';
import 'package:code_lock/get_page.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/modules/onboarding/onboarding_binding.dart';
import 'package:code_lock/modules/onboarding/onboarding_controller.dart';
import 'package:code_lock/modules/onboarding/onboarding_screen.dart';
import 'package:code_lock/modules/onboarding/onboarding_screen_2.dart';
import 'package:code_lock/modules/onboarding/onboarding_screen_3.dart';
import 'package:code_lock/modules/onboarding/onboarding_screen_4.dart';
import 'package:code_lock/modules/start_screen/Start_Screen.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/widget/code_lock_banner_ad.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOnboardingAdService extends GetxService implements AdService {
  final List<String?> actionClickScreens = [];

  @override
  bool get isBannerEnabled => false;

  @override
  bool get isNativeEnabled => false;

  @override
  bool isScreenAdEnabled(String? screenName, String adType) => false;

  @override
  String get bannerAdUnitId => '';

  @override
  void onActionClick({String? screenName, required VoidCallback onProceed}) {
    actionClickScreens.add(screenName);
    onProceed();
  }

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

  testWidgets(
      'Each Next tap opens a new onboarding screen while keeping 1/4-4/4, 4 dots, and ads',
      (WidgetTester tester) async {
    final fakeAds = _FakeOnboardingAdService();
    Get.put<AdService>(fakeAds);

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.OnboardingScreen,
        getPages: getpages,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Screen 1 checks
    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text("1/4"), findsOneWidget);
    expect(find.text("Next"), findsOneWidget);
    expect(find.text("ZERO-KNOWLEDGE SECURITY"), findsOneWidget);
    expect(find.text("Military-Grade\nAES-256 Vault"), findsOneWidget);
    expect(
      tester.widget<CodeLockBannerAd>(find.byType(CodeLockBannerAd)).screenName,
      'onboarding_screen',
    );
    expect(find.textContaining("Biometric"), findsNothing);
    expect(find.textContaining("Fingerprint"), findsNothing);

    // Next -> opens Screen 2
    await tester.tap(find.text("Next"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(fakeAds.actionClickScreens, ['onboarding_screen']);
    expect(find.byType(OnboardingScreen2), findsOneWidget);
    expect(Get.currentRoute, AppRoutes.OnboardingScreen2);
    expect(find.text("2/4"), findsOneWidget);
    expect(find.text("HOW IT WORKS • 3 STEPS"), findsOneWidget);
    expect(find.text("Pick Category, Save &\nStar Favorites"), findsOneWidget);
    expect(
      tester.widget<CodeLockBannerAd>(find.byType(CodeLockBannerAd)).screenName,
      'onboarding_screen_2',
    );

    // Interactive workflow tabs inside Screen 2
    await tester.tap(find.text("2. Save"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text("Add Record • Web Logins"), findsOneWidget);

    await tester.tap(find.text("3. Star"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.text("STARRED SHORTCUTS"), findsOneWidget);

    // Next -> opens Screen 3
    await tester.tap(find.text("Next"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      fakeAds.actionClickScreens,
      ['onboarding_screen', 'onboarding_screen_2'],
    );
    expect(find.byType(OnboardingScreen3), findsOneWidget);
    expect(Get.currentRoute, AppRoutes.OnboardingScreen3);
    expect(find.text("3/4"), findsOneWidget);
    expect(find.text("PIN & PASSWORD LOCK"), findsOneWidget);
    expect(
      tester.widget<CodeLockBannerAd>(find.byType(CodeLockBannerAd)).screenName,
      'onboarding_screen_3',
    );

    // Next -> opens Screen 4
    await tester.tap(find.text("Next"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(
      fakeAds.actionClickScreens,
      ['onboarding_screen', 'onboarding_screen_2', 'onboarding_screen_3'],
    );
    expect(find.byType(OnboardingScreen4), findsOneWidget);
    expect(Get.currentRoute, AppRoutes.OnboardingScreen4);
    expect(find.text("4/4"), findsOneWidget);
    expect(find.text("TOOLS & SAFE BACKUP"), findsOneWidget);
    expect(find.text("Generate, Audit &\nBack Up Safely"), findsOneWidget);
    expect(find.text("Get Started • Set Up Vault"), findsOneWidget);
    expect(
      tester.widget<CodeLockBannerAd>(find.byType(CodeLockBannerAd)).screenName,
      'onboarding_screen_4',
    );

    // Back button pops from Screen 4 -> Screen 3
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(OnboardingScreen3), findsOneWidget);
    expect(Get.currentRoute, AppRoutes.OnboardingScreen3);
  });

  testWidgets(
      'Onboarding opened from Settings navigates across screens and returns cleanly to Settings',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'isLogin': true});
    await LocalData.init();

    final fakeAds = _FakeOnboardingAdService();
    Get.put<AdService>(fakeAds);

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

    // Step through 1 -> 2 -> 3 -> 4 via Next
    for (int i = 0; i < 3; i++) {
      await tester.tap(find.text("Next"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    expect(find.byType(OnboardingScreen4), findsOneWidget);
    expect(find.text("Launch Live Home Tour"), findsOneWidget);
    expect(find.text("Done • Back to Settings"), findsOneWidget);

    await tester.tap(find.text("Done • Back to Settings"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('Open Tour'), findsOneWidget);
    expect(
      fakeAds.actionClickScreens,
      [
        'onboarding_screen',
        'onboarding_screen_2',
        'onboarding_screen_3',
        'onboarding_screen_4',
      ],
    );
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

    expect(find.text("1/4"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
      'Get Started completes onboarding, triggers ad click, and opens StartScreen',
      (WidgetTester tester) async {
    final fakeAds = _FakeOnboardingAdService();
    Get.put<AdService>(fakeAds);

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.OnboardingScreen4,
        getPages: getpages,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(OnboardingScreen4), findsOneWidget);
    expect(find.text("4/4"), findsOneWidget);
    expect(LocalData.getIsOnboardingDone, isFalse);

    await tester.tap(find.text("Get Started • Set Up Vault"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(LocalData.getIsOnboardingDone, isTrue);
    expect(fakeAds.actionClickScreens, ['onboarding_screen_4']);
    expect(find.byType(StartScreen), findsOneWidget);
    expect(Get.currentRoute, AppRoutes.StartScreen);
  });

  testWidgets('Tapping bottom indicator dots navigates cleanly between screens',
      (WidgetTester tester) async {
    final fakeAds = _FakeOnboardingAdService();
    Get.put<AdService>(fakeAds);

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.OnboardingScreen,
        getPages: getpages,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Jump from Screen 1 directly to Screen 3 via 3rd dot
    await tester.tap(find.byKey(const ValueKey('onboarding_dot_2')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OnboardingScreen3), findsOneWidget);
    expect(find.text("3/4"), findsOneWidget);

    // Jump back to Screen 1 via 1st dot
    await tester.tap(find.byKey(const ValueKey('onboarding_dot_0')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(find.text("1/4"), findsOneWidget);
    expect(
      fakeAds.actionClickScreens,
      ['onboarding_screen', 'onboarding_screen_3'],
    );
  });

  testWidgets('All 4 onboarding screens render without overflow on compact screens',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final fakeAds = _FakeOnboardingAdService();
    Get.put<AdService>(fakeAds);

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.OnboardingScreen,
        getPages: getpages,
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);

    for (int i = 0; i < 3; i++) {
      await tester.tap(find.text("Next"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(tester.takeException(), isNull);
    }

    expect(find.byType(OnboardingScreen4), findsOneWidget);
    expect(find.text("4/4"), findsOneWidget);
  });
}
