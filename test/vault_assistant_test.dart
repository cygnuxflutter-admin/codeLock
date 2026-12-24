import 'dart:io';

import 'package:code_lock/models/get_database/get_catmain.dart';
import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/services/record_drafter.dart';
import 'package:code_lock/services/secret_words.dart';
import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/get_page.dart';
import 'package:code_lock/models/get_database/get_description.dart';
import 'package:code_lock/models/get_database/get_titles.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart';
import 'package:code_lock/modules/policy/policy_screen.dart';
import 'package:code_lock/modules/vault_assistant/vault_assistant_screen.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/vault_assistant_service.dart';
import 'package:code_lock/widget/home_quick_actions.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _EmptyDb implements AppDataBase {
  @override
  Future<List<Map<String, dynamic>>> query(String table) async => [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

TitleModel _title(String id, String name, {int opened = 0}) =>
    TitleModel.fromMap({
      'CAT_ID': 'c1',
      'TITLE_ID': id,
      'TITLE_NAME': name,
      'OPENED_COUNT': '$opened',
    });

DescriptionModel _field(String titleId, String name, String value,
        {String type = '1'}) =>
    DescriptionModel(
      catId: 'c1',
      subId: '$titleId-$name',
      subName: name,
      subFieldType: type,
      titleId: titleId,
      value: TextEditingController(text: value),
    );

final _titles = [
  _title('t1', 'Facebook', opened: 3),
  _title('t2', 'Gmail Work'),
  _title('t3', 'Gmail Personal'),
  _title('t4', 'SBI Bank'),
];

final _descriptions = [
  _field('t1', 'User Name', 'asha@example.com'),
  _field('t1', 'Password', '12345', type: '2'),
  _field('t1', '2FA Secret', 'JBSWY3DPEHPK3PXP', type: '11'),
  _field('t2', 'Password', 'Tr!ckyHorse-92-Lamp', type: '2'),
  _field('t3', 'Password', 'Tr!ckyHorse-92-Lamp', type: '2'),
  _field('t4', 'PIN', '9182', type: '2'),
  _field('t4', 'Account Number', '30211458890', type: '0'),
];

VaultAssistantService _service() => VaultAssistantService(
      titles: _titles,
      descriptions: _descriptions,
      insights: VaultInsightsService.buildSummary(
        titles: _titles,
        descriptions: _descriptions,
      ),
      categoryNameFor: (_) => 'Web Logins',
    );

List<String?> _names(AssistantReply reply) =>
    reply.records.map((r) => r.title.titleName).toList();

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({SharedKey.assistantAllowed: true});
    await LocalData.init();
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    await Get.deleteAll(force: true);
  });

  group('finding a record', () {
    test('by name, inside a sentence, in English and Gujarati', () {
      for (final question in [
        'facebook',
        'What is my Facebook password?',
        'mane facebook no password joiye chhe',
        'facebok',
        'મારો Facebook પાસવર્ડ',
      ]) {
        expect(_names(_service().answer(question)), ['Facebook'],
            reason: question);
      }
    });

    test('lists every match when the name is not specific', () {
      expect(_names(_service().answer('gmail password')),
          unorderedEquals(['Gmail Work', 'Gmail Personal']));
      expect(_names(_service().answer('gmail work')), ['Gmail Work']);
    });

    test('hides sensitive values and never lists a 2FA secret', () {
      final facebook = _service().answer('facebook').records.single.fields;
      expect(facebook.map((f) => f.name), ['User Name', 'Password']);
      expect(facebook.map((f) => f.isSensitive), [false, true]);

      final bank = _service().answer('sbi').records.single.fields;
      expect(bank.every((f) => f.isSensitive), isTrue);
    });

    test('says so when nothing matches', () {
      final reply = _service().answer('netflix password');
      expect(reply.records, isEmpty);
      expect(reply.text, contains('could not find'));
      expect(reply.text, contains('netflix'));
    });

    test('never writes a saved value into the reply text', () {
      for (final question in ['facebook', 'weak passwords', 'reused', 'safe']) {
        final text = _service().answer(question).text;
        for (final d in _descriptions) {
          expect(text, isNot(contains(d.value!.text)), reason: question);
        }
      }
    });
  });

  group('what the chat shows of a question', () {
    String shown(String question) => _service().shown(question);

    test('hides what can be a password or code', () {
      expect(shown('update Netflix password Tiger 42'),
          'update Netflix password ••••');
      expect(shown('set SBI mpin 4821 please'), 'set SBI mpin ••••');
      expect(shown('password=Tiger42'), isNot(contains('Tiger')));
      expect(shown('Tiger#42 is my password'), '•••• is my password');
    });

    test('keeps ordinary questions readable', () {
      for (final question in [
        'show my weak passwords',
        'How do I make a strong password?',
        'I forgot my passcode',
        'where is Netflix',
      ]) {
        expect(shown(question), question);
      }
    });
  });

  group('security questions', () {
    test('weak and reused lists hold the right records', () {
      expect(_names(_service().answer('show my weak passwords')), ['Facebook']);
      expect(_names(_service().answer('which passwords are reused')),
          unorderedEquals(['Gmail Work', 'Gmail Personal']));
    });

    test('typed questions reach the right topic', () {
      final service = _service();
      String topicText(AssistantTopic t) => service.answerTopic(t).text;
      final expected = {
        'mara password secure chhe?': AssistantTopic.health,
        'is my backup ok': AssistantTopic.backup,
        'how do i make a strong password': AssistantTopic.strongPassword,
        'does it work without internet': AssistantTopic.privacy,
        'I forgot my passcode': AssistantTopic.forgotPasscode,
        'how many passwords do I have': AssistantTopic.count,
        'help': AssistantTopic.help,
        'password': AssistantTopic.findRecord,
      };
      expected.forEach((question, topic) {
        expect(service.answer(question).text, topicText(topic),
            reason: question);
      });
    });

    test('suggestions fit the vault', () {
      final labels = _service().suggestions().map((s) => s.label);
      expect(labels, contains('Find Facebook'));
      expect(labels.any((l) => l.startsWith('Show weak passwords')), isTrue);

      final empty = VaultAssistantService(
        titles: const [],
        descriptions: const [],
        insights: VaultInsightsService.buildSummary(
            titles: const [], descriptions: const []),
        categoryNameFor: (_) => '',
      );
      expect(empty.suggestions().any((s) => s.label.contains('weak')), isFalse);
      expect(empty.answer('facebook').records, isEmpty);
    });
  });

  test('assistant has no network, storage, analytics, ad or logging code', () {
    for (final path in [
      'lib/services/vault_assistant_service.dart',
      'lib/modules/vault_assistant/vault_assistant_screen.dart',
      'lib/modules/info_add_value_screen/prefill_note.dart',
      'lib/services/record_reader.dart',
      'lib/services/record_drafter.dart',
      'lib/services/secret_words.dart',
      'lib/services/assistant_language.dart',
      'lib/services/assistant_talk.dart',
      'lib/services/assistant_talk_texts.dart',
      'lib/services/folded_text.dart',
      'lib/services/plain_text.dart',
      'lib/services/name_sound.dart',
    ]) {
      final source = File(path).readAsStringSync();
      for (final banned in [
        'http',
        'analytics',
        'Analytics',
        'SharedPref',
        'shared_pref',
        'LocalData',
        'print(',
        'Logger',
        'NativeAd',
        'BannerAd',
        'AdService',
      ]) {
        expect(source, isNot(contains(banned)), reason: '$path: $banned');
      }
    }
  });

  testWidgets('asking for a record shows it hidden until the eye is tapped',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final vault = HomeScreenController(appDataBase: _EmptyDb());
    Get.put<HomeScreenController>(vault);
    await tester.pumpWidget(const GetMaterialApp(home: VaultAssistantScreen()));
    await tester.pump(const Duration(milliseconds: 50));
    vault.titles = _titles;
    vault.descriptions = _descriptions;

    expect(find.text('How safe is my vault?'), findsOneWidget);

    await tester.enterText(
        find.byKey(const Key('assistant_input')), 'facebook password');
    await tester.tap(find.byKey(const Key('assistant_send')));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('12345'), findsNothing);
    await tester.ensureVisible(find.byTooltip('Show Password'));
    await tester.tap(find.byTooltip('Show Password'));
    await tester.pump();
    expect(find.text('12345'), findsOneWidget);

    // Leaving the app hides it again.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('12345'), findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    SingletonTimer().stopTimer();
  });

  testWidgets('adding a record waits for the user and hides the password',
      (tester) async {
    final vault = HomeScreenController(appDataBase: _EmptyDb());
    Get.put<HomeScreenController>(vault);
    Object? opened;
    await tester.pumpWidget(GetMaterialApp(
      home: VaultAssistantScreen(appDataBase: _EmptyDb()),
      getPages: [
        GetPage(
          name: AppRoutes.Infoaddvalue,
          page: () {
            opened = Get.arguments;
            return const Scaffold();
          },
        ),
      ],
    ));
    await tester.pump(const Duration(milliseconds: 50));
    vault.catMainTable = [CatMainModel(catId: '3', catName: 'Web Logins')];

    Future<void> request() async {
      await tester.enterText(find.byKey(const Key('assistant_input')),
          'Add Netflix, username asha, password Tiger42x');
      await tester.tap(find.byKey(const Key('assistant_send')));
      await tester.pumpAndSettle();
    }

    await request();
    expect(find.text('Add Netflix'), findsOneWidget);
    expect(find.textContaining('Tiger42x'), findsNothing);
    expect(opened, isNull);

    // The lock came up: the unsaved values are gone.
    MasterPassword.timesShown.value++;
    await tester.pump();
    expect(find.text('Check and save'), findsNothing);
    expect(find.textContaining('Not saved.'), findsOneWidget);

    await request();
    await tester.ensureVisible(find.text('Check and save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Check and save'));
    await tester.pumpAndSettle();
    final prefill = (opened! as Map)['prefill'] as RecordPrefill;
    expect((opened! as Map)['catId'], '3');
    expect(prefill.title, 'Netflix');
    expect(prefill.lines, ['username: asha']);
    expect(prefill.secrets, {SecretKind.password: 'Tiger42x'});
    // The next test opens the same screen, and Get remembers where it is.
    Get.back();
    await tester.pumpAndSettle();
    SingletonTimer().stopTimer();
  });

  testWidgets('asking how to add a bank account opens its empty form',
      (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final vault = HomeScreenController(appDataBase: _EmptyDb());
    Get.put<HomeScreenController>(vault);
    Object? opened;
    await tester.pumpWidget(GetMaterialApp(
      home: VaultAssistantScreen(appDataBase: _EmptyDb()),
      getPages: [
        GetPage(
          name: AppRoutes.Infoaddvalue,
          page: () {
            opened = Get.arguments;
            return const Scaffold();
          },
        ),
      ],
    ));
    await tester.pump(const Duration(milliseconds: 50));
    vault.catMainTable = [CatMainModel(catId: '7', catName: 'Bank Accounts')];

    Future<void> ask(String question) async {
      await tester.enterText(
          find.byKey(const Key('assistant_input')), question);
      await tester.tap(find.byKey(const Key('assistant_send')));
      await tester.pumpAndSettle();
    }

    // Not understood: an example can be tapped instead.
    await ask('give me your id and password save ....');
    expect(find.textContaining('could not find'), findsNothing);
    final example = find.widgetWithText(
        ActionChip, 'How do I add a bank account?');
    await tester.ensureVisible(example);
    await tester.pumpAndSettle();
    await tester.tap(example);
    await tester.pumpAndSettle();
    expect(find.textContaining('Tap + at the top of Home'), findsOneWidget);

    // Nothing was typed that a lock would have to clear.
    MasterPassword.timesShown.value++;
    await tester.pump();
    expect(find.textContaining('Not saved.'), findsNothing);

    await tester.ensureVisible(find.text('Open Bank Accounts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open Bank Accounts'));
    await tester.pumpAndSettle();
    expect((opened! as Map)['catId'], '7');
    expect((opened! as Map).containsKey('prefill'), isFalse);
    Get.back();
    await tester.pumpAndSettle();

    // Explains, and deletes nothing.
    await ask('how to delete a record');
    expect(find.textContaining('nothing is deleted until'), findsOneWidget);
    expect(tester.takeException(), isNull);
    SingletonTimer().stopTimer();
  });

  testWidgets('a secret in a question is not shown in the chat',
      (tester) async {
    Get.put<HomeScreenController>(
        HomeScreenController(appDataBase: _EmptyDb()));
    await tester.pumpWidget(
        GetMaterialApp(home: VaultAssistantScreen(appDataBase: _EmptyDb())));
    await tester.pump(const Duration(milliseconds: 50));
    for (final question in [
      'update Netflix password Tiger4821',
      'Can you add Netflix password Tiger4821',
      'Add SBI mpin 4821',
      'my Netflix pasword: Tiger4821',
      'Tiger4821 is my Netflix password',
      'change SBI પિન 4821',
      'Add Netflix\npassword: Tiger4821',
      'Add Netflix Tiger4821',
      'Netflix Tiger4821',
    ]) {
      await tester.enterText(
          find.byKey(const Key('assistant_input')), question);
      await tester.tap(find.byKey(const Key('assistant_send')));
      await tester.pumpAndSettle();
      expect(find.textContaining('4821'), findsNothing, reason: question);
    }
    SingletonTimer().stopTimer();
  });

  testWidgets('the home card fits large text on a small phone', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      home: MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
        child: Scaffold(
          body: Column(children: [
            HomeAssistantCard(onAsk: (_) {}),
            HomeSafetyCard(onTap: () {}),
          ]),
        ),
      ),
    ));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a question on the home card is answered at once',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Get.put<HomeScreenController>(
        HomeScreenController(appDataBase: _EmptyDb()));
    final asked = <AssistantSuggestion?>[];
    await tester.pumpWidget(GetMaterialApp(
      home: Scaffold(
        body: HomeAssistantCard(onAsk: (question) {
          asked.add(question);
          Get.to(() => const VaultAssistantScreen(),
              arguments: question ?? VaultAssistantScreen.startTyping);
        }),
      ),
    ));
    await tester.tap(find.text('How safe is my vault?'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(asked.single!.topic, AssistantTopic.health);
    expect(find.byType(ActionChip), findsWidgets,
        reason: 'the questions move to the strip once a chat has started');

    Get.back();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vault Assistant'));
    await tester.pumpAndSettle();
    expect(asked.last, isNull);
    expect(
        tester
            .widget<TextField>(find.byKey(const Key('assistant_input')))
            .focusNode!
            .hasFocus,
        isTrue);
    expect(find.byType(ActionChip), findsNothing);
    SingletonTimer().stopTimer();
  });

  testWidgets('policy is shown first, must be accepted and is then remembered',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    Widget app() => GetMaterialApp(
          initialRoute: AppRoutes.LoadingScreen,
          getPages: [
            for (final page in getpages)
              if (page.name == AppRoutes.LoadingScreen ||
                  page.name == AppRoutes.PolicyScreen)
                page,
            GetPage(
              name: AppRoutes.OnboardingScreen,
              page: () => const Scaffold(body: Text('Onboarding')),
            ),
          ],
        );

    await tester.pumpWidget(app());
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PolicyScreen), findsOneWidget);
    expect(PolicyScreen.isAccepted, isFalse);

    await tester.tap(find.byKey(const Key('policy_agree_button')));
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
    expect(PolicyScreen.isAccepted, isTrue);
    expect(find.text('Onboarding'), findsOneWidget);
    expect(find.byType(PolicyScreen), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
