import 'package:code_lock/app/core/widgets/code_lock_button.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/data/services/backup/backup_lock.dart';
import 'package:code_lock/app/data/services/backup/backup_password.dart';
import 'package:code_lock/app/data/services/backup/google_drive_back_up.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/utils/field_validation_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen_controller.dart'
    hide Status;
import 'package:code_lock/app/modules/settings/setting_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/security/clipboard_service.dart';
import 'package:code_lock/app/data/services/security/native_security.dart';
import 'package:code_lock/app/core/utils/steady_clock.dart';
import 'package:code_lock/app/data/services/security/totp_helper.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:shared_preferences/shared_preferences.dart';

class _Db implements AppDataBase {
  _Db(this.tables);

  final Map<String, List<Map<String, dynamic>>> tables;
  final List<Map<String, dynamic>> records = [];
  Completer<void>? wait;
  bool fails = false;

  @override
  Future<List<Map<String, dynamic>>> query(String table) async =>
      [...?tables[table]];

  @override
  Future<int> insert(Map<String, dynamic> data, String table) async {
    // The columns are text, so SQLite gives every value back as text.
    tables.putIfAbsent(table, () => []).add(
        {for (final value in data.entries) value.key: '${value.value}'});
    return 1;
  }

  @override
  Future<void> insertRecord(Map<String, dynamic> title,
      List<Map<String, dynamic>> descriptions) async {
    await wait?.future;
    if (fails) throw Exception('disk full');
    records.add({'title': title, 'values': descriptions});
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _BrokenDrive extends DriveBackUP {
  @override
  Future<List<drive.File>> getAll() async =>
      throw Exception('SocketException: Failed host lookup');

  @override
  Future<void> deleteFile(String id) async =>
      throw Exception('SocketException: Failed host lookup');
}

class _Settings extends SettingScreenController {
  @override
  DriveBackUP get drive => _BrokenDrive();
}

const _security = MethodChannel('com.neev.codelock/security');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  void onNative(Future<Object?> Function(MethodCall call)? handler) {
    NativeSecurity.isAvailable = handler != null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(_security, handler);
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({'isLogin': true});
    await LocalData.init();
    BackupLock.rounds = 10;
  });

  tearDown(() async {
    onNative(null);
    SingletonTimer().stopTimer();
    await Get.deleteAll(force: true);
    Get.reset();
  });

  group('passwords and codes can be saved', () {
    String? check(String name, String type, String value) =>
        FieldValidationHelper.getValidator(type, fieldName: name)(value);

    test('a password may be anything, whatever its field is called', () {
      for (final name in [
        'Email Password',
        'Website Password',
        'Mobile Password',
        'Bank Account Password',
        'Balance Password',
        'IFSC Password',
      ]) {
        for (final type in ['1', '2']) {
          expect(check(name, type, r'Tr0ub4dor &3'), isNull, reason: name);
          expect(
              FieldValidationHelper.getInputFormatters(type, fieldName: name),
              isNull,
              reason: name);
          expect(FieldValidationHelper.getMaxLength(type, fieldName: name),
              isNull,
              reason: name);
        }
      }
      expect(check('PIN', '2', 'abcd'), isNotNull);
      expect(check('PIN', '2', '1234'), isNull);
      expect(check('Password', '2', ''), isNotNull);
    });

    test('only number and phone fields take a phone number', () {
      expect(check('Contact Name', '1', 'Asha'), isNull);
      expect(check('Mobile Plan', '1', 'Unlimited'), isNull);
      expect(check('Mobile Number', '4', 'abc'), isNotNull);
      expect(check('Contact Number', '0', '9876543210'), isNull);
    });

    test('correct email addresses and SWIFT codes pass', () {
      expect(check('Email', '8', 'me+bank@gmail.com'), isNull);
      expect(check('Email', '8', "o'neil@mail.co.in"), isNull);
      for (final wrong in ['me', 'me@', '@a.com', 'a b@c.com', 'a@b']) {
        expect(check('Email', '8', wrong), isNotNull, reason: wrong);
      }
      expect(check('SWIFT Code', '1', 'SBININBB'), isNull);
      expect(check('BIC', '1', 'SBININBB123'), isNull);
      expect(check('SWIFT Code', '1', 'SBININBB1'), isNotNull);
      expect(check('IFSC Code', '1', 'SBININBB'), isNotNull);
      expect(check('IFSC Code', '1', 'SBIN0001234'), isNull);
    });
  });

