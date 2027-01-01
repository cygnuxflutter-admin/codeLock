import 'dart:io';

import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/assistant/vault_assistant_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/assistant/assistant_command.dart';
import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Keeps one vault in memory.
class _Db implements AppDataBase {
  final titles = <Map<String, dynamic>>[];
  final values = <Map<String, dynamic>>[];

  void add(String id, String name) {
    titles.add({
      'CAT_ID': '3',
      'TITLE_ID': id,
      'TITLE_NAME': name,
      'OPENED_COUNT': '0',
    });
    values.add({
      'CAT_ID': '3',
      'SUB_ID': '$id-s',
      'SUB_NAME': 'User Name',
      'SUB_FIELD_TYPE': '1',
      'TITLE_ID': id,
      'TITLE_NAME': name,
      'VALUE_ID': '$id-v',
      'VALUE': EncryptionHelper.encryptText('asha'),
    });
  }

  Set<String> get ids => {for (final row in titles) '${row['TITLE_ID']}'};

  @override
  Future<List<Map<String, dynamic>>> query(String table) async => [
        for (final row in table == Tables.titles
            ? titles
            : table == Tables.descriptions
                ? values
                : const <Map<String, dynamic>>[])
          Map<String, dynamic>.from(row),
      ];

  @override
  Future<DeletedRecord?> deleteRecord(String titleId) async {
    bool isIt(Map<String, dynamic> row) => row['TITLE_ID'] == titleId;
    final title = titles.firstWhere(isIt);
    final record = DeletedRecord(title, values.where(isIt).toList());
    titles.removeWhere(isIt);
    values.removeWhere(isIt);
    return record;
  }

  @override
  Future<bool> putBackRecord(DeletedRecord record) async {
    titles.add(record.title);
    values.addAll(record.values);
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  setUp(() async {
    SharedPreferences.setMockInitialValues({SharedKey.assistantAllowed: true});
    await LocalData.init();
    await ThemeController.instance.resetToDefault();
    Get.testMode = true;
  });
  tearDown(() {
    SingletonTimer().stopTimer();
    Get.reset();
  });

  test('every language understands delete, and "not" stops it', () {
    for (final language in AssistantLanguage.all) {
      for (final word in language.commandWords(AssistantWord.delete)) {
        final clear = DeleteRequest.parse('Netflix $word', language,
            recordName: {'netflix'});
        expect(clear?.isClear, isTrue, reason: '${language.code}: $word');
        for (final not in language.commandWords(AssistantWord.negation)) {
          expect(
              DeleteRequest.parse('Netflix $word $not', language,
                  recordName: {'netflix'}),
              isNull,
              reason: '${language.code}: $word $not');
        }
      }
    }
  });

  test('only words of the command may stand beside the name', () {
    DeleteRequest? parse(String question) =>
        DeleteRequest.parse(question, AssistantLanguage.english,
            recordName: {'netflix'});
    expect(parse('please delete my Netflix record')!.isClear, isTrue);
    expect(parse('delete Netflix old')!.isClear, isFalse);
    expect(parse('delete the photo of Netflix')!.isClear, isFalse);
    expect(parse('delete the password of Netflix'), isNull);
    expect(parse('do not delete Netflix'), isNull);
    expect(DeleteRequest.parse('delete all records', AssistantLanguage.english),
        isNull);
    expect(
        DeleteRequest.parse('delete Netflx', AssistantLanguage.english)!.name,
        'Netflx');
  });

  Future<_Db> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = _Db()
      ..add('t1', 'Netflix')
      ..add('t2', 'Gmail Home')
      ..add('t3', 'Gmail Work')
      ..add('t4', 'SBI')
      ..add('t5', 'SBI');
    final vault = Get.put(HomeScreenController(appDataBase: db));
    await vault.getTitleData();
    await tester.pumpWidget(
        GetMaterialApp(home: VaultAssistantScreen(appDataBase: db)));
    await tester.pumpAndSettle();
    return db;
  }

  Future<void> ask(WidgetTester tester, String question) async {
    await tester.enterText(find.byKey(const Key('assistant_input')), question);
    await tester.tap(find.byKey(const Key('assistant_send')));
    await tester.pumpAndSettle();
  }

  final deleteButton = find.text('Delete record');

