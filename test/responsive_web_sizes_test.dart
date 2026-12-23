import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:code_lock/custom/extension/extension.dart';
import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/modules/add_field_screen/field_screen.dart';
import 'package:code_lock/modules/change_codelock_screen/change_codelock.dart';
import 'package:code_lock/modules/change_codelock_screen/change_codelock_controller.dart';
import 'package:code_lock/modules/description_detail/Description_screen.dart';
import 'package:code_lock/modules/description_detail/Description_screen_controller.dart';
import 'package:code_lock/modules/home_screen/home_screen.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart';
import 'package:code_lock/modules/info_add_value_screen/Info_add_value_screen.dart';
import 'package:code_lock/modules/info_add_value_screen/Info_add_value_screen_controller.dart';
import 'package:code_lock/modules/information_screen/Information_screen.dart';
import 'package:code_lock/modules/information_screen/Information_screen_controller.dart'
    as info_ctrl;
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/modules/loading_screen/loading_screen.dart';
import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/modules/master_password/master_password_screen_controller.dart';
import 'package:code_lock/modules/start_screen/Start_Screen.dart';
import 'package:code_lock/modules/start_screen/start_screen_controller.dart';
import 'package:code_lock/modules/theme_screen/theme_screen.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/remote_config_service.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeResponsiveDb implements AppDataBase {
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
        {
          'CAT_ID': 'c_card',
          'CAT_IMG': 'i5',
          'CAT_NAME': 'Credit Cards',
          'OPENED_COUNT': '3',
        },
        {
          'CAT_ID': 'c_car',
          'CAT_IMG': 'i2',
          'CAT_NAME': 'Cars',
          'OPENED_COUNT': '2',
        },
        {
          'CAT_ID': 'c_license',
          'CAT_IMG': 'i8',
          'CAT_NAME': 'License',
          'OPENED_COUNT': '1',
        },
      ];
    }
    if (table == Tables.titles) {
      return [
        {
          'CAT_ID': 'c_bank',
          'TITLE_ID': 't_sbi',
          'TITLE_NAME': 'sbi',
          'OPENED_COUNT': '2',
        },
      ];
    }
    if (table == Tables.subCat) {
      return [
        {
          'CAT_ID': 'c_bank',
          'SUB_ID': 's_acc',
          'SUB_NAME': 'Account Number',
          'SUB_FIELD_TYPE': '0',
          'IS_MANDATORY': '2',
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const adsChannelName = 'plugins.flutter.io/google_mobile_ads';
  final viewports = <String, Size>{
    'compact_mobile_320': const Size(320, 568),
    'mobile_375': const Size(375, 812),
    'tablet_768': const Size(768, 1024),
    'short_web_900x500': const Size(900, 500),
    'desktop_web_1440': const Size(1440, 900),
  };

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

  test('ResponsiveLayout scales columns, padding, OTP boxes, and buttons cleanly',
      () {
    expect(ResponsiveLayout.gridColumns(320), 2);
    expect(ResponsiveLayout.gridColumns(420), 2);
    expect(ResponsiveLayout.gridColumns(768), 3);
    expect(ResponsiveLayout.gridColumns(1440), 4);

    expect(
      ResponsiveLayout.contentHorizontalPadding(320, maxWidth: 1040),
      20.0,
    );
    expect(
      ResponsiveLayout.contentHorizontalPadding(1440, maxWidth: 1040),
      200.0,
    );

    expect(ResponsiveLayout.otpContainerWidth(320), 270.0);
    expect(ResponsiveLayout.otpContainerWidth(1440), 340.0);
    expect(ResponsiveLayout.clampedButtonSize(1440).width, 340.0);
  });

  for (final entry in viewports.entries) {
    testWidgets('Key screens render without overflow at ${entry.key}',
        (WidgetTester tester) async {
      tester.view.physicalSize = entry.value;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      Get.put<AdService>(_SilentAdService());
      Get.put(HomeScreenController(appDataBase: _FakeResponsiveDb()));

      // 1. HomeScreen
      await tester.pumpWidget(const GetMaterialApp(home: HomeScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Bank Accounts'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bank Accounts'), findsOneWidget);

      // On wide desktop web, verify cards stay bounded (not edge-to-edge stretched)
      if (entry.value.width >= 1200) {
        final cardSize = tester.getSize(find.text('Bank Accounts').first);
        expect(cardSize.width, lessThan(400));
      }

      // 2. InformationScreen
      Get.put(
        info_ctrl.InformationScreenController(
          appDataBase: _FakeResponsiveDb(),
        ),
      );
      await tester.pumpWidget(
        GetMaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Get.to(
                  () => const InformationScreen(),
                  arguments: const {
                    'catId': 'c_bank',
                    'catName': 'Bank Accounts',
                    'imgId': 'i1',
                  },
                );
              },
              child: const Text('OpenInfo'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('OpenInfo'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);
      expect(find.text('sbi'), findsOneWidget);

      // 3. DescriptionScreen
      Get.put(
        DescriptionScreenController(
          appDataBase: _FakeResponsiveDb(),
          initialArgs: {
            'titleId': 't_sbi',
            'titleName': 'sbi',
            'catId': 'c_bank',
            'catName': 'Bank Accounts',
            'imgId': 'i1',
            'isEditMode': true,
          },
        ),
      );
      await tester.pumpWidget(GetMaterialApp(home: DescriptionScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      // 4. Infoaddvalue
      Get.put(
        InfoAddValueScreenController(
          appDataBase: _FakeResponsiveDb(),
          initialArgs: {
            'catId': 'c_bank',
            'catName': 'Bank Accounts',
            'imgId': 'i1',
          },
        ),
      );
      await tester.pumpWidget(GetMaterialApp(home: Infoaddvalue()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      // 5. MasterPassword (PIN & Password modes)
      Get.put(MasterPasswordScreenController());
      await tester.pumpWidget(const GetMaterialApp(home: MasterPassword()));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.takeException(), isNull);

      // 6. LoadingScreen
      await tester.pumpWidget(GetMaterialApp(
        home: const LoadingScreen(),
        onGenerateRoute: (_) =>
            MaterialPageRoute<void>(builder: (_) => const SizedBox()),
      ));
      await tester.pump(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);

      // 7. StartScreen
      Get.put(StartScreenController());
      await tester.pumpWidget(const GetMaterialApp(home: StartScreen()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      // 8. FieldScreen
      await tester.pumpWidget(const GetMaterialApp(home: FieldScreen()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      // 9. ChangeCodeLockScreen
      Get.put(ChangeCodeLockScreenController());
      await tester.pumpWidget(
        const GetMaterialApp(home: ChangeCodeLockScreen()),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);

      // 10. ThemeScreen
      await tester.pumpWidget(const GetMaterialApp(home: ThemeScreen()));
      await tester.pump(const Duration(milliseconds: 150));
      expect(tester.takeException(), isNull);

      // Flush timers before disposal
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 3500));
      SingletonTimer().stopTimer();
    });
  }
}