  test('only real PINs and passwords count as passwords', () {
    bool isSecret(String name, [String type = '1']) =>
        VaultInsightsService.isPasswordField(
            DescriptionModel(subName: name, subFieldType: type));
    for (final name in [
      'Shipping Address',
      'Shopping Site',
      'Opinion',
      'Camping Club',
      'PIN Code',
      'Pincode',
      'Home Pin-Code',
    ]) {
      expect(isSecret(name), isFalse, reason: name);
      expect(FieldValidationHelper.isPinField(name), isFalse, reason: name);
    }
    for (final name in [
      'PIN',
      'ATM PIN',
      'UPI PIN',
      'mPIN',
      'TPIN',
      'ATM_PIN',
      'SIM PIN Code',
      'Login Password',
      'Passcode',
    ]) {
      expect(isSecret(name), isTrue, reason: name);
    }
    expect(isSecret('PIN Code', '2'), isTrue);
    for (final name in ['PIN', 'ATM PIN', 'MPIN', 'Credit Card PIN']) {
      expect(FieldValidationHelper.isPinField(name), isTrue, reason: name);
    }
  });

  test('only dates on which something ends are expiry dates', () {
    final now = DateTime(2026, 12, 26);
    List<String> found(Map<String, String> fields) => [
          for (final item in VaultInsightsService.findExpiringItems(
            now: now,
            titles: const [],
            descriptions: [
              for (final field in fields.entries)
                DescriptionModel(
                    titleId: field.key,
                    subName: field.key,
                    subFieldType: field.value,
                    value: TextEditingController(text: '21-Dec-2026')),
            ],
          ))
            item.fieldName,
        ];
    expect(
        found({
          'Purchase Date': '6',
          'Last Service': '6',
          'Date': '6',
          'Issue Date': '6',
          'Date of Birth': '6',
          'Start Date': '6',
          'Valid From': '6',
          'Last Renewal': '6',
          'Residue': '6',
          'Next Of Kin': '1',
        }),
        isEmpty);
    const ends = {
      'Expiry Date': '6',
      'Expires': '6',
      'Valid To': '6',
      'Card Expiry': '1',
      'Renewal Date': '6',
      'Due Date': '6',
      'End Date': '6',
      'Next Service': '6',
      'Maturity Date': '6',
      'Exp. Date': '6',
      'સમાપ્તિ તારીખ': '6',
    };
    expect(found(ends), unorderedEquals(ends.keys));
  });

