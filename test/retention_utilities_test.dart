import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/record_detail/description_screen.dart';
import 'package:code_lock/app/modules/record_detail/description_screen_controller.dart';
import 'package:code_lock/app/modules/home/home_screen.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/settings/setting_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/data/services/vault/shortcut_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/data/services/security/totp_helper.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:code_lock/app/data/services/vault/vault_share_helper.dart';
import 'package:code_lock/app/modules/home/widgets/live_totp_widgets.dart';
import 'package:code_lock/app/modules/home/widgets/vault_insights_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeRetentionDb implements AppDataBase {
  _FakeRetentionDb({
    this.catRows = const [],
    this.titleRows = const [],
    this.descriptionRows = const [],
  });

  final List<Map<String, dynamic>> catRows;
  final List<Map<String, dynamic>> titleRows;
  final List<Map<String, dynamic>> descriptionRows;

  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    switch (table) {
      case Tables.catMain:
        return catRows.map((e) => Map<String, dynamic>.from(e)).toList();
      case Tables.titles:
        return titleRows.map((e) => Map<String, dynamic>.from(e)).toList();
      case Tables.descriptions:
        return descriptionRows
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      default:
        return <Map<String, dynamic>>[];
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _SilentAdService extends GetxService implements AdService {
  @override
  bool isShowingAd = false;

  @override
  bool isIntentSuppressed = false;

  @override
  bool get wasAdRecentlyDismissed => false;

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
  bool get isNativeCircuitBreakerActive => false;

  @override
  void triggerNativeCircuitBreaker() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const adsChannelName = 'plugins.flutter.io/google_mobile_ads';
  const localAuthChannelName = 'plugins.flutter.io/local_auth';
  String? lastClipboardText;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      SharedKey.isLogin: true,
      SharedKey.isHomeCoachDone: true,
      SharedKey.isQuickGuideDismissed: true,
      SharedKey.biometricSuggestionDismissed: true,
    });
    await LocalData.init();
    await LocalData.setAutoClearSec(15);
    await LanguageScreenController().getLanguages();
    await ThemeController.instance.resetToDefault();
    RemoteConfigService.instance.clearFallbackForTesting();
    BiometricService.instance.resetForTesting();
    ShortcutService.instance.resetForTesting();
    VaultShareHelper.shareOverrideForTesting = null;
    lastClipboardText = null;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, (ByteData? message) async {
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel(localAuthChannelName),
            (MethodCall call) async {
      switch (call.method) {
        case 'getAvailableBiometrics':
          return <String>[];
        case 'isDeviceSupported':
          return false;
        default:
          return null;
      }
    });
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform,
            (MethodCall call) async {
      if (call.method == 'Clipboard.setData') {
        final args = call.arguments as Map?;
        lastClipboardText = args?['text']?.toString();
      } else if (call.method == 'Clipboard.getData') {
        return {'text': lastClipboardText ?? ''};
      }
      return null;
    });
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    VaultShareHelper.shareOverrideForTesting = null;
    ShortcutService.instance.resetForTesting();
    BiometricService.instance.resetForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(adsChannelName, null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel(localAuthChannelName), null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
    RemoteConfigService.instance.clearFallbackForTesting();
    await ThemeController.instance.resetToDefault();
    await Get.deleteAll(force: true);
    Get.reset();
  });

  group('VaultShareHelper formatted copy & share', () {
    test('formats non-secret Bank fields and excludes Password, PIN, CVV, TOTP',
        () {
      final summary = VaultShareHelper.formatSummary(
        title: 'Sbi',
        categoryName: 'Bank Accounts',
        entries: const [
          ShareFieldEntry(
            label: 'Account Number',
            value: '123456789012',
            subFieldType: '0',
          ),
          ShareFieldEntry(
            label: 'IFSC Code',
            value: 'SBIN0001234',
            subFieldType: '1',
          ),
          ShareFieldEntry(
            label: 'PIN',
            value: '4321',
            subFieldType: '2',
          ),
          ShareFieldEntry(
            label: 'CVV',
            value: '999',
            subFieldType: '0',
          ),
          ShareFieldEntry(
            label: '2FA Key',
            value: 'JBSWY3DPEHPK3PXP',
            subFieldType: '11',
          ),
          ShareFieldEntry(
            label: 'Photo',
            value: 'card_front.jpg',
            subFieldType: '5',
          ),
        ],
      );

      expect(summary.includedFieldCount, 2);
      expect(summary.omittedSensitiveCount, 3);
      expect(
        summary.formattedText,
        'Bank Accounts — Sbi\nAccount Number: 123456789012\nIFSC Code: SBIN0001234',
      );
      expect(summary.formattedText, isNot(contains('4321')));
      expect(summary.formattedText, isNot(contains('999')));
      expect(summary.formattedText, isNot(contains('JBSWY3DPEHPK3PXP')));
      expect(summary.formattedText, isNot(contains('card_front.jpg')));
    });

    testWidgets(
        'DescriptionScreen View Mode provides 1-tap Copy Details & Share Summary excluding secrets',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      String? sharedText;
      String? sharedSubject;
      VaultShareHelper.shareOverrideForTesting = (text, {subject}) async {
        sharedText = text;
        sharedSubject = subject;
      };

      final db = _FakeRetentionDb(
        catRows: [
          {
            'CAT_ID': 'cat_bank',
            'CAT_NAME': 'Bank Accounts',
            'CAT_IMG': 'i1',
            'OPENED_COUNT': '1',
          },
        ],
        titleRows: [
          {
            'CAT_ID': 'cat_bank',
            'TITLE_ID': 't_sbi',
            'TITLE_NAME': 'Sbi',
            'OPENED_COUNT': '1',
          },
        ],
        descriptionRows: [
          {
            'CAT_ID': 'cat_bank',
            'SUB_ID': 's_acc',
            'SUB_NAME': 'Account Number',
            'SUB_FIELD_TYPE': '0',
            'TITLE_ID': 't_sbi',
            'TITLE_NAME': 'Sbi',
            'VALUE_ID': 'v_1',
            'VALUE': EncryptionHelper.encryptText('9876543210'),
          },
          {
            'CAT_ID': 'cat_bank',
            'SUB_ID': 's_pin',
            'SUB_NAME': 'PIN',
            'SUB_FIELD_TYPE': '2',
            'TITLE_ID': 't_sbi',
            'TITLE_NAME': 'Sbi',
            'VALUE_ID': 'v_2',
            'VALUE': EncryptionHelper.encryptText('8888'),
          },
        ],
      );

      Get.put<AdService>(_SilentAdService());
      Get.put(
        DescriptionScreenController(
          appDataBase: db,
          initialArgs: {
            'titleId': 't_sbi',
            'titleName': 'Sbi',
            'catId': 'cat_bank',
            'catName': 'Bank Accounts',
            'isEditMode': false,
          },
        ),
      );

      await tester.pumpWidget(GetMaterialApp(home: DescriptionScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(
        find.byKey(const Key('description_copy_details_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('description_share_summary_button')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('description_copy_details_button')));
      await tester.pump();

      expect(lastClipboardText, contains('Bank Accounts — Sbi'));
      expect(lastClipboardText, contains('Account Number: 9876543210'));
      expect(lastClipboardText, isNot(contains('8888')));

      await tester
          .tap(find.byKey(const Key('description_share_summary_button')));
      await tester.pump();

      expect(sharedSubject, 'Sbi');
      expect(sharedText, contains('Account Number: 9876543210'));
      expect(sharedText, isNot(contains('8888')));

      await tester.pump(const Duration(seconds: 16));
      SingletonTimer().stopTimer();
    });

    testWidgets(
        'QuickDocumentsSheet supports 1-tap Copy & Share for Quick IDs',
        (WidgetTester tester) async {
      String? sharedText;
      VaultShareHelper.shareOverrideForTesting = (text, {subject}) async {
        sharedText = text;
      };

      final doc = TitleModel(
        catId: 'cat_passport',
        titleId: 't_pass',
        titleName: 'Indian Passport',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  QuickDocumentsSheet.show(
                    context,
                    documents: [doc],
                    categoryNameFor: (_) => 'Passport',
                    onSelectDocument: (_) {},
                    fieldsForDocument: (_) => const [
                      ShareFieldEntry(
                        label: 'Number',
                        value: 'Z1234567',
                        subFieldType: '4',
                      ),
                    ],
                  );
                },
                child: const Text('Open Quick IDs'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Quick IDs'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('quick_doc_share_t_pass')));
      await tester.pump();
      expect(sharedText, 'Passport — Indian Passport\nNumber: Z1234567');

      await tester.tap(find.byKey(const Key('quick_doc_copy_t_pass')));
      await tester.pumpAndSettle();
      expect(lastClipboardText, 'Passport — Indian Passport\nNumber: Z1234567');
      await tester.pump(const Duration(seconds: 16));
      SingletonTimer().stopTimer();
    });
  });

  group('Live 2FA Codes, Shortcuts & Autofill UI', () {
    test('extractTotpItems identifies valid TOTP secrets across vault records',
        () {
      final items = VaultInsightsService.extractTotpItems(
        titles: [
          TitleModel(catId: 'cat_web', titleId: 't_git', titleName: 'GitHub'),
        ],
        descriptions: [
          DescriptionModel.fromMap({
            'CAT_ID': 'cat_web',
            'SUB_ID': 'sub_totp',
            'SUB_NAME': '2FA Key',
            'SUB_FIELD_TYPE': '11',
            'TITLE_ID': 't_git',
            'TITLE_NAME': 'GitHub',
            'VALUE_ID': 'v_totp',
            'VALUE': EncryptionHelper.encryptText('JBSWY3DPEHPK3PXP'),
          }),
        ],
      );

      expect(items.length, 1);
      expect(items.first.titleName, 'GitHub');
      expect(TotpHelper.generateTotp(items.first.secret)?.length, 6);
    });

    testWidgets(
        'HomeScreen displays Live 2FA strip with 1-tap OTP copy and handles queued app shortcut',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(420, 1100);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      const secret = 'JBSWY3DPEHPK3PXP';
      final expectedOtp = TotpHelper.generateTotp(secret)!;
      final expectedFormatted = TotpHelper.formatCode(expectedOtp);

      final db = _FakeRetentionDb(
        catRows: [
          {
            'CAT_ID': 'cat_web',
            'CAT_NAME': 'Web Logins',
            'CAT_IMG': 'i7',
            'OPENED_COUNT': '1',
          },
        ],
        titleRows: [
          {
            'CAT_ID': 'cat_web',
            'TITLE_ID': 't_git',
            'TITLE_NAME': 'GitHub',
            'OPENED_COUNT': '2',
          },
        ],
        descriptionRows: [
          {
            'CAT_ID': 'cat_web',
            'SUB_ID': 'sub_totp',
            'SUB_NAME': '2FA Key',
            'SUB_FIELD_TYPE': '11',
            'TITLE_ID': 't_git',
            'TITLE_NAME': 'GitHub',
            'VALUE_ID': 'v_totp',
            'VALUE': EncryptionHelper.encryptText(secret),
          },
        ],
      );

      Get.put<AdService>(_SilentAdService());
      Get.put(HomeScreenController(appDataBase: db));

      await tester.pumpWidget(const GetMaterialApp(home: HomeScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('LIVE 2FA CODES'), findsOneWidget);
      expect(find.text(expectedFormatted), findsOneWidget);

      await tester.tap(find.byKey(const Key('home_live_2fa_card_t_git_0')));
      await tester.pump();
      expect(lastClipboardText, expectedOtp);

      // Trigger app shortcut for Password Generator while on HomeScreen
      ShortcutService.instance.queueAction(ShortcutAction.passwordGen);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Password Generator'), findsOneWidget);

      // Dismiss modal and open Live 2FA Sheet via shortcut
      Navigator.of(tester.element(find.text('Password Generator'))).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      ShortcutService.instance.queueAction(ShortcutAction.live2fa);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(LiveTotpSheet), findsOneWidget);

      await tester.ensureVisible(
          find.byKey(const Key('live_2fa_sheet_item_t_git_0')));
      await tester.tap(find.byKey(const Key('live_2fa_sheet_item_t_git_0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(seconds: 16));
      expect(find.byType(LiveTotpSheet), findsNothing);
      SingletonTimer().stopTimer();
    });

    testWidgets('Settingscreen renders Autofill in Chrome & Apps row cleanly',
        (WidgetTester tester) async {
      Get.put<AdService>(_SilentAdService());

      await tester.pumpWidget(GetMaterialApp(home: Settingscreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      expect(find.byKey(const Key('autofill_service_setting')), findsOneWidget);
      expect(find.text('Autofill in Chrome & Apps'), findsOneWidget);
      expect(tester.takeException(), isNull);
      SingletonTimer().stopTimer();
    });
  });
}
