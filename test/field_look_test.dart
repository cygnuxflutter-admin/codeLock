import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/widgets/code_lock_container.dart';
import 'package:code_lock/app/core/widgets/code_lock_datepicker.dart';
import 'package:code_lock/app/core/widgets/code_lock_info_textfield.dart';
import 'package:code_lock/app/core/widgets/code_lock_passtextfield.dart';
import 'package:code_lock/app/core/widgets/code_lock_textfield.dart';
import 'package:code_lock/app/core/widgets/code_lock_timepicker.dart';
import 'package:code_lock/app/core/widgets/code_lock_totp_field.dart';
import 'package:code_lock/app/core/widgets/field_look.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _long = 'A long label that needs more than one line on a small phone';

Map<String, Widget> _fields(String label, {String text = ''}) {
  TextEditingController typed() => TextEditingController(text: text);
  return {
    'text': Info_textField(
      titleText: label,
      hintText: label,
      keyboardType: TextInputType.text,
      obscureText: false,
      controller: typed(),
    ),
    'password': PassTextField(
      titleText: label,
      hintText: label,
      keyboardType: TextInputType.text,
      obscureText: true,
      enabled: true,
      controller: typed(),
    ),
    'date': DatePicker(titleText: label, hintText: label, controller: typed()),
    'time': TimePicker(titleText: label, hintText: label, controller: typed()),
    'code':
        TotpFieldCard(titleText: label, hintText: label, controller: typed()),
    'plain': codeLockTextfield(
      firstColor: Colors.black,
      SecondColor: Colors.white,
      HinttextColor: Colors.grey,
      hintText: label,
      isPassword: true,
      controller: typed(),
    ),
  };
}

Future<void> _show(WidgetTester tester, Widget child,
    {double scale = 1}) async {
  tester.view.physicalSize = const Size(320, 700);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(
          size: const Size(320, 700), textScaler: TextScaler.linear(scale)),
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  ));
  await tester.pump();
}

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
  });

  for (final kind in _fields('').keys) {
    testWidgets('a $kind field is 48 high, and all of it takes a tap',
        (tester) async {
      for (final text in ['', 'abc']) {
        await tester.pumpWidget(const SizedBox());
        await _show(tester, _fields('Name', text: text)[kind]!);
        expect(tester.getSize(find.byType(FieldBox)).height, FieldLook.height);
        expect(tester.getSize(find.byType(TextField)).height, FieldLook.height);
      }
    });

    testWidgets('a $kind field grows with the largest text', (tester) async {
      await _show(tester, _fields(_long, text: 'abc')[kind]!, scale: 2);
      expect(tester.takeException(), isNull);
      final box = tester.getRect(find.byType(FieldBox));
      final line = tester.getRect(find.byType(EditableText));
      expect(line.top, greaterThanOrEqualTo(box.top));
      expect(line.bottom, lessThanOrEqualTo(box.bottom));
      expect(line.height, greaterThan(28));
    });
  }

  testWidgets('a note keeps room for three lines', (tester) async {
    await _show(
      tester,
      Info_textField(
        titleText: 'Notes',
        hintText: 'Notes',
        keyboardType: TextInputType.multiline,
        obscureText: false,
        controller: TextEditingController(),
      ),
    );
    expect(tester.getSize(find.byType(FieldBox)).height, greaterThan(66));
  });

  testWidgets('the fields of the safety tools match', (tester) async {
    await _show(tester,
        SafetyField(label: 'Name', controller: TextEditingController()));
    expect(tester.getSize(find.byType(InputDecorator)).height,
        inInclusiveRange(48, 52));
  });

  testWidgets('the line under the heading of a form is not cut off',
      (tester) async {
    await _show(
      tester,
      const CategoryHeroCard(
        categoryLabel: 'Cars',
        title: 'Vehicle Profile Entry',
        subtitle: 'Passwords are encrypted when you save',
        padding: EdgeInsets.all(15),
      ),
      scale: 1.3,
    );
    expect(tester.takeException(), isNull);
    final line = tester.renderObject(find.text(
        'Passwords are encrypted when you save',
        findRichText: true)) as dynamic;
    expect(line.didExceedMaxLines, isFalse);
  });
}