  test('2FA codes follow RFC 6238 for every algorithm', () {
    String uri(String key, String algorithm) =>
        'otpauth://totp/x?digits=8&algorithm=$algorithm'
        '&secret=${TotpHelper.encodeUtf8ToBase32(key)}';
    const key32 = '12345678901234567890123456789012';
    const key64 =
        '1234567890123456789012345678901234567890123456789012345678901234';
    String? at(int seconds, String address) => TotpHelper.generateTotp(address,
        now: DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true));

    expect(at(59, uri('12345678901234567890', 'SHA1')), '94287082');
    expect(at(59, uri(key32, 'SHA256')), '46119246');
    expect(at(1111111109, uri(key32, 'sha-256')), '68084774');
    expect(at(59, uri(key64, 'SHA512')), '90693936');
    expect(at(20000000000, uri(key64, 'HmacSHA512')), '47863826');
    expect(at(59, uri(key32, 'MD5')), isNull);
  });

  group('wrong passcodes', () {
    int elapsed = 0;
    int boot = 0;

    setUp(() {
      elapsed = 5000000;
      boot = 7;
      onNative((call) async =>
          call.method == 'steadyClock' ? [elapsed, boot] : null);
    });

    test('the wait follows the time since the start of the phone', () async {
      await LocalData.reload();
      for (int i = 0; i < 3; i++) {
        await LocalData.addFailedAttempt();
      }
      // A time of day would be far bigger than this.
      expect(LocalData.getLockoutUntil, lessThan(5000000 + 121000));
      expect(LocalData.getRemainingLockoutSeconds(), inInclusiveRange(119, 120));

      elapsed += 60000;
      await LocalData.reload();
      expect(LocalData.getRemainingLockoutSeconds(), inInclusiveRange(60, 61));

      // A restart does not shorten it.
      elapsed = 1000;
      boot = 8;
      await LocalData.reload();
      expect(LocalData.getRemainingLockoutSeconds(), 120);

      elapsed += 121000;
      await LocalData.reload();
      expect(LocalData.getRemainingLockoutSeconds(), 0);
      expect(LocalData.getFailedAttempts, 0);
      expect(SteadyClock.bootCount, 8);
    });
  });

  group('a copied secret', () {
    Future<void> copy(WidgetTester tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      await ClipboardService.instance.copyWithAutoClear(
          tester.element(find.byType(Scaffold)),
          text: 'secret');
      await tester.pump();
    }

    testWidgets('is cleared by native code, which needs no reading',
        (tester) async {
      final calls = <String>[];
      onNative((call) async {
        calls.add(call.method);
        if (call.method == 'copySecret') {
          expect(call.arguments, {'text': 'secret', 'seconds': 30});
        }
        return true;
      });
      await copy(tester);
      expect(calls, ['copySecret']);
      await tester.pump(const Duration(seconds: 31));
      expect(calls, ['copySecret', 'clearSecret']);
      await tester.pumpAndSettle();
    });
  });

  testWidgets('a user without a passcode is never asked for one',
      (tester) async {
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: AppRoutes.PolicyInfoScreen,
      getPages: [
        GetPage(
            name: AppRoutes.PolicyInfoScreen, page: () => const Text('Terms')),
        GetPage(name: AppRoutes.MasterPassword, page: () => const Text('Lock')),
      ],
    ));
    for (final hasPasscode in [false, true]) {
      await LocalData.setIsLogin(hasPasscode);
      detectOnTap();
      await tester.pump(const Duration(seconds: 25));
      await tester.pumpAndSettle();
      expect(find.text('Lock'), hasPasscode ? findsOneWidget : findsNothing);
    }
  });

  testWidgets('tapping Save twice stores one record, and a failure is shown',
      (tester) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = _Db({
      Tables.subCat: [
        {
          'CAT_ID': 'c1',
          'SUB_ID': 's1',
          'SUB_NAME': 'User Name',
          'SUB_FIELD_TYPE': '1',
          'IS_MANDATORY': '2',
        },
      ],
    });
    final controller = Get.put(InfoAddValueScreenController(
        appDataBase: db, initialArgs: {'catId': 'c1', 'catName': 'Logins'}));
    await tester.pumpWidget(GetMaterialApp(
      home: const Scaffold(body: Text('Home')),
      getPages: [GetPage(name: '/add', page: () => Infoaddvalue())],
    ));
    unawaited(Get.toNamed('/add'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Bank');
    await tester.enterText(find.byType(TextField).last, 'asha');
    expect(controller.dataIn.first.controller!.text, 'asha');

    db.fails = true;
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.pump();
    expect(find.text('Saving failed. Please try again.'), findsOneWidget);
    expect(find.byType(Infoaddvalue), findsOneWidget);

    db.fails = false;
    db.wait = Completer();
    await tester.tap(find.text('Save'));
    await tester.pump();
    await tester.tap(find.byType(CodeLockButton));
    await tester.pump();
    db.wait!.complete();
    await tester.pumpAndSettle();
    expect(db.records, hasLength(1));
    expect(db.records.first['title']['TITLE_NAME'], 'Bank');
    expect(db.records.first['values'], hasLength(1));
    expect(find.text('Home'), findsOneWidget);
    SingletonTimer().stopTimer();
  });

  group('templates', () {
    Map<String, dynamic> category(String id, String name) =>
        {'CAT_ID': id, 'CAT_NAME': name, 'CAT_IMG': 'i6', 'OPENED_COUNT': '0'};
    Map<String, dynamic> field(String cat, String name, String type) => {
          'CAT_ID': cat,
          'SUB_ID': '$cat$name',
          'SUB_NAME': name,
          'SUB_FIELD_TYPE': type,
          'IS_MANDATORY': '0',
        };
    QuickTemplatePreset preset(String id) =>
        VaultInsightsService.quickTemplates.firstWhere((p) => p.id == id);

    Future<HomeScreenController> home(_Db db) async {
      final controller = HomeScreenController(appDataBase: db);
      await controller.getCatMainData();
      return controller;
    }

    List<String> names(_Db db, String? id) => [
          for (final row in db.tables[Tables.subCat]!)
            if (row['CAT_ID'] == id) row['SUB_NAME'].toString(),
        ];

    test('Web Login + 2FA gets its missing fields once', () async {
      final db = _Db({
        Tables.catMain: [category('w', 'Web Logins')],
        Tables.subCat: [
          field('w', 'UserName', '1'),
          field('w', 'Password', '2'),
        ],
      });
      final vault = await home(db);
      for (int i = 0; i < 2; i++) {
        expect(await vault.ensureCategoryForTemplate(preset('login_2fa')), 'w');
        expect(names(db, 'w'),
            ['UserName', 'Password', 'Website URL', '2FA Secret']);
      }
    });

    test('a category that only sounds alike is not used', () async {
      final db = _Db({
        Tables.catMain: [category('h', 'Holidays'), category('p', 'Passport')],
        Tables.subCat: [field('p', 'Number', '4')],
      });
      final vault = await home(db);
      final id = await vault.ensureCategoryForTemplate(preset('id_document'));
      expect(id, isNot(anyOf('h', 'p')));
      expect(names(db, id), hasLength(4));
      expect(names(db, 'p'), ['Number']);
      // Records with fields of their own keep using a matching category.
      expect(
          await vault.ensureCategoryForTemplate(preset('id_document'),
              needsFields: false),
          isNotNull);
    });

    test('the default card category is complete already', () async {
      final db = _Db({
        Tables.catMain: [category('c', 'Credit Cards')],
        Tables.subCat: [
          field('c', 'Card Number', '0'),
          field('c', 'Expiry Date', '6'),
          field('c', 'Issue Date', '6'),
          field('c', 'PIN', '2'),
          field('c', 'Security Code', '0'),
        ],
      });
      final vault = await home(db);
      expect(await vault.ensureCategoryForTemplate(preset('payment_card')), 'c');
      expect(names(db, 'c'), hasLength(5));
    });
  });

  group('backup password', () {
    final zip = Uint8List.fromList(List.generate(5000, (i) => i % 251));

    test('opens only with the right password and an untouched file', () async {
      final locked = await BackupLock.lock(zip, 'pässword 1');
      expect(BackupLock.isLocked(locked), isTrue);
      expect(BackupLock.isLocked(zip), isFalse);
      expect(await BackupLock.unlock(locked, 'pässword 1'), zip);
      expect(await BackupLock.unlock(locked, 'pässword 2'), isNull);
      expect(await BackupLock.lock(zip, 'pässword 1'), isNot(locked));
      for (final at in [12, 30, 60, locked.length - 1]) {
        final changed = Uint8List.fromList(locked)..[at] ^= 1;
        expect(await BackupLock.unlock(changed, 'pässword 1'), isNull);
      }
      expect(await BackupLock.unlock(locked.sublist(0, 50), 'pässword 1'),
          isNull);
    });

    testWidgets('is chosen once, kept encrypted and asked for when it differs',
        (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final context = tester.element(find.byType(Scaffold));
      Future<void> type(String key, String text) =>
          tester.enterText(find.byKey(Key(key)), text);
      Future<void> done() async {
        await tester.tap(find.byKey(const Key('backup_password_done')));
        await tester.pumpAndSettle();
      }

      String? chosen;
      unawaited(BackupPassword.forNewBackup(context)
          .then((value) => chosen = value));
      await tester.pumpAndSettle();
      await type('backup_password', 'short');
      await done();
      expect(find.textContaining('at least 8'), findsOneWidget);
      await type('backup_password', 'long enough');
      await type('backup_password_repeat', 'long enoug');
      await done();
      expect(find.textContaining('not the same'), findsOneWidget);
      await type('backup_password_repeat', 'long enough');
      await done();
      expect(chosen, 'long enough');
      expect(await BackupPassword.forNewBackup(context), 'long enough');
      final stored = (await SharedPreferences.getInstance())
          .getString(SharedKey.backupPassword)!;
      expect(stored, startsWith('cdlk_'));

      await tester.runAsync(() async {
        final own = await BackupLock.lock(zip, 'long enough');
        expect(await BackupPassword.open(context, own), zip);
        expect(await BackupPassword.open(context, zip), zip,
            reason: 'older backups have no password');
      });

      final other = (await tester
          .runAsync(() => BackupLock.lock(zip, 'another one')))!;
      Uint8List? opened;
      await tester.runAsync(() async {
        unawaited(BackupPassword.open(context, other)
            .then((value) => opened = value));
        await Future.delayed(const Duration(seconds: 1));
      });
      await tester.pumpAndSettle();
      for (final attempt in ['wrong one', 'another one']) {
        await type('backup_password', attempt);
        await tester.tap(find.byKey(const Key('backup_password_done')));
        await tester.runAsync(
            () => Future.delayed(const Duration(milliseconds: 1500)));
        await tester.pumpAndSettle();
        if (attempt == 'wrong one') {
          expect(find.textContaining('Wrong password'), findsOneWidget);
        }
      }
      await tester.runAsync(() => Future.delayed(Duration.zero));
      expect(opened, zip);
      expect(find.byType(AlertDialog), findsNothing);
      SingletonTimer().stopTimer();
    });
  });

  testWidgets('a Drive problem is never shown as success or as no backups',
      (tester) async {
    await tester.pumpWidget(const GetMaterialApp(home: Scaffold()));
    final settings = _Settings();
    final errors = <Object>[];
    final lists = <Object>[];
    settings.streamFiles.stream
        .listen(lists.add, onError: (Object e) => errors.add(e));
    await settings.getAllBackUp();
    await tester.pump();
    expect(lists, isEmpty);
    expect(errors.single, contains('Check the internet'));

    settings.deleteBackUp('id');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Delete Failed'), findsOneWidget);
    expect(find.text('Backup Deleted'), findsNothing);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
  });
}
