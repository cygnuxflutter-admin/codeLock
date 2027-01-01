import 'dart:async';

import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/core/widgets/code_lock_button.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/modules/category/category_choices.dart';
import 'package:code_lock/app/modules/category/category_form_controller.dart';
import 'package:code_lock/app/modules/category/widgets/category_page.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Form extends CategoryFormController {
  int writes = 0;
  final done = Completer<void>();

  @override
  Future<void> write() {
    writes++;
    return done.future;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await LanguageScreenController().getLanguages();
  });

  Future<_Form> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(420, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final form = _Form();
    await tester.pumpWidget(GetMaterialApp(
      home: GetBuilder<_Form>(
        init: form,
        builder: (_) => CategoryPage(
          title: 'Edit Group',
          controller: form,
          onAdd: form.addField,
          savedMessage: 'Group Updated Successfully',
        ),
      ),
    ));
    addTearDown(Get.reset);
    addTearDown(SingletonTimer().stopTimer);
    return form;
  }

  testWidgets('each field keeps its kind when one above it is deleted',
      (tester) async {
    final form = await open(tester);
    form
      ..addField('Number', 0)
      ..addField('Secret', 2)
      ..addField('Mail', 8);
    await tester.pump();

    await tester.tap(find.bySemanticsLabel('Delete field 1'));
    await tester.pump();

    expect(form.fields.map((f) => f.name.text), ['Secret', 'Mail']);
    expect(find.text(CategoryChoices.fieldKinds[0]), findsNothing);
    expect(find.text(CategoryChoices.fieldKinds[2]), findsOneWidget);
    expect(find.text(CategoryChoices.fieldKinds[8]), findsOneWidget);
    SingletonTimer().stopTimer();
  });

  testWidgets('two quick taps on Save save once', (tester) async {
    final form = await open(tester);
    form
      ..groupName.text = 'Cars'
      ..addField('Number', 0);
    await tester.pump();

    await tester.tap(find.byType(CodeLockButton));
    await tester.tap(find.byType(CodeLockButton));
    await tester.pump();
    await tester.tap(find.byType(CodeLockButton));
    expect(form.writes, 1);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    form.done.complete();
    await tester.pump();
    await tester.pump();
    expect(find.text('Group Updated Successfully'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    SingletonTimer().stopTimer();
  });

  test('a picture keeps its code in the database', () {
    for (int i = 0; i < CategoryChoices.images.length; i++) {
      expect(CategoryChoices.imageIndex(CategoryChoices.imageCode(i)), i);
    }
    expect(CategoryChoices.imageCode(0), 'i1');
    for (final unknown in ['', 'i0', 'i99', 'x']) {
      expect(CategoryChoices.imageIndex(unknown), 0);
    }
  });
}
