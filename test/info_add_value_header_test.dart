import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCategoryAppDataBase implements AppDataBase {
  _FakeCategoryAppDataBase({
    required this.catMainRows,
    required this.subCatRows,
  });

  final List<Map<String, dynamic>> catMainRows;
  final List<Map<String, dynamic>> subCatRows;

  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    if (table == Tables.catMain) {
      return catMainRows.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (table == Tables.subCat) {
      return subCatRows.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return <Map<String, dynamic>>[];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAdService extends GetxService implements AdService {
  @override
  bool get isBannerEnabled => false;

  @override
  bool isScreenAdEnabled(String? screenName, String adType) => false;

  @override
  String get bannerAdUnitId => '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeCategoryAppDataBase fakeDb;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await ThemeController.instance.resetToDefault();
    Get.put<AdService>(_FakeAdService());

    fakeDb = _FakeCategoryAppDataBase(
      catMainRows: [
        {
          'CAT_ID': 'cat_bank',
          'CAT_IMG': 'i1',
          'CAT_NAME': 'Bank Accounts',
          'OPENED_COUNT': '0',
        },
        {
          'CAT_ID': 'cat_email',
          'CAT_IMG': 'i8',
          'CAT_NAME': 'Email Accounts',
          'OPENED_COUNT': '0',
        },
      ],
      subCatRows: [
        {
          'CAT_ID': 'cat_bank',
          'SUB_ID': 'sub_acc',
          'SUB_NAME': 'Account Number',
          'SUB_FIELD_TYPE': '0',
          'IS_MANDATORY': '2',
        },
        {
          'CAT_ID': 'cat_email',
          'SUB_ID': 'sub_pop3',
          'SUB_NAME': 'POP3 Server',
          'SUB_FIELD_TYPE': '1',
          'IS_MANDATORY': '2',
        },
      ],
    );
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    await Get.deleteAll(force: true);
  });

  Future<void> pumpFrames(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets(
      'Shows category name from route Map arguments instead of generic Add Value',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = Get.put(
      InfoAddValueScreenController(
        appDataBase: fakeDb,
        initialArgs: {
          'catId': 'cat_bank',
          'catName': 'Bank Accounts',
        },
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        home: Infoaddvalue(),
      ),
    );
    await pumpFrames(tester);

    expect(controller.catIdData, 'cat_bank');
    expect(find.text('Bank Accounts'), findsOneWidget);
    expect(find.text('Add Value'), findsNothing);
    expect(find.text('Account Number'), findsWidgets);

    SingletonTimer().stopTimer();
  });

  testWidgets(
      'Resolves category name from CAT_MAIN when only string catId is passed',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = Get.put(
      InfoAddValueScreenController(
        appDataBase: fakeDb,
        initialArgs: 'cat_email',
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        home: Infoaddvalue(),
      ),
    );
    await pumpFrames(tester);

    expect(controller.catIdData, 'cat_email');
    expect(find.text('Email Accounts'), findsOneWidget);
    expect(find.text('Add Value'), findsNothing);
    expect(find.text('POP3 Server'), findsWidgets);

    SingletonTimer().stopTimer();
  });

  testWidgets('Falls back to Add Value when category cannot be resolved',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = Get.put(
      InfoAddValueScreenController(
        appDataBase: fakeDb,
        initialArgs: 'unknown_cat',
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        home: Infoaddvalue(),
      ),
    );
    await pumpFrames(tester);

    expect(controller.catName.value, isEmpty);
    expect(find.text('Add Value'), findsOneWidget);

    SingletonTimer().stopTimer();
  });
}