  testWidgets('a record is deleted only by the tap, and Undo brings it back',
      (tester) async {
    final db = await open(tester);
    final before = '${db.titles.first}${db.values.first}';
    await ask(tester, 'show Netflix');
    await ask(tester, 'delete Netflix');
    expect(db.ids, hasLength(5));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key('delete_record_1')));
    await tester.pumpAndSettle();
    expect(db.ids, {'t2', 't3', 't4', 't5'});
    expect(find.text('Netflix is deleted.'), findsOneWidget);
    expect(find.text('Open'), findsNothing);

    await tester.tap(find.byKey(const Key('undo_1')));
    await tester.pumpAndSettle();
    expect('${db.titles.last}${db.values.last}', before);
    expect(Get.find<HomeScreenController>().titles, hasLength(5));
    SingletonTimer().stopTimer();
  });

  testWidgets('unclear, negated or general requests offer no delete button',
      (tester) async {
    final db = await open(tester);
    for (final question in [
      'delete all records',
      'delete everything',
      "don't delete Netflix",
      'Netflix delete nai karvu',
      'delete Netflix password',
      'delete Netflix and SBI',
      'delete Gmail',
      'delete Netflx',
      'delete SBI',
    ]) {
      await ask(tester, question);
      expect(deleteButton, findsNothing, reason: question);
    }
    expect(db.ids, hasLength(5));
    SingletonTimer().stopTimer();
  });

  testWidgets('a name saved twice asks which one', (tester) async {
    final db = await open(tester);
    await ask(tester, 'delete SBI');
    await tester.tap(find.textContaining('SBI ·').last);
    await tester.pumpAndSettle();
    // The second tap of a double tap comes too early to delete.
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    expect(db.ids, hasLength(5));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    expect(db.ids, {'t1', 't2', 't3', 't4'});
    SingletonTimer().stopTimer();
  });

  testWidgets('a record renamed after the question stays', (tester) async {
    final db = await open(tester);
    await ask(tester, 'delete Netflix');
    db.titles.first['TITLE_NAME'] = 'Bank';
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(deleteButton);
    await tester.pumpAndSettle();
    expect(db.ids, hasLength(5));
    expect(deleteButton, findsNothing);
    SingletonTimer().stopTimer();
  });

  testWidgets('simple mode that hides Delete hides it here too',
      (tester) async {
    await open(tester);
    await LocalData.setFlag(SharedKey.simpleMode, true);
    await ask(tester, 'delete Netflix');
    expect(deleteButton, findsNothing);
    SingletonTimer().stopTimer();
  });

  group('in the real database', () {
    late Directory folder;
    final vault = AppDataBase();

    setUp(() async {
      folder = await Directory.systemTemp.createTemp('delete');
      await Directory('${folder.path}/app_data').create();
      await File('assets/Pocket.sqlite')
          .copy('${folder.path}/app_data/Pocket.sqlite');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
              const MethodChannel('plugins.flutter.io/path_provider'),
              (call) async => folder.path);
      final source = _Db()
        ..add('one', 'One')
        ..add('two', 'Two');
      for (final row in source.titles) {
        await vault
            .insert({...row, 'CAT_ID': 'F_1504089248526616'}, Tables.titles);
      }
      for (final row in source.values) {
        await vault.insert(row, Tables.descriptions);
      }
    });
    tearDown(() async {
      await DataBaseHelper().close();
      await folder.delete(recursive: true);
    });

    test('one record goes and comes back the same, others stay', () async {
      Future<String> state() async {
        final titles = await vault.query(Tables.titles);
        final values = await vault.query(Tables.descriptions);
        return ([
          for (final row in titles) '$row',
          for (final row in values) '$row'
        ]..sort())
            .join('\n');
      }

      final before = await state();
      final deleted = await vault.deleteRecord('one');
      final left = (await vault.query(Tables.titles))
          .map((row) => TitleModel.fromMap(row).titleId);
      expect(left, contains('two'));
      expect(left, isNot(contains('one')));
      expect(await vault.deleteRecord('one'), isNull);
      expect(await vault.putBackRecord(deleted!), isTrue);
      expect(await state(), before);
      expect(await vault.putBackRecord(deleted), isFalse);
      expect(await state(), before);
    });

    test('a record does not come back into a category that is gone', () async {
      final deleted = await vault.deleteRecord('one');
      await vault.deleteDatabase('F_1504089248526616', Tables.catMain);
      expect(await vault.putBackRecord(deleted!), isFalse);
    });
  });
}
