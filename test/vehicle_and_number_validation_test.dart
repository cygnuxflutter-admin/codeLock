import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/core/utils/field_validation_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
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

class _FakeCarsDb implements AppDataBase {
  _FakeCarsDb({
    required this.catMainRows,
    required this.subCatRows,
  });

  final List<Map<String, dynamic>> catMainRows;
  final List<Map<String, dynamic>> subCatRows;

  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    switch (table) {
      case Tables.catMain:
        return catMainRows.map((e) => Map<String, dynamic>.from(e)).toList();
      case Tables.subCat:
        return subCatRows.map((e) => Map<String, dynamic>.from(e)).toList();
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
  });

  group('FieldValidationHelper vehicle & ID number rules', () {
    test('validates Engine Number and Chassis/VIN formats', () {
      final engineValidator = FieldValidationHelper.getValidator(
        '1',
        fieldName: 'Engine Number',
        isMandatory: false,
      );
      expect(engineValidator(''), isNull);
      expect(engineValidator('213455'), isNotNull);
      expect(engineValidator('ABCDEF'), isNotNull);
      expect(engineValidator('K12'), isNotNull);
      expect(engineValidator('K12MN4567890'), isNull);
      expect(engineValidator('ma3-ewb22s-001'), isNull);

      final vinValidator = FieldValidationHelper.getValidator(
        '1',
        fieldName: 'Chassis VIN',
        isMandatory: false,
      );
      expect(vinValidator('123456'), isNotNull);
      expect(vinValidator('1HGCM82633A004352'), isNull);
    });

    test('validates License Plate formats', () {
      final plateValidator = FieldValidationHelper.getValidator(
        '1',
        fieldName: 'License Plate',
        isMandatory: false,
      );
      expect(plateValidator(''), isNull);
      expect(plateValidator('555555'), isNotNull);
      expect(plateValidator('ABCDEF'), isNotNull);
      expect(plateValidator('A12'), isNotNull);
      expect(plateValidator('GJ 01 AB 1234'), isNull);
      expect(plateValidator('MH-12-DE-1433'), isNull);
      expect(plateValidator('22BH1234AA'), isNull);
      expect(plateValidator('ABC 1234'), isNull);
    });

    test('does not misclassify Tax Number or Passport/Insurance Number as phone',
        () {
      expect(FieldValidationHelper.isPhoneField('Tax Number', '4'), isFalse);
      expect(FieldValidationHelper.isPhoneField('Number', '4'), isFalse);
      expect(FieldValidationHelper.isPhoneField('Phone', '4'), isTrue);

      final taxValidator = FieldValidationHelper.getValidator(
        '4',
        fieldName: 'Tax Number',
        isMandatory: false,
      );
      expect(taxValidator('ABCDE1234F'), isNull);
      expect(taxValidator('24ABCDE1234F1Z5'), isNull);
      expect(taxValidator('123-45-6789'), isNull);
      expect(taxValidator('123'), isNotNull);

      final docValidator = FieldValidationHelper.getValidator(
        '4',
        fieldName: 'Number',
        isMandatory: false,
      );
      expect(docValidator('Z1234567'), isNull);
      expect(docValidator('POL-98765432'), isNull);
      expect(docValidator('123'), isNotNull);
    });

    test('uppercases typed vehicle and ID codes via UpperCaseTextInputFormatter',
        () {
      final formatters = FieldValidationHelper.getInputFormatters(
        '1',
        fieldName: 'License Plate',
      )!;
      const oldVal = TextEditingValue(text: '');
      TextEditingValue value = const TextEditingValue(
        text: 'gj 01 ab 1234!',
        selection: TextSelection.collapsed(offset: 14),
      );
      for (final f in formatters) {
        value = f.formatEditUpdate(oldVal, value);
      }
      expect(value.text, 'GJ 01 AB 1234');
      expect(
        FieldValidationHelper.getTextCapitalization('1',
            fieldName: 'License Plate'),
        TextCapitalization.characters,
      );
    });
  });

  group('Cars screen vehicle number validation', () {
    testWidgets(
        'rejects numeric-only Engine Number and License Plate and uppercases valid inputs',
        (WidgetTester tester) async {
      final fakeDb = _FakeCarsDb(
        catMainRows: const [
          {
            'CAT_ID': 'F_CARS',
            'CAT_IMG': 'i2',
            'CAT_NAME': 'Cars',
            'OPENED_COUNT': '0',
          },
        ],
        subCatRows: const [
          {
            'CAT_ID': 'F_CARS',
            'IS_MANDATORY': '0',
            'SUB_FIELD_TYPE': '1',
            'SUB_ID': 'F_ENG',
            'SUB_NAME': 'Engine Number',
          },
          {
            'CAT_ID': 'F_CARS',
            'IS_MANDATORY': '0',
            'SUB_FIELD_TYPE': '1',
            'SUB_ID': 'F_PLT',
            'SUB_NAME': 'License Plate',
          },
        ],
      );

      final controller = InfoAddValueScreenController(
        initialArgs: const {
          'catId': 'F_CARS',
          'catName': 'Cars',
          'imgId': 'i2',
        },
        appDataBase: fakeDb,
      );
      Get.put<InfoAddValueScreenController>(controller);

      await tester.pumpWidget(
        GetMaterialApp(
          home: Infoaddvalue(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.enterText(find.byType(TextField).at(0), 'Maruti');
      await tester.enterText(find.byType(TextField).at(1), '213455');
      await tester.enterText(find.byType(TextField).at(2), '555555');
      await tester.pump();

      await tester.tap(find.text('Save'));
      await tester.pump();

      expect(
        find.text(
            'Enter a valid engine number (6-20 letters & digits, e.g. K12MN4567890)'),
        findsOneWidget,
      );
      expect(
        find.text('Enter a valid license plate (e.g. GJ 01 AB 1234)'),
        findsOneWidget,
      );

      // Now enter valid lowercase codes and ensure formatter uppercases them
      await tester.enterText(find.byType(TextField).at(1), 'k12mn4567890');
      await tester.enterText(find.byType(TextField).at(2), 'gj 01 ab 1234');
      await tester.pump();

      expect(controller.dataIn[0].controller?.text, 'K12MN4567890');
      expect(controller.dataIn[1].controller?.text, 'GJ 01 AB 1234');

      final formState =
          Form.of(tester.element(find.byType(TextField).first));
      expect(formState.validate(), isTrue);
      await tester.pump();
      expect(
        find.text('Enter a valid license plate (e.g. GJ 01 AB 1234)'),
        findsNothing,
      );
      SingletonTimer().stopTimer();
    });
  });
}
