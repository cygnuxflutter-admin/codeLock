import 'package:code_lock/app_routes.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/analytics_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
  });

  group('Analytics Screen Normalization Tests', () {
    test('Correctly maps route paths to standardized snake_case screen names', () {
      expect(AnalyticsService.normalizeScreenName(AppRoutes.SplashScreen), 'splash_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.LoadingScreen), 'loading_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.OnboardingScreen), 'onboarding_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.OnboardingScreen2), 'onboarding_screen_2');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.OnboardingScreen3), 'onboarding_screen_3');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.OnboardingScreen4), 'onboarding_screen_4');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.StartScreen), 'start_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.HomeScreen), 'home_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.MasterPassword), 'master_password_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.SettingScreen), 'setting_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.LanguageScreen), 'language_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.FieldScreen), 'field_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.InformationScreen), 'information_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.Infoaddvalue), 'info_add_value_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.ChangeCodeLockScreen), 'change_codelock_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.DescriptionScreen), 'description_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.DisclaimerScreen), 'disclaimer_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.restoreScreen), 'restore_screen');
      expect(AnalyticsService.normalizeScreenName(AppRoutes.EditFieldScreen), 'edit_field_screen');
      expect(AnalyticsService.normalizeScreenName(null), 'unknown_screen');
      expect(AnalyticsService.normalizeScreenName(''), 'unknown_screen');
    });
  });

  group('Ad Abandonment & Active State Tracking Tests', () {
    test('markAdShowing correctly stores active ad info and markAdDismissed clears it', () async {
      expect(LocalData.getIsActiveAdShowing, false);

      await LocalData.markAdShowing(
        adType: 'interstitial',
        screenName: 'master_password_screen',
        unitId: 'ca-app-pub-3940256099942544/1033173712',
      );

      expect(LocalData.getIsActiveAdShowing, true);
      expect(LocalData.getActiveAdType, 'interstitial');
      expect(LocalData.getActiveAdScreen, 'master_password_screen');
      expect(LocalData.getActiveAdUnitId, 'ca-app-pub-3940256099942544/1033173712');
      expect(LocalData.getActiveAdStartTime, greaterThan(0));

      // Simulate ad dismissed
      await LocalData.markAdDismissed();

      expect(LocalData.getIsActiveAdShowing, false);
      expect(LocalData.getActiveAdType, '');
      expect(LocalData.getActiveAdScreen, '');
      expect(LocalData.getActiveAdUnitId, '');
      expect(LocalData.getActiveAdStartTime, 0);
    });
  });

  group('User Return & Retention Timestamp Tests', () {
    test('Tracks first launch and last session timestamps', () async {
      expect(LocalData.getFirstLaunchTimestamp, 0);
      expect(LocalData.getLastSessionTimestamp, 0);

      final now = DateTime.now().millisecondsSinceEpoch;
      await LocalData.setFirstLaunchTimestamp(now);
      await LocalData.setLastSessionTimestamp(now);

      expect(LocalData.getFirstLaunchTimestamp, now);
      expect(LocalData.getLastSessionTimestamp, now);
    });
  });
}
