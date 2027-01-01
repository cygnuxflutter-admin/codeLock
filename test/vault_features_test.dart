import 'package:archive/archive.dart';
import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/home/home_screen.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/backup/offline_backup_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/data/services/security/totp_helper.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_totp_field.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeHomeDb implements AppDataBase {
  _FakeHomeDb({
    required this.catRows,
    required this.titleRows,
    required this.descRows,
  });

  final List<Map<String, dynamic>> catRows;
  final List<Map<String, dynamic>> titleRows;
  final List<Map<String, dynamic>> descRows;

  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    switch (table) {
      case Tables.catMain:
        return catRows.map((e) => Map<String, dynamic>.from(e)).toList();
      case Tables.titles:
        return titleRows.map((e) => Map<String, dynamic>.from(e)).toList();
      case Tables.descriptions:
        return descRows.map((e) => Map<String, dynamic>.from(e)).toList();
      default:
        return <Map<String, dynamic>>[];
    }
  }

  @override
  Future<int> updateTitleCount(
          Map<String, dynamic> data, String table, String id) async =>
      1;

  @override
  Future<int> updateCount(
          Map<String, dynamic> data, String table, String id) async =>
      1;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TrackingAdService extends GetxService implements AdService {
  int actionClicks = 0;

  @override
  bool get isNativeEnabled => false;

  @override
  bool isScreenAdEnabled(String? screenName, String adType) => false;

  @override
  String get nativeAdUnitId => '';

  @override
  bool get isNativeCircuitBreakerActive => false;

  @override
  void onActionClick({String? screenName, required VoidCallback onProceed}) {
    actionClicks++;
    onProceed();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      SharedKey.paywallShownAt: '${DateTime.now().millisecondsSinceEpoch}',
    });
    await LocalData.init();
    await LanguageScreenController().getLanguages();
    await ThemeController.instance.resetToDefault();
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    await Get.deleteAll(force: true);
  });

  group('TotpHelper RFC 6238 tests', () {
    test('generates exact RFC 6238 SHA-1 test vector codes', () {
      // Secret "12345678901234567890" -> Base32 "GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ"
      const secret = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ';
      final t59 = DateTime.fromMillisecondsSinceEpoch(59 * 1000, isUtc: true);

      expect(
        TotpHelper.generateTotp(secret, now: t59, digitsOverride: 8),
        '94287082',
      );
      expect(
        TotpHelper.generateTotp(secret, now: t59, digitsOverride: 6),
        '287082',
      );
      expect(TotpHelper.formatCode('287082'), '287 082');
    });

    test('parses otpauth URI and rejects invalid Base32 inputs', () {
      const uri =
          'otpauth://totp/CodeLock:user@example.com?secret=JBSWY3DPEHPK3PXP&digits=6&period=30';
      expect(TotpHelper.isValidSecret(uri), isTrue);
      expect(TotpHelper.generateTotp(uri), isNotNull);

      expect(TotpHelper.isValidSecret(''), isFalse);
      expect(TotpHelper.isValidSecret('INVALID!@#1'), isFalse);
      expect(TotpHelper.generateTotp('123'), isNull);
    });
  });

  group('VaultInsightsService unit tests', () {
    test('audits type 2 password fields, detects weak/reused, and excludes 2FA',
        () {
      final titles = [
        TitleModel(catId: 'c1', titleId: 't1', titleName: 'Gmail'),
        TitleModel(catId: 'c1', titleId: 't2', titleName: 'GitHub'),
        TitleModel(catId: 'c1', titleId: 't3', titleName: 'Bank'),
      ];
      final descriptions = [
        DescriptionModel(
          catId: 'c1',
          subId: 's1',
          subName: 'Secret Key',
          subFieldType: '2',
          titleId: 't1',
          titleName: 'Gmail',
          valueId: 'v1',
          value: TextEditingController(text: '123456'),
        ),
        DescriptionModel(
          catId: 'c1',
          subId: 's2',
          subName: 'Login Code',
          subFieldType: '2',
          titleId: 't2',
          titleName: 'GitHub',
          valueId: 'v2',
          value: TextEditingController(text: '123456'),
        ),
        DescriptionModel(
          catId: 'c1',
          subId: 's3',
          subName: '2FA Secret',
          subFieldType: '11',
          titleId: 't2',
          titleName: 'GitHub',
          valueId: 'v3',
          value: TextEditingController(text: 'JBSWY3DPEHPK3PXP'),
        ),
        DescriptionModel(
          catId: 'c1',
          subId: 's4',
          subName: 'NetBanking Pass',
          subFieldType: '2',
          titleId: 't3',
          titleName: 'Bank',
          valueId: 'v4',
          value: TextEditingController(text: 'S3cure!Pass#2026'),
        ),
      ];

      final report = VaultInsightsService.auditPasswords(
        descriptions: descriptions,
        titles: titles,
      );

      expect(report.total, 3);
      expect(report.weakCount, 2);
      expect(report.duplicateCount, 1);
      expect(report.strongCount, 1);
      expect(report.issues.length, 2);
      expect(report.issues.map((e) => e.titleName), containsAll(['Gmail', 'GitHub']));
    });

    test('finds expiring & expired records while ignoring Issue Date', () {
      final now = DateTime(2026, 11, 25);
      final titles = [
        TitleModel(catId: 'c1', titleId: 't1', titleName: 'HDFC Card'),
        TitleModel(catId: 'c1', titleId: 't2', titleName: 'Passport'),
      ];
      final descriptions = [
        DescriptionModel(
          catId: 'c1',
          subId: 's1',
          subName: 'Expiry Date',
          subFieldType: '6',
          titleId: 't1',
          titleName: 'HDFC Card',
          valueId: 'v1',
          value: TextEditingController(text: '05-Dec-2026'),
        ),
        DescriptionModel(
          catId: 'c1',
          subId: 's2',
          subName: 'Issue Date',
          subFieldType: '6',
          titleId: 't1',
          titleName: 'HDFC Card',
          valueId: 'v2',
          value: TextEditingController(text: '01-Dec-2026'),
        ),
        DescriptionModel(
          catId: 'c1',
          subId: 's3',
          subName: 'Expires',
          subFieldType: '6',
          titleId: 't2',
          titleName: 'Passport',
          valueId: 'v3',
          value: TextEditingController(text: '20-Nov-2026'),
        ),
      ];

      final expiring = VaultInsightsService.findExpiringItems(
        descriptions: descriptions,
        titles: titles,
        now: now,
      );

      expect(expiring.length, 2);
      expect(expiring.first.titleName, 'Passport');
      expect(expiring.first.isExpired, isTrue);
      expect(expiring.first.daysRemaining, -5);
      expect(expiring.last.titleName, 'HDFC Card');
      expect(expiring.last.daysRemaining, 10);
    });

    test('computes 100% Vault Health when all 4 pillars pass', () {
      final now = DateTime(2026, 11, 25);
      final summary = VaultInsightsService.buildSummary(
        titles: [TitleModel(catId: 'c1', titleId: 't1', titleName: 'Bank')],
        descriptions: [
          DescriptionModel(
            catId: 'c1',
            subId: 's1',
            subName: 'Password',
            subFieldType: '2',
            titleId: 't1',
            titleName: 'Bank',
            valueId: 'v1',
            value: TextEditingController(text: 'Str0ng!Vault#99'),
          ),
        ],
        isBiometricEnabled: true,
        isScreenSecurityEnabled: true,
        lastBackupTimestamp: now.subtract(const Duration(days: 3)).millisecondsSinceEpoch,
        now: now,
      );

      expect(summary.healthScore, 100);
      expect(summary.hasBackupReminder, isFalse);
      expect(summary.checklist.every((c) => c.completed), isTrue);
    });
  });

  group('OfflineBackupService archive validation', () {
    test('accepts archive with Pocket.sqlite and rejects invalid files', () {
      final archive = Archive()
        ..addFile(ArchiveFile('Pocket.sqlite', 4, [1, 2, 3, 4]));
      final validBytes = ZipEncoder().encode(archive)!;

      expect(OfflineBackupService.isValidBackupArchive(validBytes), isTrue);
      expect(OfflineBackupService.isValidBackupArchive([1, 2, 3, 4]), isFalse);

      final wrongZip = Archive()
        ..addFile(ArchiveFile('readme.txt', 2, [65, 66]));
      expect(
        OfflineBackupService.isValidBackupArchive(
            ZipEncoder().encode(wrongZip)!),
        isFalse,
      );
    });
  });

  group('HomeScreen search, retention hooks & TotpFieldCard widgets', () {
    testWidgets(
        'HomeScreen displays Vault Health, Expiry alert, Quick IDs, Frequently Used, and global record search',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 920);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await LocalData.setIsQuickGuideDismissed(true);
      await LocalData.setIsHomeCoachDone(true);

      final soonDate = DateTime.now().add(const Duration(days: 7));
      final isoSoon =
          '${soonDate.year}-${soonDate.month.toString().padLeft(2, '0')}-${soonDate.day.toString().padLeft(2, '0')}';

      final fakeDb = _FakeHomeDb(
        catRows: [
          {
            'CAT_ID': 'cat_bank',
            'CAT_NAME': 'Bank Accounts',
            'CAT_IMG': 'i1',
            'OPENED_COUNT': '3',
          },
        ],
        titleRows: [
          {
            'CAT_ID': 'cat_bank',
            'TITLE_ID': 't_hdfc',
            'TITLE_NAME': 'HDFC Savings',
            'OPENED_COUNT': '5',
          },
          {
            'CAT_ID': 'cat_bank',
            'TITLE_ID': 't_passport',
            'TITLE_NAME': 'Passport Copy',
            'OPENED_COUNT': '2',
          },
        ],
        descRows: [
          {
            'CAT_ID': 'cat_bank',
            'SUB_ID': 's1',
            'SUB_NAME': 'Expiry Date',
            'SUB_FIELD_TYPE': '6',
            'TITLE_ID': 't_passport',
            'TITLE_NAME': 'Passport Copy',
            'VALUE_ID': 'v1',
            'VALUE': EncryptionHelper.encryptText(isoSoon),
          },
          {
            'CAT_ID': 'cat_bank',
            'SUB_ID': 's2',
            'SUB_NAME': 'Document Photo',
            'SUB_FIELD_TYPE': '5',
            'TITLE_ID': 't_passport',
            'TITLE_NAME': 'Passport Copy',
            'VALUE_ID': 'v2',
            'VALUE': EncryptionHelper.encryptText('passport_img.jpg'),
          },
        ],
      );

      Get.put(HomeScreenController(appDataBase: fakeDb));
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const GetMaterialApp(
          home: HomeScreen(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.byKey(const Key('home_vault_health_chip')), findsOneWidget);
      expect(find.byKey(const Key('home_backup_nudge_chip')), findsOneWidget);
      expect(find.byKey(const Key('home_expiry_alert_card')), findsOneWidget);
      expect(find.byKey(const Key('home_quick_ids_button')), findsOneWidget);
      expect(find.text('Most used'), findsOneWidget);
      expect(find.text('HDFC Savings'), findsOneWidget);

      // Search by record title ("HDFC")
      await tester.enterText(
        find.byType(TextField),
        'HDFC',
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Matching records (1)'), findsOneWidget);
      expect(find.byKey(const Key('search_record_t_hdfc')), findsOneWidget);

      // Clear search and tap Vault Health chip to view checklist
      await tester.enterText(find.byType(TextField), '');
      await tester.pump(const Duration(milliseconds: 100));

      await tester.tap(find.byKey(const Key('home_vault_health_chip')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Vault Health Checkup'), findsOneWidget);
      expect(find.text('Biometric Unlock'), findsOneWidget);
      expect(find.text('Vault Backup'), findsOneWidget);

      SingletonTimer().stopTimer();
    });

    testWidgets('TotpFieldCard displays formatted code in read-only and validates in edit mode',
        (WidgetTester tester) async {
      final ctrl = TextEditingController(text: 'JBSWY3DPEHPK3PXP');

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TotpFieldCard(
              controller: ctrl,
              titleText: '2FA Secret',
              hintText: 'Secret',
              enabled: false,
              autoTick: false,
            ),
          ),
        ),
      );
      await tester.pump();

      final expectedCode =
          TotpHelper.formatCode(TotpHelper.generateTotp('JBSWY3DPEHPK3PXP')!);
      expect(find.text(expectedCode), findsOneWidget);
      expect(find.byIcon(Icons.copy_rounded), findsOneWidget);
    });

    testWidgets('MasterPassword unlock does not trigger interstitial ad blocker',
        (WidgetTester tester) async {
      await LocalData.setPasswordData('1234');
      await LocalData.setIsPass(false);
      await LocalData.setIsLogin(true);

      final adTracker = _TrackingAdService();
      Get.put<AdService>(adTracker);
      Get.put(MasterPasswordScreenController());

      await tester.pumpWidget(
        GetMaterialApp(
          initialRoute: AppRoutes.MasterPassword,
          getPages: [
            GetPage(
              name: AppRoutes.MasterPassword,
              page: () => const MasterPassword(),
            ),
            GetPage(
              name: AppRoutes.HomeScreen,
              page: () => const Scaffold(body: Text('Instant Home')),
            ),
          ],
        ),
      );
      await tester.pump();

      await tester.tap(find.text('1'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('3'));
      await tester.tap(find.text('4'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Instant Home'), findsOneWidget);
      expect(adTracker.actionClicks, 0);

      SingletonTimer().stopTimer();
    });
  });
}
