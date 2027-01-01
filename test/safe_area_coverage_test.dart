import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/add_field/field_screen.dart';
import 'package:code_lock/app/modules/add_field/field_screen_controller.dart';
import 'package:code_lock/app/modules/home/home_screen.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/record_list/information_screen.dart';
import 'package:code_lock/app/modules/record_list/information_screen_controller.dart'
    as info_ctrl;
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/settings/setting_screen.dart';
import 'package:code_lock/app/modules/theme/theme_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/modules/record_list/widgets/code_lock_infocell.dart';
import 'package:code_lock/app/core/widgets/password_generator_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeSafeAreaDb implements AppDataBase {
  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    if (table == Tables.catMain) {
      return [
        {
          'CAT_ID': 'c_bank',
          'CAT_IMG': 'i1',
          'CAT_NAME': 'Bank Accounts',
          'OPENED_COUNT': '4',
        },
      ];
    }
    if (table == Tables.titles) {
      return [
        {
          'CAT_ID': 'c_bank',
          'TITLE_ID': 't_sbi',
          'TITLE_NAME': 'SBI',
          'OPENED_COUNT': '1',
        },
      ];
    }
    return <Map<String, dynamic>>[];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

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

Widget _withSystemPadding(Widget child) {
  return MediaQuery(
    data: const MediaQueryData(
      size: Size(390, 844),
      padding: EdgeInsets.only(top: 44, bottom: 48, left: 16, right: 16),
      viewPadding: EdgeInsets.only(top: 44, bottom: 48, left: 16, right: 16),
    ),
    child: child,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const adsChannelName = 'plugins.flutter.io/google_mobile_ads';

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      SharedKey.password: '1234',
      SharedKey.pass: false,
      SharedKey.isQuickGuideDismissed: true,
      SharedKey.isHomeCoachDone: true,
    });
    await LocalData.init();
    await LanguageScreenController().getLanguages();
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

  testWidgets(
      'Main screens keep full SafeArea (top, bottom, left, right) around body content',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put<AdService>(_SilentAdService());
    Get.put(HomeScreenController(appDataBase: _FakeSafeAreaDb()));

    // 1. HomeScreen
    await tester.pumpWidget(
      _withSystemPadding(const GetMaterialApp(home: HomeScreen())),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final homeSafeArea = tester.widget<SafeArea>(find.byType(SafeArea).first);
    expect(homeSafeArea.top, isTrue);
    expect(homeSafeArea.bottom, isTrue);
    expect(homeSafeArea.left, isTrue);
    expect(homeSafeArea.right, isTrue);

    // 2. InformationScreen
    Get.put(
      info_ctrl.InformationScreenController(appDataBase: _FakeSafeAreaDb()),
    );
    await tester.pumpWidget(
      _withSystemPadding(
        GetMaterialApp(
          home: Builder(
            builder: (ctx) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (Get.currentRoute == '/') {
                  Get.to(
                    () => InformationScreen(),
                    arguments: {'catId': 'c_bank', 'catName': 'Bank Accounts'},
                  );
                }
              });
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    final infoSafeArea = tester.widget<SafeArea>(find.byType(SafeArea).first);
    expect(infoSafeArea.top, isTrue);
    expect(infoSafeArea.bottom, isTrue);

    // 3. SettingScreen
    await tester.pumpWidget(
      _withSystemPadding(GetMaterialApp(home: Settingscreen())),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final settingSafeArea =
        tester.widget<SafeArea>(find.byType(SafeArea).first);
    expect(settingSafeArea.top, isTrue);
    expect(settingSafeArea.bottom, isTrue);

    // 4. ThemeScreen
    await tester.pumpWidget(
      _withSystemPadding(const GetMaterialApp(home: ThemeScreen())),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    final themeSafeArea = tester.widget<SafeArea>(find.byType(SafeArea).first);
    expect(themeSafeArea.top, isTrue);
    expect(themeSafeArea.bottom, isTrue);
  });

  testWidgets(
      'Bottom sheets keep action content above bottom system inset via SafeArea',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put<AdService>(_SilentAdService());
    Get.put(FieldScreenController());

    // 1. PasswordGeneratorSheet
    await tester.pumpWidget(
      _withSystemPadding(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () => PasswordGeneratorSheet.show(context),
                  child: const Text('Open Generator'),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Generator'));
    await tester.pumpAndSettle();

    final copyBtnRect = tester.getRect(find.text('Copy Password'));
    expect(copyBtnRect.bottom, lessThanOrEqualTo(844 - 48));

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    // 2. InfoCell action sheet
    await tester.pumpWidget(
      _withSystemPadding(
        GetMaterialApp(
          home: Scaffold(
            body: InfoCell(
              TitleName: 'My Bank',
              categoryName: 'Bank Accounts',
              onEdit: () {},
              onDelete: () {},
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();

    final cancelRect = tester.getRect(find.text('Cancel'));
    expect(cancelRect.bottom, lessThanOrEqualTo(844 - 48));

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    // 3. FieldScreen icon picker bottom sheet
    await tester.pumpWidget(
      _withSystemPadding(const GetMaterialApp(home: FieldScreen())),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));

    await tester.tap(find.byType(Image).first);
    await tester.pumpAndSettle();

    final selectIconSafeAreas = tester.widgetList<SafeArea>(find.byType(SafeArea));
    expect(selectIconSafeAreas.any((sa) => sa.bottom == true && !sa.top), isTrue);

    SingletonTimer().stopTimer();
  });
}
