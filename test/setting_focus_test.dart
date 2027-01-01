import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/settings/setting_screen.dart';
import 'package:code_lock/app/modules/theme/theme_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/assistant/assistant_command.dart';
import 'package:code_lock/app/data/services/assistant/assistant_settings.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:code_lock/app/core/widgets/setting_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SilentAdService extends GetxService implements AdService {
  @override
  bool isShowingAd = false;

  @override
  bool isIntentSuppressed = false;

  @override
  bool get wasAdRecentlyDismissed => false;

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

const _mark = Key('setting_focus_mark');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({'before': 'same'});
    await LocalData.init();
    await LanguageScreenController().getLanguages();
    Get.testMode = true;
    Get.put<AdService>(_SilentAdService());
  });
  tearDown(() {
    SingletonTimer().stopTimer();
    Get.reset();
  });

  Future<void> open(WidgetTester tester, String route, String? row) async {
    tester.view.physicalSize = const Size(800, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      home: const Scaffold(),
      getPages: [
        GetPage(name: AppRoutes.SettingScreen, page: () => Settingscreen()),
        GetPage(name: AppRoutes.ThemeScreen, page: () => const ThemeScreen()),
      ],
    ));
    Get.toNamed(route, arguments: row == null ? null : SettingFocus.on(row));
    // Not pumpAndSettle: it would run past the mark.
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  double strength(WidgetTester tester) {
    final box = tester.widget<DecoratedBox>(find.byKey(_mark)).decoration
        as BoxDecoration;
    return (box.border! as Border).top.color.a;
  }

  final rows = {
    for (final action in VaultChecklistAction.values)
      settingRowFor(action): AppRoutes.SettingScreen,
    'change_passcode_setting': AppRoutes.SettingScreen,
    for (final setting in AppSetting.values)
      if (AssistantSettings.rowOf(setting) != null)
        AssistantSettings.rowOf(setting)!: AssistantSettings.screenOf(setting),
  };

  for (final row in rows.entries) {
    testWidgets('${row.key} is shown, marked and left unchanged',
        (tester) async {
      final prefs = await SharedPreferences.getInstance();
      Map<String, Object?> saved() =>
          {for (final key in prefs.getKeys()) key: prefs.get(key)};
      final before = saved();

      await open(tester, row.value, row.key);
      expect(find.byKey(_mark), findsOneWidget);
      if (row.value == AppRoutes.SettingScreen) {
        expect(
            find.ancestor(
                of: find.byKey(_mark), matching: find.byKey(Key(row.key))),
            findsOneWidget);
      }
      final place = tester.getRect(find.byKey(_mark));
      expect(place.top, greaterThanOrEqualTo(0));
      expect(place.top, lessThan(400));
      expect(strength(tester), greaterThan(0.2));

      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
      expect(strength(tester), 0);
      expect(saved(), before);
      SingletonTimer().stopTimer();
    });
  }

  testWidgets('Settings opened the usual way marks nothing', (tester) async {
    await open(tester, AppRoutes.SettingScreen, null);
    expect(find.byKey(_mark), findsNothing);
    SingletonTimer().stopTimer();
  });
}
