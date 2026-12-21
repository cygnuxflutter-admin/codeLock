import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/modules/setting_screen/Setting_screen.dart';
import 'package:code_lock/modules/theme_screen/theme_screen.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/offline_backup_service.dart';
import 'package:code_lock/services/remote_config_service.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SpyRewardedAdService extends GetxService implements AdService {
  int rewardedCalls = 0;
  String? lastScreenName;
  String? lastLoadingMessage;
  bool simulateRewardEarned = true;

  @override
  bool get isAdsEnabled => true;

  @override
  bool get isRewardedEnabled => true;

  @override
  bool get isBannerEnabled => false;

  @override
  bool get isNativeEnabled => false;

  @override
  bool isScreenAdEnabled(String? screenName, String adType) =>
      adType == 'rewarded' &&
      RemoteConfigService.instance.isScreenAdEnabled(screenName, adType);

  @override
  String get bannerAdUnitId => '';

  @override
  String get nativeAdUnitId => '';

  @override
  void showRewardedAd({
    String? screenName,
    required BuildContext context,
    required VoidCallback onRewardEarned,
    VoidCallback? onFailed,
    String? loadingMessage,
  }) {
    rewardedCalls++;
    lastScreenName = screenName;
    lastLoadingMessage = loadingMessage;
    if (simulateRewardEarned) {
      onRewardEarned();
    } else {
      onFailed?.call();
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const localAuthChannelName = 'plugins.flutter.io/local_auth';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await LanguageScreenController().getLanguages();
    ThemeController.instance.nowProvider = DateTime.now;
    await ThemeController.instance.resetToDefault();
    await ThemeController.instance.resetProUnlockForTesting();
    OfflineBackupService.instance.exportOverrideForTesting = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel(localAuthChannelName),
      (MethodCall call) async {
        if (call.method == 'isDeviceSupported') return false;
        if (call.method == 'getAvailableBiometrics') return <String>[];
        return false;
      },
    );
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    RemoteConfigService.instance.clearFallbackForTesting();
    OfflineBackupService.instance.exportOverrideForTesting = null;
    ThemeController.instance.nowProvider = DateTime.now;
    await ThemeController.instance.resetProUnlockForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel(localAuthChannelName),
      null,
    );
    await Get.deleteAll(force: true);
  });

  group('ThemeController Pro Theme Unlock state', () {
    test('locks Pro presets initially, unlocks for 7 days, and expires afterwards',
        () async {
      DateTime fakeNow = DateTime(2026, 12, 7, 17, 0);
      final tc = ThemeController.instance;
      tc.nowProvider = () => fakeNow;

      expect(tc.isProThemesUnlocked, isFalse);
      expect(tc.isAccentPresetLocked(0), isFalse);
      expect(tc.isAccentPresetLocked(2), isFalse);
      expect(tc.isAccentPresetLocked(3), isTrue);
      expect(tc.isBgPresetLocked(1), isFalse);
      expect(tc.isBgPresetLocked(2), isTrue);
      expect(tc.isCardPresetLocked(2), isTrue);
      expect(tc.isTextPresetLocked(2), isTrue);
      expect(tc.isCustomPickerLocked, isTrue);

      await tc.unlockProThemes();
      expect(tc.isProThemesUnlocked, isTrue);
      expect(tc.proThemesRemainingLabel, '7d left');
      expect(tc.isAccentPresetLocked(3), isFalse);
      expect(tc.isBgPresetLocked(2), isFalse);
      expect(tc.isCustomPickerLocked, isFalse);

      // Advance past 7 days -> expires cleanly
      fakeNow = fakeNow.add(const Duration(days: 7, minutes: 1));
      expect(tc.isProThemesUnlocked, isFalse);
      expect(tc.isAccentPresetLocked(3), isTrue);
    });
  });

  group('ThemeScreen & Settingscreen Rewarded Ad integrations', () {
    testWidgets(
        'ThemeScreen prompts rewarded ad on locked Pro Accent and unlocks all Pro styles',
        (WidgetTester tester) async {
      final spyAds = _SpyRewardedAdService();
      Get.put<AdService>(spyAds);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: ThemeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pro_themes_unlock_card')), findsOneWidget);
      expect(find.byKey(const Key('pro_themes_unlock_btn')), findsOneWidget);
      expect(find.byKey(const Key('accent_lock_3')), findsOneWidget);

      // Tap locked Royal Purple (index 3)
      await tester.ensureVisible(find.byKey(const Key('accent_lock_3')));
      await tester.tap(find.byKey(const Key('accent_lock_3')));
      await tester.pumpAndSettle();

      expect(find.text('Unlock Pro Themes?'), findsOneWidget);
      await tester.tap(find.text('Watch Ad'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));

      expect(spyAds.rewardedCalls, 1);
      expect(spyAds.lastScreenName, 'theme_screen');
      expect(ThemeController.instance.isProThemesUnlocked, isTrue);
      expect(
        ThemeController.instance.accentColor.value.toARGB32(),
        ThemeController.accentPresets[3].color.toARGB32(),
      );
      expect(find.byKey(const Key('accent_lock_3')), findsNothing);
      expect(find.byKey(const Key('pro_themes_unlocked_badge')), findsOneWidget);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'Settingscreen triggers rewarded ad before exporting encrypted .cdlk backup',
        (WidgetTester tester) async {
      final spyAds = _SpyRewardedAdService();
      Get.put<AdService>(spyAds);

      int exportCalls = 0;
      OfflineBackupService.instance.exportOverrideForTesting = (_) async {
        exportCalls++;
      };

      await tester.pumpWidget(
        GetMaterialApp(
          home: Settingscreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final exportBtn =
          find.byKey(const Key('export_encrypted_backup_setting'));
      await tester.ensureVisible(exportBtn);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(exportBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Export Encrypted Backup'), findsWidgets);
      await tester.tap(find.text('Watch Ad'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));

      expect(spyAds.rewardedCalls, 1);
      expect(spyAds.lastScreenName, 'setting_screen');
      expect(
        spyAds.lastLoadingMessage,
        contains('.cdlk backup export'),
      );
      expect(exportCalls, 1);
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'ThemeScreen unlocks Pro presets directly without ad prompt when theme_screen rewarded ad is stopped in JSON',
        (WidgetTester tester) async {
      RemoteConfigService.instance.setFallbackJsonForTesting('''
{
  "parameters": {
    "is_ads_enabled_android": { "defaultValue": { "value": "true" } },
    "is_rewarded_enabled": { "defaultValue": { "value": "true" } },
    "screen_ads_config": {
      "defaultValue": {
        "value": "{\\"screens\\":{\\"theme_screen\\":{\\"rewarded\\":{\\"show\\":false}}}}"
      }
    }
  }
}
''');
      final spyAds = _SpyRewardedAdService();
      Get.put<AdService>(spyAds);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: ThemeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('pro_themes_unlock_card')), findsNothing);
      expect(find.byKey(const Key('accent_lock_3')), findsNothing);

      // Tap Royal Purple (index 3) directly -> applies without Watch Ad dialog
      final royalPurple = find.byTooltip('Royal Purple');
      await tester.ensureVisible(royalPurple);
      await tester.tap(royalPurple);
      await tester.pumpAndSettle();

      expect(find.text('Unlock Pro Themes?'), findsNothing);
      expect(spyAds.rewardedCalls, 0);
      expect(
        ThemeController.instance.accentColor.value.toARGB32(),
        ThemeController.accentPresets[3].color.toARGB32(),
      );
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'Settingscreen exports encrypted .cdlk backup without rewarded ad when export_backup is stopped in JSON',
        (WidgetTester tester) async {
      RemoteConfigService.instance.setFallbackJsonForTesting('''
{
  "parameters": {
    "is_ads_enabled_android": { "defaultValue": { "value": "true" } },
    "is_rewarded_enabled": { "defaultValue": { "value": "true" } },
    "screen_ads_config": {
      "defaultValue": {
        "value": "{\\"screens\\":{\\"setting_screen\\":{\\"rewarded\\":{\\"show\\":true,\\"backup\\":true,\\"export_backup\\":false}}}}"
      }
    }
  }
}
''');
      final spyAds = _SpyRewardedAdService();
      Get.put<AdService>(spyAds);

      int exportCalls = 0;
      OfflineBackupService.instance.exportOverrideForTesting = (_) async {
        exportCalls++;
      };

      await tester.pumpWidget(
        GetMaterialApp(
          home: Settingscreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      final exportBtn =
          find.byKey(const Key('export_encrypted_backup_setting'));
      await tester.ensureVisible(exportBtn);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(exportBtn);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Watch Ad'), findsNothing);
      expect(find.text('Export'), findsOneWidget);
      await tester.tap(find.text('Export'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(spyAds.rewardedCalls, 0);
      expect(exportCalls, 1);
      SingletonTimer().stopTimer();
    });
  });
}
