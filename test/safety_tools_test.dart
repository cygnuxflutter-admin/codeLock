import 'dart:io';

import 'package:archive/archive.dart';
import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/routes/get_page.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/data/services/vault/business_vault.dart';
import 'package:code_lock/app/modules/safety/number_change_screen.dart';
import 'package:code_lock/app/modules/safety/safety_tools_screen.dart';
import 'package:code_lock/app/modules/safety/scam_guard.dart';
import 'package:code_lock/app/modules/safety/simple_mode.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/backup/backup_test_service.dart';
import 'package:code_lock/app/data/services/vault/lost_phone_plan.dart';
import 'package:code_lock/app/data/services/config/network_log.dart';
import 'package:code_lock/app/data/services/vault/number_change_service.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_banner_ad.dart';
import 'package:code_lock/app/core/widgets/code_lock_native_ad.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDb implements AppDataBase {
  final Map<String, String> updated = {};

  @override
  Future<List<Map<String, dynamic>>> query(String table) async => [];

  @override
  Future<int> updateDescription(
      Map<String, dynamic> values, String table, String id) async {
    updated[id] = EncryptionHelper.decryptText(values['VALUE'] as String)!;
    return 1;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TitleModel _title(String id, String name) => TitleModel.fromMap(
    {'CAT_ID': 'c1', 'TITLE_ID': id, 'TITLE_NAME': name, 'OPENED_COUNT': '0'});

DescriptionModel _field(String titleId, String name, String value,
        {String type = '1'}) =>
    DescriptionModel(
      catId: 'c1',
      subId: '$titleId-$name',
      subName: name,
      subFieldType: type,
      titleId: titleId,
      valueId: '$titleId-$name',
      value: TextEditingController(text: value),
    );

final _titles = [
  _title('t1', 'Sample Bank'),
  _title('t2', 'Gmail'),
  _title('t3', 'Sample Credit Card'),
  _title('t4', 'Google Pay UPI'),
  _title('t5', 'Shopping Site'),
  _title('t6', 'Passport'),
];

final _descriptions = [
  _field('t1', 'Phone Number', '+91 98765 43210', type: '4'),
  _field('t1', 'Net Banking Password', '9876543210', type: '2'),
  _field('t1', 'Bank Helpline', '1800 000 000', type: '4'),
  _field('t2', 'Password', 'Sample-Pass-1', type: '2'),
  _field('t3', 'Card Number', '4111111111111111', type: '0'),
  _field('t4', 'UPI ID', '9876543210@bank'),
  _field('t5', 'Password', 'Sample-Pass-2', type: '2'),
  _field('t5', 'Notes', 'Old: 09876543210, order 129876543210555'),
  _field('t6', 'Passport Number', 'Z0000000'),
];

List<LostPlanItem> _items() => LostPhonePlan.itemsFrom(
    titles: _titles,
    descriptions: _descriptions,
    categoryNameFor: (_) => 'Personal');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
  });

  group('Scam guard', () {
    test('asks for PIN and CVV, not for a postal PIN code', () {
      for (final name in ['PIN', 'ATM PIN', 'UPI PIN', 'CVV', 'MPIN']) {
        expect(ScamGuard.needsWarning(name), isTrue, reason: name);
      }
      for (final name in ['PIN Code', 'Pincode', 'User Name', 'Password']) {
        expect(ScamGuard.needsWarning(name), isFalse, reason: name);
      }
    });

    test('asks for passwords too in simple mode', () async {
      await LocalData.setFlag(SharedKey.simpleMode, true);
      expect(ScamGuard.needsWarning('Password'), isTrue);
      await LocalData.setFlag(SharedKey.simpleScamWarning, false);
      expect(ScamGuard.needsWarning('Password'), isFalse);
      expect(ScamGuard.needsWarning('CVV'), isTrue);
    });
  });

  group('Backup test', () {
    late Directory folder;
    setUp(() => folder = Directory.systemTemp.createTempSync('cl_test'));
    tearDown(() => folder.deleteSync(recursive: true));

    List<int> zip(List<String> names) {
      final archive = Archive();
      for (final name in names) {
        archive.addFile(ArchiveFile(name, 3, [1, 2, 3]));
      }
      return ZipEncoder().encode(archive)!;
    }

    BackupTestService service(List<Map<String, dynamic>> values) =>
        BackupTestService(
          temporaryFolder: folder,
          readRows: (_) async => BackupRows(titles: [
            {'TITLE_ID': 't1'},
            {'TITLE_ID': 't2'}
          ], values: values),
        );

    test('counts records, damaged values and photos', () async {
      final result = await service([
        {
          'TITLE_ID': 't1',
          'SUB_FIELD_TYPE': '1',
          'VALUE': EncryptionHelper.encryptText('hello')
        },
        {'TITLE_ID': 't1', 'SUB_FIELD_TYPE': '1', 'VALUE': 'cdlk_enc:not-real'},
        {
          'TITLE_ID': 't2',
          'SUB_FIELD_TYPE': '5',
          'VALUE': EncryptionHelper.encryptText('/data/app/one.jpg')
        },
        {
          'TITLE_ID': 't2',
          'SUB_FIELD_TYPE': '5',
          'VALUE': EncryptionHelper.encryptText('/data/app/two.jpg')
        },
      ]).test(zip(['Pocket.sqlite', 'one.jpg']),
          vaultTitleIds: {'t1', 't2', 't3'});
      expect(result.opens, isTrue);
      expect(result.records, 2);
      expect(result.missingRecords, 1);
      expect(result.extraRecords, 0);
      expect(result.damagedValues, 1);
      expect(result.photos, 2);
      expect(result.missingPhotos, 1);
      expect(folder.listSync(), isEmpty, reason: 'the copy is removed');
    });

    test('a wrong or damaged file does not open', () async {
      final test = service([]);
      expect((await test.test([1, 2, 3], vaultTitleIds: {})).opens, isFalse);
      expect(
          (await test.test(zip(['a.txt']), vaultTitleIds: {})).opens, isFalse);
      final good = zip(['Pocket.sqlite']);
      expect(
          (await test
                  .test(good.sublist(0, good.length ~/ 2), vaultTitleIds: {}))
              .opens,
          isFalse);
    });
  });

  group('Lost phone plan', () {
    test('puts email first, then bank, UPI and card', () {
      expect(_items().map((i) => i.kind), [
        AccountKind.email,
        AccountKind.bank,
        AccountKind.upi,
        AccountKind.card,
        AccountKind.login,
      ]);
    });

    test('has helplines but no secrets, and remembers choices', () async {
      final plan = LostPhonePlan();
      final items = _items();
      final text = plan.shareText(items);
      expect(text, contains('1800 000 000'));
      expect(text, isNot(contains('Shopping Site')));
      for (final secret in ['Sample-Pass', '4111', '98765']) {
        expect(text, isNot(contains(secret)));
      }
      plan.toggle(items.last);
      plan.toggle(items.first);
      await plan.save();
      final loaded = LostPhonePlan.load().shareText(items);
      expect(loaded, contains('Shopping Site'));
      expect(loaded, isNot(contains('Gmail')));
    });
  });

  group('Changing my number', () {
    final change =
        NumberChange(oldNumber: '98765 43210', newNumber: '9123456780');

    test('finds the number in any spelling, never in a password', () {
      final hits = change.find(_titles, _descriptions);
      expect(hits.map((h) => h.id), ['t1', 't4', 't5']);
      expect(hits.first.fieldNames, 'Phone Number');
      expect(hits[1].replaceable, isEmpty, reason: 'UPI ID is left alone');
    });

    test('keeps the country code and longer numbers', () {
      expect(change.replaceIn('+91 98765 43210'), '+91 9123456780');
      expect(change.replaceIn('Old: 09876543210, order 129876543210555'),
          'Old: 09123456780, order 129876543210555');
      expect(change.replaceIn('9876543210@bank'), '9876543210@bank');
    });

    test('writes only the replaceable fields', () async {
      final database = _FakeDb();
      final count =
          await change.apply(change.find(_titles, _descriptions), database);
      expect(count, 2);
      expect(database.updated.keys, ['t1-Phone Number', 't5-Notes']);
      expect(database.updated['t1-Phone Number'], '+91 9123456780');
    });

    test('saves progress without readable numbers', () async {
      await NumberChange(
          oldNumber: '9876543210',
          newNumber: '9123456780',
          done: {'t1'}).save();
      expect(LocalData.getText(SharedKey.numberChange),
          isNot(contains('9876543210')));
      expect(NumberChange.load()!.done, {'t1'});
      await NumberChange.clear();
      expect(NumberChange.load(), isNull);
    });
  });

  test('Privacy proof counts seven days only', () {
    final now = DateTime(2026, 12, 23);
    NetworkLog.record(NetworkUse.ads, now: DateTime(2026, 12, 10));
    NetworkLog.record(NetworkUse.ads, now: DateTime(2026, 12, 17));
    NetworkLog.record(NetworkUse.ads, now: now);
    expect(NetworkLog.count(NetworkUse.ads, now: now), 2);
    expect(NetworkLog.count(NetworkUse.drive, now: now), 0);
  });

  test('Monthly dates roll over and fit short months', () {
    DateTime? next(String day, DateTime today) =>
        VaultInsightsService.nextMonthlyDate(day, today);
    expect(next('20', DateTime(2026, 12, 23)), DateTime(2027, 1, 20));
    expect(next('23', DateTime(2026, 12, 23, 18)), DateTime(2026, 12, 23));
    expect(next('31', DateTime(2027, 2, 3)), DateTime(2027, 2, 28));
    expect(next('0', DateTime(2027)), isNull);
  });

  test('Business vault uses the end date, not the start date', () {
    final fields = [
      _field('b1', 'Start Date', '01-Jan-2025', type: '6'),
      _field('b1', 'Valid To', '01-Jan-2027', type: '6'),
    ];
    final now = DateTime(2026, 12, 23);
    final date = BusinessVault.dateOf('b1', fields, now)!;
    expect(BusinessVault.daysUntil(date, now), 9);
  });

  group('Screens', () {
    setUp(() {
      Get.testMode = true;
      final vault = HomeScreenController(appDataBase: _FakeDb());
      Get.put<HomeScreenController>(vault);
      vault.titles.assignAll(_titles);
      vault.descriptions.assignAll(_descriptions);
    });
    tearDown(() {
      SingletonTimer().stopTimer();
      Get.reset();
    });

    Future<void> pump(WidgetTester tester, Widget home,
        {double textScale = 1}) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(GetMaterialApp(
        getPages: getpages,
        home: MediaQuery(
          data: MediaQueryData(
              size: const Size(360, 700),
              textScaler: TextScaler.linear(textScale)),
          child: home,
        ),
      ));
      await tester.pumpAndSettle();
    }

    Future<void> finish(WidgetTester tester) async {
      SingletonTimer().stopTimer();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 61));
    }

    testWidgets('every tool opens on a small phone', (tester) async {
      await pump(tester, const SafetyToolsScreen(), textScale: 1.3);
      for (final key in [
        'tool_scam',
        'tool_lost',
        'tool_backup',
        'tool_number',
        'tool_privacy',
        'tool_business',
        'tool_simple',
      ]) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        expect(find.byKey(Key(key)), findsNothing, reason: key);
        expect(tester.takeException(), isNull, reason: key);
        Get.back();
        await tester.pumpAndSettle();
      }
      await finish(tester);
    });

    testWidgets('each tool has its ad, but not while being scammed',
        (tester) async {
      await pump(tester, const SafetyToolsScreen());
      final seen = <String, String>{};
      for (final key in [
        'tool_scam',
        'tool_lost',
        'tool_backup',
        'tool_number',
        'tool_privacy',
        'tool_business',
        'tool_simple',
      ]) {
        await tester.ensureVisible(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(key)));
        await tester.pumpAndSettle();
        final banners = tester
            .widgetList<CodeLockBannerAd>(find.byType(CodeLockBannerAd))
            .map((ad) => 'banner ${ad.screenName}');
        final natives = tester
            .widgetList<CodeLockNativeAd>(find.byType(CodeLockNativeAd))
            .map((ad) => 'native ${ad.screenName}');
        seen[key] = [...banners, ...natives].join(', ');
        Get.back();
        await tester.pumpAndSettle();
      }
      expect(seen, {
        'tool_scam': '',
        'tool_lost': 'banner lost_phone_screen',
        'tool_backup': 'native backup_test_screen',
        'tool_number': 'banner number_change_screen',
        'tool_privacy': 'banner privacy_proof_screen',
        'tool_business': 'native business_vault_screen',
        'tool_simple': 'banner simple_mode_setup_screen',
      });
      await finish(tester);
    });

    testWidgets('the number list counts records without a number',
        (tester) async {
      final vault = Get.find<HomeScreenController>();
      vault.titles.add(_title('t9', 'Savings Bank Account'));
      await pump(
          tester,
          NumberListScreen(
              change: NumberChange(
                  oldNumber: '98765 43210', newNumber: '9123456780')));
      final count = NumberChange.withoutNumber(
              vault.titles, vault.descriptions, vault.categoryNameFor)
          .length;
      expect(count, greaterThan(0));
      expect(
          find.textContaining('$count bank and card record'), findsOneWidget);
      expect(find.textContaining('Instance of'), findsNothing);
      await finish(tester);
    });

    testWidgets('a PIN is copied only after the answer', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      await pump(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  ScamGuard.copy(context, text: '4821', label: 'ATM PIN'),
              child: const Text('copy'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('copy'));
      await tester.pumpAndSettle();
      expect(copied, isEmpty);
      await tester.tap(find.text('Do not copy'));
      await tester.pumpAndSettle();
      expect(copied, isEmpty);

      await tester.tap(find.text('copy'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scam_yes')));
      await tester.pumpAndSettle();
      expect(copied, isEmpty);
      expect(find.text('Is this a scam?'), findsOneWidget);
      Get.back();
      await tester.pumpAndSettle();

      await tester.tap(find.text('copy'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('scam_copy')));
      await tester.pumpAndSettle();
      expect(copied, ['4821']);
      await finish(tester);
    });

    testWidgets('simple mode shows every record and hides secrets',
        (tester) async {
      await LocalData.setFlag(SharedKey.simpleMode, true);
      await LocalData.setFlag(SharedKey.simpleVeryBig, true);
      await pump(tester, const SizedBox());
      // The controller has finished loading its empty test database by now.
      final vault = Get.find<HomeScreenController>();
      vault.titles.assignAll(_titles);
      vault.descriptions.assignAll(_descriptions);
      Get.to(() => const SimpleHomeScreen());
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(find.text('Other records'), 120,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Other records'), findsOneWidget);
      await tester.scrollUntilVisible(find.text('My banks'), -120,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('My banks'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sample Bank'));
      await tester.pumpAndSettle();
      expect(find.text('+91 98765 43210'), findsOneWidget);
      expect(find.text('9876543210'), findsNothing);
      expect(find.text('Open to edit'), findsNothing);
      await tester.scrollUntilVisible(find.text('Show'), 120,
          scrollable: find.byType(Scrollable).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Show'));
      await tester.pumpAndSettle();
      expect(find.text('9876543210'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await finish(tester);
    });
  });

  test('the Safety tools route is registered', () {
    expect(getpages.any((p) => p.name == AppRoutes.SafetyToolsScreen), isTrue);
  });
}
