import 'dart:io';

import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/modules/category/edit_field_screen_controller.dart';
import 'package:code_lock/app/modules/category/field_screen_controller.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/record_list/information_screen_controller.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Adds, changes and deletes a category on a real SQLite database.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory folder;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    folder = await Directory.systemTemp.createTemp('vault');
    await Directory('${folder.path}/app_data').create();
    await File('assets/Pocket.sqlite')
        .copy('${folder.path}/app_data/Pocket.sqlite');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => folder.path,
    );
  });

  tearDown(() async {
    Get.reset();
    await DataBaseHelper().close();
    await folder.delete(recursive: true);
  });

  Future<List<Map<String, Object?>>> rows(String table, String catId) async =>
      (await DataBaseHelper().dataBase)
          .query(table, where: 'CAT_ID = ?', whereArgs: [catId]);

  Future<String> addCars() async {
    final form = FieldScreenController()
      ..groupName.text = ' Garage box '
      ..Index.value = 1
      ..addField('Number', 0)
      ..addField('Key code', 2);
    expect(await form.save(), isTrue);
    final saved = (await (await DataBaseHelper().dataBase)
            .query(Tables.catMain, where: "CAT_NAME = 'Garage box'"))
        .single;
    expect(saved['CAT_IMG'], 'i2');
    return '${saved['CAT_ID']}';
  }

  test('a category is added with its fields, then changed', () async {
    final catId = await addCars();
    final added = await rows(Tables.subCat, catId);
    expect(added.map((r) => r['SUB_NAME']), ['Number', 'Key code']);
    expect(added.map((r) => '${r['SUB_FIELD_TYPE']}'), ['0', '2']);

    Get.routing.args = {'catId': catId};
    final edit = EditFieldScreenController()..onInit();
    while (edit.isLoading) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(edit.groupName.text, 'Garage box');
    expect(edit.Index.value, 1);
    expect(edit.fields.map((f) => f.kind), [0, 2]);

    edit
      ..removeField(edit.fields.first)
      ..addField('Photo', 5)
      ..groupName.text = 'My cars';
    edit.fields.first.kind = 1;
    expect(await edit.save(), isTrue);

    final changed = await rows(Tables.subCat, catId);
    expect(changed.map((r) => r['SUB_NAME']), ['Key code', 'Photo']);
    expect(changed.map((r) => '${r['SUB_FIELD_TYPE']}'), ['1', '5']);
    expect(changed.first['SUB_ID'], added.last['SUB_ID']);
    expect((await rows(Tables.catMain, catId)).single['CAT_NAME'], 'My cars');
  });

  test('openings are counted, and deleting takes everything along', () async {
    final catId = await addCars();
    final database = await DataBaseHelper().dataBase;
    for (final id in ['t1', 't2']) {
      await database.insert(Tables.titles, {
        'CAT_ID': catId,
        'TITLE_ID': id,
        'TITLE_NAME': id,
        'OPENED_COUNT': '4',
      });
      await database.insert(Tables.descriptions,
          {'CAT_ID': catId, 'TITLE_ID': id, 'VALUE_ID': 'v$id'});
    }
    final list = InformationScreenController();
    list.countOpened(TitleModel(
        catId: catId, titleId: 't1', titleName: 't1', openedCount: '4'));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect((await rows(Tables.titles, catId)).first['OPENED_COUNT'], '5');

    await list.deleteRecord('t1');
    expect((await rows(Tables.titles, catId)).single['TITLE_ID'], 't2');
    expect((await rows(Tables.descriptions, catId)).single['TITLE_ID'], 't2');

    final others = (await database.query(Tables.catMain)).length - 1;
    await HomeScreenController().deleteCategory(catId);
    for (final table in [
      Tables.catMain, Tables.subCat, Tables.titles, Tables.descriptions, //
    ]) {
      expect(await rows(table, catId), isEmpty, reason: table);
    }
    expect(await database.query(Tables.catMain), hasLength(others));
  });
}
