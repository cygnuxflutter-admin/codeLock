import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_subcat.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/record_detail/description_screen.dart';
import 'package:code_lock/app/modules/record_detail/description_screen_controller.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/assistant/assistant_agreement.dart';
import 'package:code_lock/app/modules/assistant/vault_assistant_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/assistant/assistant_command.dart';
import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/data/services/assistant/assistant_settings.dart';
import 'package:code_lock/app/data/services/assistant/record_reader.dart';
import 'package:code_lock/app/data/services/assistant/secret_words.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps one vault in memory, with values stored as the app stores them.
class _Db implements AppDataBase {
  final titles = <Map<String, dynamic>>[];
  final values = <Map<String, dynamic>>[];

  void add(String id, String name, Map<String, List<String>> fields) {
    titles.add({
      'CAT_ID': '3',
      'TITLE_ID': id,
      'TITLE_NAME': name,
      'OPENED_COUNT': '0',
    });
    fields.forEach((field, typeAndValue) => values.add({
          'CAT_ID': '3',
          'SUB_ID': '$id-$field',
          'SUB_NAME': field,
          'SUB_FIELD_TYPE': typeAndValue[0],
          'TITLE_ID': id,
          'TITLE_NAME': name,
          'VALUE_ID': '$id-$field',
          'VALUE': EncryptionHelper.encryptText(typeAndValue[1]),
        }));
  }

  String? valueOf(String id) => EncryptionHelper.decryptText(
      values.firstWhere((row) => row['VALUE_ID'] == id)['VALUE'] as String);

  @override
  Future<List<Map<String, dynamic>>> query(String table) async => [
        for (final row in table == Tables.titles
            ? titles
            : table == Tables.descriptions
                ? values
                : const <Map<String, dynamic>>[])
          Map<String, dynamic>.from(row),
      ];

  @override
  Future<void> updateRecord(String titleId, Map<String, dynamic>? title,
      List<Map<String, dynamic>> descriptions) async {
    for (final row in descriptions) {
      values
          .firstWhere((old) => old['VALUE_ID'] == row['VALUE_ID'])
          .addAll(row);
    }
    if (title != null) {
      titles.firstWhere((old) => old['TITLE_ID'] == titleId).addAll(title);
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

AssistantLanguage _language(String code) =>
    AssistantLanguage.all.firstWhere((language) => language.code == code);

SettingRequest? _parse(String question, [String code = 'en']) =>
    SettingRequest.parse(question, _language(code));

String _shown(SettingRequest? request) => request == null
    ? 'nothing'
    : '${request.setting.name} ${request.value ?? (request.isUnclear ? '?' : 'about')}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({SharedKey.assistantAllowed: true});
    await LocalData.init();
    await ThemeController.instance.resetToDefault();
    Get.testMode = true;
  });

  tearDown(() {
    SingletonTimer().stopTimer();
    Get.reset();
  });

  test('settings by command, and only when it is clear', () {
    const expected = {
      'dark mode': 'theme dark',
      'Turn on dark mode': 'theme dark',
      'turn off dark mode': 'theme light',
      'make the app light': 'theme light',
      'not dark': 'theme ?',
      "don't turn on dark mode": 'theme ?',
      'dark or light theme': 'theme ?',
      'change theme': 'theme ?',
      'change the color to blue': 'color 6',
      'make text bigger': 'textSize bigger',
      'smaller text': 'textSize smaller',
      'turn off auto lock': 'autoLock off',
      "don't turn off auto lock": 'autoLock ?',
      'do not turn off auto lock': 'autoLock ?',
      'never turn off auto lock': 'autoLock ?',
      'auto lock 30 seconds': 'autoLock 30',
      'auto lock 5 minutes': 'autoLock ?',
      'auto lock 500 seconds': 'autoLock ?',
      'clear clipboard after 15 seconds': 'clipboard 15',
      'turn off screenshots': 'screenSecurity on',
      'allow screenshots': 'screenSecurity off',
      'block screenshots': 'screenSecurity on',
      'turn on screen security': 'screenSecurity on',
      'turn off screen security': 'screenSecurity off',
      'turn off fingerprint': 'fingerprint off',
      'what is auto lock': 'autoLock about',
      'change passcode': 'passcode ?',
      'change language': 'language ?',
      'turn on dark mode and turn off auto lock': 'nothing',
      'how safe is my vault': 'nothing',
      'netflix': 'nothing',
      'weak passwords': 'nothing',
      'i forgot my passcode': 'nothing',
    };
    final found = {
      for (final question in expected.keys) question: _shown(_parse(question)),
    };
    expect(found, expected);
  });

