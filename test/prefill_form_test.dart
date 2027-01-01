import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/assistant/record_drafter.dart';
import 'package:code_lock/app/data/services/assistant/secret_words.dart';
import 'package:code_lock/app/data/services/vault/vault_share_helper.dart';
import 'package:code_lock/app/core/widgets/code_lock_checkbox.dart';
import 'package:code_lock/app/core/widgets/code_lock_imagepicker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CardDb implements AppDataBase {
  static const _fields = {
    'Card Number': '0',
    'Expiry Date': '6',
    'Active': '3',
    'Card Photo': '5',
    'Card PIN': '2',
  };

  @override
  Future<List<Map<String, dynamic>>> query(String table) async => [
        if (table == Tables.subCat)
          for (final field in _fields.entries)
            {
              'CAT_ID': 'c1',
              'SUB_ID': field.key,
              'SUB_NAME': field.key,
              'SUB_FIELD_TYPE': field.value,
              'IS_MANDATORY': '1',
            },
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoAds extends GetxService implements AdService {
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
  tearDown(() async {
    SingletonTimer().stopTimer();
    await Get.deleteAll(force: true);
  });

  testWidgets(
      'filling the form keeps what the user chose and says what was left out',
      (tester) async {
    tester.view.physicalSize = const Size(400, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    Get.put<AdService>(_NoAds());
    final controller = Get.put(InfoAddValueScreenController(
        appDataBase: _CardDb(),
        initialArgs: {'catId': 'c1', 'catName': 'Cards'}));
    await tester.pumpWidget(GetMaterialApp(home: Infoaddvalue()));
    await tester.pump(const Duration(milliseconds: 50));

    int shownChoice() =>
        tester.widget<CustomCheckbox>(find.byType(CustomCheckbox)).colorValue;
    expect(shownChoice(), 1);
    await tester.tap(find.text('Yes'));
    await tester.pump();
    final photo = tester.state(find.byType(ImageContainer));

    controller.fillFrom(const RecordPrefill(
        'Bank card', ['card number: 4111 1111 1111 1111', 'expiry: 08/29']));
    await tester.pump();

    expect(find.text('4111111111111111'), findsOneWidget);
    expect(find.text('31-Aug-2029'), findsOneWidget);
    expect(shownChoice(), 0);
    expect(controller.dataIn[2].controller?.text.toLowerCase(), 'yes');
    expect(tester.state(find.byType(ImageContainer)), same(photo));
    expect(find.textContaining('2 fields were filled'), findsOneWidget);
    expect(controller.hasNoFieldForSecret.value, isFalse);
    controller.fillFrom(
        const RecordPrefill('', [], secrets: {SecretKind.password: 'x1'}));
    await tester.pump();
    expect(find.textContaining('does not fit a field here'), findsOneWidget);
    expect(find.textContaining('Tap the eye to check it'), findsNothing);
    controller.fillFrom(
        const RecordPrefill('', [], secrets: {SecretKind.pin: '4821'}));
    await tester.pump();
    expect(controller.dataIn[4].controller?.text, '4821');
    expect(find.textContaining('Tap the eye to check it'), findsOneWidget);
    expect(tester.state(find.byType(ImageContainer)), same(photo));
    SingletonTimer().stopTimer();
  });

  test('a recovery phrase is left out of copy and share', () {
    for (final name in ['Recovery phrase', 'Recovery Code', 'Seed', 'PIN']) {
      expect(VaultShareHelper.isSensitiveField(name, '1'), isTrue,
          reason: name);
    }
    expect(VaultShareHelper.isSensitiveField('Website', '9'), isFalse);
  });
}
