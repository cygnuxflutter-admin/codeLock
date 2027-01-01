import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/record_detail/description_screen.dart';
import 'package:code_lock/app/modules/record_detail/description_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAppDataBase implements AppDataBase {
  _FakeAppDataBase({
    required this.titlesRows,
    required this.descriptionsRows,
  });

  final List<Map<String, dynamic>> titlesRows;
  final List<Map<String, dynamic>> descriptionsRows;

  final List<Map<String, dynamic>> updatedTitles = [];
  final List<Map<String, dynamic>> updatedDescriptions = [];

  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    if (table == Tables.titles) {
      return titlesRows.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (table == Tables.descriptions) {
      return descriptionsRows.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return <Map<String, dynamic>>[];
  }

  @override
  Future<void> updateRecord(String titleId, Map<String, dynamic>? title,
      List<Map<String, dynamic>> descriptions) async {
    for (final row in descriptions) {
      await updateDescription(row, Tables.descriptions, '${row['VALUE_ID']}');
    }
    if (title != null) await updateTitle(title, Tables.titles, titleId);
  }

  @override
  Future<int> updateTitle(
      Map<String, dynamic> data, String table, String id) async {
    updatedTitles.add(Map<String, dynamic>.from(data));
    for (int i = 0; i < titlesRows.length; i++) {
      if (titlesRows[i]['TITLE_ID'] == id) {
        titlesRows[i] = Map<String, dynamic>.from(data);
      }
    }
    return 1;
  }

  @override
  Future<int> updateDescription(
      Map<String, dynamic> data, String table, String id) async {
    updatedDescriptions.add(Map<String, dynamic>.from(data));
    for (int i = 0; i < descriptionsRows.length; i++) {
      if (descriptionsRows[i]['VALUE_ID'] == id) {
        descriptionsRows[i] = Map<String, dynamic>.from(data);
      }
    }
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _FakeAppDataBase fakeDb;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await ThemeController.instance.resetToDefault();

    fakeDb = _FakeAppDataBase(
      titlesRows: [
        {
          'CAT_ID': 'cat_bank',
          'TITLE_ID': 'title_hdfc',
          'TITLE_NAME': 'HDFC',
          'OPENED_COUNT': '1',
        },
      ],
      descriptionsRows: [
        {
          'CAT_ID': 'cat_bank',
          'SUB_ID': 'sub_acc',
          'SUB_NAME': 'Account Number',
          'SUB_FIELD_TYPE': '0',
          'TITLE_ID': 'title_hdfc',
          'TITLE_NAME': 'HDFC',
          'VALUE_ID': 'val_acc',
          'VALUE': EncryptionHelper.encryptText('213567954397'),
        },
        {
          'CAT_ID': 'cat_bank',
          'SUB_ID': 'sub_branch',
          'SUB_NAME': 'Branch Number',
          'SUB_FIELD_TYPE': '0',
          'TITLE_ID': 'title_hdfc',
          'TITLE_NAME': 'HDFC',
          'VALUE_ID': 'val_branch',
          'VALUE': EncryptionHelper.encryptText('435687657865'),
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
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 150));
  }

  Future<DescriptionScreenController> pumpDescriptionScreen(
    WidgetTester tester, {
    bool isEditMode = false,
  }) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final controller = Get.put(
      DescriptionScreenController(
        appDataBase: fakeDb,
        initialArgs: {
          'titleId': 'title_hdfc',
          'titleName': 'HDFC',
          'isEditMode': isEditMode,
        },
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        home: DescriptionScreen(),
      ),
    );
    await pumpFrames(tester);
    return controller;
  }

  testWidgets(
      'Read-Only View shows AppBar & Card edit buttons and toggles into Edit Mode cleanly',
      (WidgetTester tester) async {
    final controller = await pumpDescriptionScreen(tester, isEditMode: false);

    expect(controller.enable.value, isFalse);
    expect(find.text('Editing'), findsNothing);
    expect(find.byKey(const Key('description_appbar_edit_button')),
        findsOneWidget);
    expect(
        find.byKey(const Key('description_card_edit_button')), findsOneWidget);
    expect(find.byKey(const Key('description_save_edits_button')),
        findsNothing);

    await tester.tap(find.byKey(const Key('description_card_edit_button')));
    await pumpFrames(tester);

    expect(controller.enable.value, isTrue);
    expect(find.text('Editing'), findsOneWidget);
    expect(find.byKey(const Key('description_appbar_cancel_button')),
        findsOneWidget);
    expect(find.byKey(const Key('description_card_cancel_button')),
        findsOneWidget);
    expect(find.byKey(const Key('description_save_edits_button')),
        findsOneWidget);

    SingletonTimer().stopTimer();
  });

  testWidgets('Simple mode that hides Delete and Edit shows no edit button',
      (WidgetTester tester) async {
    await LocalData.setFlag(SharedKey.simpleMode, true);
    await pumpDescriptionScreen(tester, isEditMode: false);
    const buttons = [
      Key('description_appbar_edit_button'),
      Key('description_card_edit_button'),
    ];
    for (final key in buttons) {
      expect(find.byKey(key), findsNothing);
    }
    await LocalData.setFlag(SharedKey.simpleMode, false);
    SingletonTimer().stopTimer();
  });

  testWidgets(
      'Canceling Edit Mode reverts unsaved changes and restores Read-Only View',
      (WidgetTester tester) async {
    final controller = await pumpDescriptionScreen(tester, isEditMode: false);

    await tester.tap(find.byKey(const Key('description_appbar_edit_button')));
    await pumpFrames(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'HDFC').last,
      'ICICI',
    );
    await tester.enterText(
      find.widgetWithText(TextField, '213567954397'),
      '999888777666',
    );
    await tester.pump();

    expect(controller.titleEdit.text, 'ICICI');
    expect(controller.dataIn[0].value?.text, '999888777666');

    await tester.tap(find.byKey(const Key('description_appbar_cancel_button')));
    await pumpFrames(tester);

    expect(controller.enable.value, isFalse);
    expect(controller.titleEdit.text, 'HDFC');
    expect(controller.dataIn[0].value?.text, '213567954397');
    expect(find.text('Editing'), findsNothing);
    expect(fakeDb.updatedDescriptions, isEmpty);
    expect(fakeDb.updatedTitles, isEmpty);

    SingletonTimer().stopTimer();
  });

  testWidgets(
      'Saving edits validates, persists updated encrypted data, and returns to Read-Only View',
      (WidgetTester tester) async {
    final controller = await pumpDescriptionScreen(tester, isEditMode: false);

    await tester.tap(find.byKey(const Key('description_card_edit_button')));
    await pumpFrames(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'HDFC').last,
      'HDFC Savings',
    );
    await tester.enterText(
      find.widgetWithText(TextField, '213567954397'),
      '112233445566',
    );
    await tester.pump();

    await tester.ensureVisible(
      find.byKey(const Key('description_save_edits_button')),
    );
    await tester.tap(find.byKey(const Key('description_save_edits_button')));
    await pumpFrames(tester);

    expect(fakeDb.updatedTitles.length, 1);
    expect(fakeDb.updatedTitles.first['TITLE_NAME'], 'HDFC Savings');

    expect(fakeDb.updatedDescriptions.length, 2);
    expect(fakeDb.updatedDescriptions[0]['TITLE_NAME'], 'HDFC Savings');
    expect(
      EncryptionHelper.decryptText(fakeDb.updatedDescriptions[0]['VALUE']),
      '112233445566',
    );

    expect(controller.enable.value, isFalse);
    expect(controller.currentTitle.value, 'HDFC Savings');
    expect(find.text('Editing'), findsNothing);
    expect(find.text('Edited Successfully'), findsOneWidget);

    SingletonTimer().stopTimer();
  });

  testWidgets(
      'Empty title is blocked by validation when saving edits',
      (WidgetTester tester) async {
    await pumpDescriptionScreen(tester, isEditMode: false);

    await tester.tap(find.byKey(const Key('description_card_edit_button')));
    await pumpFrames(tester);

    await tester.enterText(
      find.widgetWithText(TextField, 'HDFC').last,
      '',
    );
    await tester.pump();

    await tester.ensureVisible(
      find.byKey(const Key('description_save_edits_button')),
    );
    await tester.tap(find.byKey(const Key('description_save_edits_button')));
    await pumpFrames(tester);

    expect(fakeDb.updatedTitles, isEmpty);
    expect(fakeDb.updatedDescriptions, isEmpty);
    expect(find.text('Enter a title'), findsOneWidget);

    SingletonTimer().stopTimer();
  });

  testWidgets(
      'Opening directly with isEditMode true navigates back after saving edits',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Get.put(
      DescriptionScreenController(
        appDataBase: fakeDb,
        initialArgs: {
          'titleId': 'title_hdfc',
          'titleName': 'HDFC',
          'isEditMode': true,
        },
      ),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () {
                  Get.to(() => DescriptionScreen());
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await pumpFrames(tester);

    await tester.tap(find.text('Open'));
    await pumpFrames(tester);

    expect(find.text('Editing'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextField, '213567954397'),
      '556677889900',
    );
    await tester.pump();

    await tester.ensureVisible(
      find.byKey(const Key('description_save_edits_button')),
    );
    await tester.tap(find.byKey(const Key('description_save_edits_button')));
    await pumpFrames(tester);
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Open'), findsOneWidget);
    expect(fakeDb.updatedDescriptions.length, 2);
    expect(
      EncryptionHelper.decryptText(fakeDb.updatedDescriptions[0]['VALUE']),
      '556677889900',
    );

    SingletonTimer().stopTimer();
  });

  testWidgets(
      'DescriptionScreen loading indicator uses accentVibrant instead of white',
      (WidgetTester tester) async {
    final controller = await pumpDescriptionScreen(tester, isEditMode: false);
    controller.status.value = Status.loading;
    await tester.pump();

    final indicator = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(indicator.color, CodeLockColor.accentVibrant);
    expect(indicator.color, isNot(Colors.white));

    SingletonTimer().stopTimer();
  });
}