  test('the language of a command is the one it is typed in', () {
    const expected = {
      'Turn on dark mode': 'en',
      'turn on auto lock': 'en',
      'dark mode': 'en',
      'Change Netflix password': 'en',
      'theme badlavo karvo chhe': 'gu-Latn',
      'ડાર્ક મોડ ચાલુ કરો': 'gu',
      'activar modo oscuro': 'es',
      'karanlık modu aç': 'tr',
    };
    expect({
      for (final asked in expected.keys)
        asked: AssistantLanguage.of(asked, current: AssistantLanguage.english)
            .code,
    }, expected);
  });

  test('commands in other languages', () {
    const expected = {
      ['gu', 'ડાર્ક મોડ ચાલુ કરો']: 'theme dark',
      ['gu', 'ડાર્ક મોડ બંધ કરો']: 'theme light',
      ['gu-Latn', 'dark mode chalu karo']: 'theme dark',
      ['gu-Latn', 'auto lock bandh karo']: 'autoLock off',
      ['gu-Latn', 'auto lock bandh na karo']: 'autoLock ?',
      ['gu-Latn', 'auto lock bandh nai karo']: 'autoLock ?',
      ['hi-Latn', 'auto lock band nai karo']: 'autoLock ?',
      ['vi', 'Két của tôi an toàn đến đâu?']: 'nothing',
      ['vi', 'bật chế độ tối']: 'theme dark',
      ['hi', 'ऑटो लॉक बंद करो']: 'autoLock off',
      ['hi', 'ऑटो लॉक बंद मत करो']: 'autoLock ?',
      ['hi-Latn', 'auto lock band mat karo']: 'autoLock ?',
      ['es', 'activar modo oscuro']: 'theme dark',
      ['es', 'no desactivar el bloqueo automático']: 'autoLock ?',
      ['de', 'dunkelmodus nicht einschalten']: 'theme ?',
      ['fr', "n'active pas le mode sombre"]: 'theme ?',
      ['ja', 'ダークモードをオンにして']: 'theme dark',
      ['zh', '打开深色模式']: 'theme dark',
      ['zh', '不要打开深色模式']: 'theme ?',
      ['tr', 'karanlık modu aç']: 'theme dark',
      ['tr', 'otomatik kilidi kapatma']: 'autoLock about',
      ['ru', 'не выключай автоблокировку']: 'autoLock about',
      ['ar', 'لا توقف القفل التلقائي']: 'autoLock about',
    };
    final found = {
      for (final asked in expected.keys)
        asked: _shown(_parse(asked[1], asked[0])),
    };
    expect(found, expected);
  });

  /// Every listed word of every language, in both word orders.
  test('"not" never changes a setting in any language', () {
    final wrong = <String>[];
    final silent = <String>[];
    for (final language in AssistantLanguage.all) {
      final not = language.commandWords(AssistantWord.negation);
      final off = language.commandWords(AssistantWord.turnOff);
      final on = language.commandWords(AssistantWord.turnOn);
      final dark = language.commandWords(AssistantWord.dark);
      final lock = language.commandWords(AssistantWord.autoLock);
      final gap = language.isUnspaced ? '' : ' ';
      for (final no in not) {
        for (final action in [...off, ...on]) {
          for (final thing in [...lock, ...dark]) {
            for (final words in [
              [no, action, thing],
              [thing, no, action],
              [thing, action, no],
            ]) {
              final text = words.join(gap);
              final value = SettingRequest.parse(text, language)?.value;
              if (value != null) wrong.add('${language.code}: $text = $value');
            }
          }
        }
      }
      if (_shown(SettingRequest.parse(
              [dark.first, on.first].join(gap), language)) !=
          'theme dark') silent.add('${language.code} dark');
      if (_shown(SettingRequest.parse(
              [lock.first, off.first].join(gap), language)) !=
          'autoLock off') silent.add('${language.code} lock');
    }
    expect(wrong.take(20), isEmpty, reason: '${wrong.length}');
    expect(silent, isEmpty);
  });

