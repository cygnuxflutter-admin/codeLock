import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/core/utils/field_validation_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/add_field/field_screen.dart';
import 'package:code_lock/app/modules/record_detail/description_screen.dart';
import 'package:code_lock/app/modules/record_detail/description_screen_controller.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen_controller.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCapDb implements AppDataBase {
  _FakeCapDb({
    this.catMainRows = const [],
    this.subCatRows = const [],
    this.titleRows = const [],
    this.descriptionRows = const [],
  });

  final List<Map<String, dynamic>> catMainRows;
  final List<Map<String, dynamic>> subCatRows;
  final List<Map<String, dynamic>> titleRows;
  final List<Map<String, dynamic>> descriptionRows;

  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    switch (table) {
      case Tables.catMain:
        return catMainRows.map((e) => Map<String, dynamic>.from(e)).toList();
      case Tables.subCat:
        return subCatRows.map((e) => Map<String, dynamic>.from(e)).toList();
      case Tables.titles:
        return titleRows.map((e) => Map<String, dynamic>.from(e)).toList();
      case Tables.descriptions:
        return descriptionRows.map((e) => Map<String, dynamic>.from(e)).toList();
      default:
        return <Map<String, dynamic>>[];
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeAdService extends GetxService implements AdService {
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
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const adsChannelName = 'plugins.flutter.io/google_mobile_ads';

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await LanguageScreenController().getLanguages();
    await ThemeController.instance.resetToDefault();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, (ByteData? message) async {
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    });
    Get.put<AdService>(_FakeAdService());
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, null);
    await Get.deleteAll(force: true);
    Get.reset();
  });

  group('FieldValidationHelper Title Case rules', () {
    test('detects Title and Name fields while excluding UserName and Email',
        () {
      expect(FieldValidationHelper.isTitleOrNameField('Title'), isTrue);
      expect(FieldValidationHelper.isTitleOrNameField('TITLE'), isTrue);
      expect(FieldValidationHelper.isTitleOrNameField('Name'), isTrue);
      expect(FieldValidationHelper.isTitleOrNameField('Full Name'), isTrue);
      expect(
          FieldValidationHelper.isTitleOrNameField('Card Holder Name'), isTrue);
      expect(FieldValidationHelper.isTitleOrNameField('Bank Name'), isTrue);
      expect(FieldValidationHelper.isTitleOrNameField('Company'), isTrue);
      expect(
        FieldValidationHelper.getTextCapitalization('1',
            fieldName: 'Card Holder Name'),
        TextCapitalization.words,
      );

      // Exclusions
      expect(FieldValidationHelper.isTitleOrNameField('User Name'), isFalse);
      expect(FieldValidationHelper.isTitleOrNameField('UserName'), isFalse);
      expect(
          FieldValidationHelper.isTitleOrNameField('SMTP UserName'), isFalse);
      expect(FieldValidationHelper.isTitleOrNameField('Email'), isFalse);
      expect(FieldValidationHelper.isTitleOrNameField('Password'), isFalse);
      expect(FieldValidationHelper.isTitleOrNameField('POP3 Server'), isFalse);
      expect(FieldValidationHelper.isTitleOrNameField('Card Number'), isFalse);
      expect(
        FieldValidationHelper.isTitleOrNameField('Name', fieldType: '8'),
        isFalse,
      );
      expect(
        FieldValidationHelper.getTextCapitalization('1', fieldName: 'UserName'),
        TextCapitalization.none,
      );
    });

    test('TitleCaseTextInputFormatter capitalizes word starts cleanly', () {
      final formatter = TitleCaseTextInputFormatter();

      final formatted = formatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(
          text: 'hdfc credit card',
          selection: TextSelection.collapsed(offset: 16),
        ),
      );
      expect(formatted.text, 'Hdfc Credit Card');
      expect(formatted.selection.baseOffset, 16);

      // Preserves acronyms / already capitalized letters
      final preserved = formatter.formatEditUpdate(
        const TextEditingValue(text: 'HDFC'),
        const TextEditingValue(
          text: 'HDFC bank',
          selection: TextSelection.collapsed(offset: 9),
        ),
      );
      expect(preserved.text, 'HDFC Bank');

      // Does not disrupt active IME composition
      final composing = formatter.formatEditUpdate(
        const TextEditingValue(text: ''),
        const TextEditingValue(
          text: 'test',
          selection: TextSelection.collapsed(offset: 4),
          composing: TextRange(start: 0, end: 4),
        ),
      );
      expect(composing.text, 'test');
    });
  });

  group('Title and Name capitalization in screens', () {
    testWidgets(
        'Infoaddvalue applies Title Case to TITLE and Name fields but not UserName',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeDb = _FakeCapDb(
        catMainRows: [
          {
            'CAT_ID': 'cat_cards',
            'CAT_IMG': 'i5',
            'CAT_NAME': 'Credit Cards',
            'OPENED_COUNT': '0',
          },
        ],
        subCatRows: [
          {
            'CAT_ID': 'cat_cards',
            'SUB_ID': 'sub_holder',
            'SUB_NAME': 'Card Holder Name',
            'SUB_FIELD_TYPE': '1',
            'IS_MANDATORY': '0',
          },
          {
            'CAT_ID': 'cat_cards',
            'SUB_ID': 'sub_user',
            'SUB_NAME': 'UserName',
            'SUB_FIELD_TYPE': '1',
            'IS_MANDATORY': '0',
          },
        ],
      );

      final ctrl = Get.put(
        InfoAddValueScreenController(
          appDataBase: fakeDb,
          initialArgs: {'catId': 'cat_cards', 'catName': 'Credit Cards'},
        ),
      );

      await tester.pumpWidget(GetMaterialApp(home: Infoaddvalue()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      final titleFieldFinder = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == 'Info_textField',
        ),
        matching: find.byType(TextField),
      );

      final titleTextField = tester.widget<TextField>(titleFieldFinder.at(0));
      final holderTextField = tester.widget<TextField>(titleFieldFinder.at(1));
      final userTextField = tester.widget<TextField>(titleFieldFinder.at(2));

      expect(titleTextField.textCapitalization, TextCapitalization.words);
      expect(holderTextField.textCapitalization, TextCapitalization.words);
      expect(userTextField.textCapitalization, TextCapitalization.none);

      await tester.enterText(titleFieldFinder.at(0), 'hdfc regalia');
      await tester.enterText(titleFieldFinder.at(1), 'aayush patel');
      await tester.enterText(titleFieldFinder.at(2), 'aayush_user');
      await tester.pump();

      expect(ctrl.titleController.text, 'Hdfc Regalia');
      expect(ctrl.dataIn[0].controller?.text, 'Aayush Patel');
      expect(ctrl.dataIn[1].controller?.text, 'aayush_user');
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'DescriptionScreen applies Title Case to TITLE and Name fields in edit mode',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeDb = _FakeCapDb(
        titleRows: [
          {
            'CAT_ID': 'cat_cards',
            'TITLE_ID': 't_1',
            'TITLE_NAME': 'Visa',
            'OPENED_COUNT': '1',
          },
        ],
        descriptionRows: [
          {
            'CAT_ID': 'cat_cards',
            'SUB_ID': 'sub_holder',
            'SUB_NAME': 'Card Holder Name',
            'SUB_FIELD_TYPE': '1',
            'TITLE_ID': 't_1',
            'TITLE_NAME': 'Visa',
            'VALUE_ID': 'v_1',
            'VALUE': EncryptionHelper.encryptText('Old Name'),
          },
          {
            'CAT_ID': 'cat_cards',
            'SUB_ID': 'sub_user',
            'SUB_NAME': 'User Name',
            'SUB_FIELD_TYPE': '1',
            'TITLE_ID': 't_1',
            'TITLE_NAME': 'Visa',
            'VALUE_ID': 'v_2',
            'VALUE': EncryptionHelper.encryptText('old_user'),
          },
        ],
      );

      final ctrl = Get.put(
        DescriptionScreenController(
          appDataBase: fakeDb,
          initialArgs: {
            'titleId': 't_1',
            'titleName': 'Visa',
            'isEditMode': true,
          },
        ),
      );

      await tester.pumpWidget(GetMaterialApp(home: DescriptionScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      final infoInputs = find.descendant(
        of: find.byWidgetPredicate(
          (w) => w.runtimeType.toString() == 'Info_textField',
        ),
        matching: find.byType(TextField),
      );

      final titleInput = infoInputs.at(0);
      final holderInput = infoInputs.at(1);
      final userInput = infoInputs.at(2);

      expect(
        tester.widget<TextField>(titleInput).textCapitalization,
        TextCapitalization.words,
      );
      expect(
        tester.widget<TextField>(holderInput).textCapitalization,
        TextCapitalization.words,
      );
      expect(
        tester.widget<TextField>(userInput).textCapitalization,
        TextCapitalization.none,
      );

      await tester.enterText(titleInput, 'icici platinum');
      await tester.enterText(holderInput, 'john doe');
      await tester.enterText(userInput, 'john_user');
      await tester.pump();

      expect(ctrl.titleEdit.text, 'Icici Platinum');
      expect(ctrl.dataIn[0].value?.text, 'John Doe');
      expect(ctrl.dataIn[1].value?.text, 'john_user');
      SingletonTimer().stopTimer();
    });

    testWidgets('FieldScreen applies Title Case to Category Name and Field Name',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const GetMaterialApp(home: FieldScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      // Add a custom field via preset chip so both groupName and fieldName inputs are rendered
      await tester.ensureVisible(find.text('Notes'));
      await tester.tap(find.text('Notes'));
      await tester.pump();

      final textFields = find.byType(TextField);
      expect(textFields, findsNWidgets(2));

      expect(
        tester.widget<TextField>(textFields.at(0)).textCapitalization,
        TextCapitalization.words,
      );
      expect(
        tester.widget<TextField>(textFields.at(1)).textCapitalization,
        TextCapitalization.words,
      );

      await tester.enterText(textFields.at(0), 'my personal cards');
      await tester.enterText(textFields.at(1), 'card holder name');
      await tester.pump();

      expect(
        tester.widget<TextField>(textFields.at(0)).controller?.text,
        'My Personal Cards',
      );
      expect(
        tester.widget<TextField>(textFields.at(1)).controller?.text,
        'Card Holder Name',
      );
      SingletonTimer().stopTimer();
    });
  });
}