  test('a protection that gets weaker is known as such', () {
    bool isWeaker(AppSetting setting, String from, String to) =>
        AssistantSettings.isWeaker(setting, from, to);
    expect(isWeaker(AppSetting.autoLock, '30', 'off'), isTrue);
    expect(isWeaker(AppSetting.autoLock, '30', '60'), isTrue);
    expect(isWeaker(AppSetting.autoLock, 'off', '60'), isFalse);
    expect(isWeaker(AppSetting.autoLock, '60', '30'), isFalse);
    expect(isWeaker(AppSetting.clipboard, '15', '60'), isTrue);
    expect(isWeaker(AppSetting.clipboard, '60', '15'), isFalse);
    expect(isWeaker(AppSetting.screenSecurity, 'on', 'off'), isTrue);
    expect(isWeaker(AppSetting.screenSecurity, 'off', 'on'), isFalse);
    expect(isWeaker(AppSetting.fingerprint, 'on', 'off'), isTrue);
    expect(isWeaker(AppSetting.theme, 'dark', 'light'), isFalse);
  });

  test('changes to a record', () {
    final fields = [
      SubCat(subName: 'User Name', subFieldType: '1'),
      SubCat(subName: 'Password', subFieldType: '2'),
      SubCat(subName: 'Phone Number', subFieldType: '4'),
    ];
    String read(String question, [String code = 'en']) {
      final request = RecordRequest.parseChange(question, _language(code));
      if (request == null) return 'nothing';
      final values =
          RecordReader(request.lines, secrets: request.secrets, isChange: true)
              .valuesFor(fields);
      return [
        request.title,
        for (final value in values.entries)
          '${fields[value.key].subName}=${value.value}',
        if (request.isSecretUnclear) 'unclear',
      ].join('|');
    }

    const expected = {
      'Change Netflix password to Tiger42x': 'Netflix|Password=Tiger42x',
      'change password of Netflix to Tiger42x': 'Netflix|Password=Tiger42x',
      'Change the username of Netflix to asha': 'Netflix|User Name=asha',
      'update Netflix, username asha, password Tiger42x':
          'Netflix|Password=Tiger42x|User Name=asha',
      'change Netflix phone number to 9000000001':
          'Netflix|Phone Number=9000000001',
      'change Netflix password': 'Netflix',
      'edit Netflix': 'Netflix',
    };
    expect({for (final question in expected.keys) question: read(question)},
        expected);
    // A "to" of another language is never taken for a part of the password.
    const others = {
      'gu': ['Netflix નો પાસવર્ડ બદલો: Tiger42x', 'Netflix|Password=Tiger42x'],
      'gu-Latn': ['netflix no password Tiger42x thi badlo', 'netflix|unclear'],
      'es': ['cambia la contraseña de Netflix a Tiger42x', '|unclear'],
      'de': ['ändere das Netflix Passwort zu Tiger42x', 'Netflix|unclear'],
      'ja': ['Netflixのパスワードを変更', 'Netflix'],
      'zh': ['修改Netflix密码 Tiger42x', 'Netflix|Password=Tiger42x'],
    };
    others.forEach((code, asked) =>
        expect(read(asked[0], code), asked[1], reason: asked[0]));
  });

  Future<_Db> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final db = _Db()
      ..add('t1', 'Netflix', {
        'User Name': ['1', 'asha'],
        'Password': ['2', 'OldPass77'],
      })
      ..add('t2', 'Gmail Work', {
        'Password': ['2', 'Work5511'],
      })
      ..add('t3', 'Gmail Personal', {
        'Password': ['2', 'Home5511'],
      });
    final vault = HomeScreenController(appDataBase: db);
    Get.put<HomeScreenController>(vault);
    await tester.pumpWidget(GetMaterialApp(
      home: VaultAssistantScreen(appDataBase: db),
      getPages: [
        GetPage(
          name: AppRoutes.DescriptionScreen,
          page: () {
            Get.put(DescriptionScreenController(appDataBase: db));
            return DescriptionScreen();
          },
        ),
        // Stands in for the lock: closing it means the passcode was not given.
        GetPage(
          name: AppRoutes.MasterPassword,
          page: () => Scaffold(
            body: Column(children: [
              TextButton(
                  onPressed: () => Get.back(result: true),
                  child: const Text('unlock')),
              TextButton(
                  onPressed: () => Get.back(), child: const Text('leave')),
            ]),
          ),
        ),
      ],
    ));
    await tester.pump(const Duration(milliseconds: 50));
    vault.titles = [for (final row in db.titles) TitleModel.fromMap(row)];
    vault.descriptions = [
      for (final row in db.values) DescriptionModel.fromMap(row),
    ];
    return db;
  }

  Future<void> ask(WidgetTester tester, String question) async {
    await tester.enterText(find.byKey(const Key('assistant_input')), question);
    await tester.tap(find.byKey(const Key('assistant_send')));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('nothing works before the user allows it', (tester) async {
    await LocalData.setFlag(SharedKey.assistantAllowed, false);
    await open(tester);
    expect(find.byKey(const Key('assistant_input')), findsNothing);
    await tap(tester, find.byKey(const Key('assistant_allow')));
    expect(AssistantAgreement.isAllowed, isTrue);
    expect(find.byKey(const Key('assistant_input')), findsOneWidget);
    SingletonTimer().stopTimer();
  });

  testWidgets('the theme changes on a tap and comes back with Undo',
      (tester) async {
    await open(tester);
    final theme = ThemeController.instance.themeMode;
    await ThemeController.instance.setThemeMode(AppThemeModeOption.light);
    await ask(tester, 'Turn on dark mode');
    expect(theme.value, AppThemeModeOption.light);
    await tap(tester, find.byKey(const Key('change_setting')));
    expect(theme.value, AppThemeModeOption.dark);
    await tap(tester, find.text('Undo'));
    expect(theme.value, AppThemeModeOption.light);
    SingletonTimer().stopTimer();
  });

  testWidgets('a weaker lock needs the passcode, also through Undo',
      (tester) async {
    await open(tester);
    await LocalData.setIsAutoLockEnabled(true);
    await LocalData.setIsSec(30);
    await ask(tester, 'turn off auto lock');
    await tap(tester, find.byKey(const Key('change_setting')));
    await tap(tester, find.text('leave'));
    expect(LocalData.getIsAutoLockEnabled, isTrue);
    await tap(tester, find.byKey(const Key('change_setting')));
    await tap(tester, find.text('unlock'));
    expect(LocalData.getIsAutoLockEnabled, isFalse);

    await ask(tester, 'turn on auto lock');
    await tap(tester, find.byKey(const Key('change_setting')));
    expect(LocalData.getIsAutoLockEnabled, isTrue);
    await tap(tester, find.text('Undo').last);
    await tap(tester, find.text('leave'));
    expect(LocalData.getIsAutoLockEnabled, isTrue);
    SingletonTimer().stopTimer();
  });

  testWidgets('a record changes only after Save, and Undo brings it back',
      (tester) async {
    final db = await open(tester);
    await ask(tester, 'Change Netflix password to Tiger42x');
    expect(find.textContaining('Tiger42x'), findsNothing);
    expect(find.textContaining('OldPass77'), findsNothing);
    await tap(tester, find.byKey(const Key('check_edit_0')));
    expect(find.textContaining('Filled from your message'), findsOneWidget);
    expect(db.valueOf('t1-Password'), 'OldPass77');
    await tap(tester, find.byKey(const Key('description_save_edits_button')));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    expect(db.valueOf('t1-Password'), 'Tiger42x');
    expect(db.valueOf('t1-User Name'), 'asha');
    await tap(tester, find.byKey(const Key('undo_0')));
    expect(db.valueOf('t1-Password'), 'OldPass77');
    SingletonTimer().stopTimer();
  });

  testWidgets('Undo leaves a record alone that changed again', (tester) async {
    final db = await open(tester);
    await ask(tester, 'Change Netflix username to ravi');
    await tap(tester, find.byKey(const Key('check_edit_0')));
    await tap(tester, find.byKey(const Key('description_save_edits_button')));
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
    db.values.first['VALUE'] = EncryptionHelper.encryptText('meena');
    await tap(tester, find.byKey(const Key('undo_0')));
    expect(db.valueOf('t1-User Name'), 'meena');
    SingletonTimer().stopTimer();
  });

  testWidgets('an unclear name asks which record', (tester) async {
    await open(tester);
    for (final question in [
      'Change Gmail password to Tiger42x',
      'Change Netflx password to Tiger42x',
    ]) {
      await ask(tester, question);
      expect(find.text('Check and save'), findsNothing, reason: question);
    }
    await tap(tester, find.textContaining('Gmail Work').last);
    expect(find.text('Check and save'), findsOneWidget);
    expect(find.textContaining('Tiger42x'), findsNothing);
    SingletonTimer().stopTimer();
  });

  testWidgets('delete and "not" change nothing', (tester) async {
    final db = await open(tester);
    final before = '${db.titles}${db.values}';
    for (final question in [
      'delete Netflix',
      'delete all records',
      "don't change Netflix password",
      "don't turn off auto lock",
    ]) {
      await ask(tester, question);
      expect(find.byKey(const Key('change_setting')), findsNothing,
          reason: question);
      expect(find.text('Check and save'), findsNothing, reason: question);
    }
    expect('${db.titles}${db.values}', before);
    SingletonTimer().stopTimer();
  });

  test('of two password fields the named one is changed', () {
    final fields = [
      SubCat(subName: 'Password', subFieldType: '2'),
      SubCat(subName: 'SMTP Password', subFieldType: '2'),
    ];
    Map<int, String> read(String question) {
      final request =
          RecordRequest.parseChange(question, AssistantLanguage.english)!;
      return RecordReader(request.lines,
              secrets: request.secrets,
              isChange: true,
              typedName: request.title)
          .valuesFor(fields);
    }

    expect(read('change Gmail SMTP Password to Tiger42x'), {1: 'Tiger42x'});
    expect(read('change Gmail password to Tiger42x'), {0: 'Tiger42x'});
  });

  test('its own questions are no command in any language', () {
    for (final language in AssistantLanguage.all) {
      for (final text in [
        AssistantText.askHealth,
        AssistantText.askWeak,
        AssistantText.askReused,
        AssistantText.askExpiring,
      ]) {
        final question = language.text(text);
        expect(SettingRequest.parse(question, language), isNull,
            reason: '${language.code}: $question');
      }
    }
  });

  test('the Tamil word for password stands on its own', () {
    final request =
        RecordRequest.parse('Netflix சேர், கடவுச்சொல் tiger', _language('ta'))!;
    expect(request.title, 'Netflix');
    expect(request.secrets, {SecretKind.password: 'tiger'});
  });

  test('a typed secret is never part of the record name', () {
    for (final question in [
      'change Netflix password to Tiger4821',
      'change Netflix to Tiger4821',
      'update SBI mpin 4821',
    ]) {
      final request =
          RecordRequest.parseChange(question, AssistantLanguage.english)!;
      expect(SecretWords.hideLoose(request.title), isNot(contains('4821')),
          reason: question);
    }
  });
}
