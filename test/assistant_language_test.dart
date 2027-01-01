import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/data/services/assistant/folded_text.dart';
import 'package:code_lock/app/data/services/assistant/name_sound.dart';
import 'package:code_lock/app/data/services/assistant/record_reader.dart';
import 'package:code_lock/app/data/services/assistant/secret_words.dart';
import 'package:code_lock/app/data/services/assistant/vault_assistant_service.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

TitleModel _title(String id, String name) => TitleModel.fromMap({
      'CAT_ID': 'c1',
      'TITLE_ID': id,
      'TITLE_NAME': name,
      'OPENED_COUNT': '0',
    });

final _titles = [
  _title('t1', 'Facebook'),
  _title('t2', 'SBI Bank'),
  _title('t3', 'Phone Pe'),
  _title('t4', '微信'),
  _title('t5', 'મારું ઘર WiFi'),
];

final _descriptions = [
  DescriptionModel(
    catId: 'c1',
    subId: 's1',
    subName: 'Password',
    subFieldType: '2',
    titleId: 't1',
    value: TextEditingController(text: '12345'),
  ),
];

VaultAssistantService _service(AssistantLanguage language) =>
    VaultAssistantService(
      language: language,
      titles: _titles,
      descriptions: _descriptions,
      insights: VaultInsightsService.buildSummary(
          titles: _titles, descriptions: _descriptions),
      categoryNameFor: (_) => 'Web Logins',
    );

AssistantLanguage _language(String code) =>
    AssistantLanguage.all.firstWhere((language) => language.code == code);

/// The language of [question] when nothing was asked before.
AssistantLanguage _of(String question, {String? phone}) => AssistantLanguage.of(
      question,
      current: AssistantLanguage.english,
      names: _service(AssistantLanguage.english).nameWords,
      phone: phone,
    );

List<String?> _found(String question) => _service(_of(question))
    .answer(question)
    .records
    .map((record) => record.title.titleName)
    .toList();

/// "Add Netflix, username asha" as the help text of a language writes it.
String _example(AssistantLanguage language) => RegExp(r'[^"“”„«»「」]*\basha\b')
    .firstMatch(language.text(AssistantText.help))!
    .group(0)!;

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
  });

  /// Checks every language and reports all that fail.
  void forEachLanguage(String name, String? Function(AssistantLanguage) check) {
    test(name, () {
      final problems = [
        for (final language in AssistantLanguage.all)
          if (check(language) != null) '${language.code}: ${check(language)}',
      ];
      expect(problems, isEmpty, reason: problems.join('\n'));
    });
  }

  const questions = {
    AssistantText.askHealth: AssistantTopic.health,
    AssistantText.askWeak: AssistantTopic.weak,
    AssistantText.askReused: AssistantTopic.reused,
    AssistantText.askExpiring: AssistantTopic.expiring,
    AssistantText.askBackup: AssistantTopic.backup,
    AssistantText.askStrong: AssistantTopic.strongPassword,
    AssistantText.askPrivacy: AssistantTopic.privacy,
  };

  test('there are 50 languages with different codes', () {
    expect(AssistantLanguage.all.map((l) => l.code).toSet(), hasLength(50));
  });

  forEachLanguage('every sentence has the same places as in English',
      (language) {
    List<String> places(AssistantLanguage l, AssistantText text) => [
          for (final place in RegExp(r'\{\w+\}').allMatches(l.text(text, {
            for (final key in 'name n k p w d type button fields'.split(' '))
              key: '{$key}',
          })))
            place.group(0)!,
        ]..sort();
    for (final text in AssistantText.values) {
      if ('${places(language, text).toSet()}' !=
          '${places(AssistantLanguage.english, text).toSet()}') {
        return text.name;
      }
      if (language.text(text).trim().isEmpty) return '${text.name} is empty';
    }
    return null;
  });

  for (final question in questions.entries) {
    forEachLanguage('understands ${question.key.name}', (language) {
      final asked = language.text(question.key);
      final detected = _of(asked);
      if (detected != language) return '"$asked" is taken for ${detected.code}';
      final service = _service(language);
      final reply = service.answer(asked).text;
      return reply == service.answerTopic(question.value).text
          ? null
          : '"$asked" gets "$reply"';
    });
  }

  forEachLanguage('finds a record', (language) {
    final asked = language.text(AssistantText.askFind, {'name': 'Facebook'});
    final records = _service(language).answer(asked).records;
    return records.length == 1 && records.single.title.titleName == 'Facebook'
        ? null
        : '"$asked" finds ${records.map((r) => r.title.titleName)}';
  });

  forEachLanguage('reads the example of adding a record', (language) {
    final request = RecordRequest.parse(_example(language), language);
    if (request == null) return '"${_example(language)}" is no request';
    return request.title == 'Netflix' &&
            '${request.lines}' == '[username: asha]'
        ? null
        : '"${_example(language)}" is "${request.title}" ${request.lines}';
  });

  forEachLanguage('takes a password exactly, or not at all', (language) {
    for (final word in language.wordsAbout(AssistantWord.password)) {
      final text = '${_example(language)}, ${word.key} Tiger42x,Y';
      final request = RecordRequest.parse(text, language)!;
      final secret = request.secrets[SecretKind.password];
      if (request.title != 'Netflix' ||
          '${request.lines}' != '[username: asha]' ||
          secret != 'Tiger42x,Y') {
        return '"$text" is "${request.title}" ${request.lines} $secret';
      }
      for (final shown in [
        _service(language).shown('Facebook ${word.key} tiger'),
        _service(language).shown('${word.key}: tiger'),
        _service(language).answer('Zzz ${word.key} tiger').text,
      ]) {
        if (shown.contains('tiger')) return '"$shown" shows the password';
      }
    }
    return null;
  });

  test('a password that ends like the sentence is left for the user', () {
    for (final entry in {
      'de': 'Füge Netflix Passwort hinzu',
      'es': 'Añade Netflix contraseña por favor',
      'hi': 'Netflix का पासवर्ड जोड़ो',
      'gu': 'Netflix નો પાસવર્ડ ઉમેરો',
    }.entries) {
      final request = RecordRequest.parse(entry.value, _language(entry.key))!;
      expect(request.title, 'Netflix', reason: entry.value);
      expect(request.secrets, isEmpty, reason: entry.value);
    }
  });

  test('no secret gets into the name of a record', () {
    for (final entry in {
      'gu': [
        'Netflix ઉમેરો પાસવર્ડ વાઘ42',
        'Netflix નો પાસવર્ડ tiger ઉમેરો',
        'પાસવર્ડ tiger સાથે Netflix ઉમેરો',
        'SBI ઉમેરો પિન 4821',
      ],
      'es': [
        'Añade tigre es mi contraseña de Netflix',
        'Añade Netflix contraseña: tigre rojo',
        'Añade Netflix, la contraseña es tigre',
        'añade netflix, contrasena tigre',
      ],
      'de': [
        'Füge Netflix mit Passwort tiger hinzu',
        'Netflix Passwort tiger speichern'
      ],
      'zh': ['添加Netflix密码tiger42', '添加Netflix，密码是tiger42', '新增 微博 密码：tiger'],
      'ja': ['Netflixを追加、パスワードはtiger42', 'Netflix パスワード tiger42 を追加'],
      'ar': [
        'أضف Netflix وكلمة المرور tiger',
        'أضف Netflix بكلمة المرور tiger'
      ],
      'he': ['הוסף Netflix עם הסיסמה tiger'],
      'ru': ['Добавь Netflix с паролем tiger', 'Добавь Netflix, пароль: tiger'],
      'tr': ['Netflix ekle şifresi tiger', 'Netflix şifre tiger ekle'],
      'ko': ['Netflix 비밀번호는 tiger42 추가해줘'],
    }.entries) {
      for (final text in entry.value) {
        final request = RecordRequest.parse(text, _language(entry.key));
        expect(request, isNotNull, reason: text);
        final open = '${request!.title} ${request.lines}'.toLowerCase();
        for (final secret in ['tig', 'વાઘ', '42', 'rojo']) {
          expect(open, isNot(contains(secret)), reason: '$text: $open');
        }
        final secret = request.secrets[SecretKind.password];
        expect(secret == null || text.contains(secret), isTrue, reason: text);
      }
    }
  });

  test('values without spaces between them stay apart', () {
    for (final entry in {
      'zh': '添加Spotify，用户名asha，密码Rain42x',
      'zh-Hant': '新增Spotify使用者名稱asha密碼Rain42x',
      'ja': 'Spotifyを追加、ユーザー名 asha、パスワード Rain42x',
    }.entries) {
      final request = RecordRequest.parse(entry.value, _language(entry.key))!;
      expect(request.title, 'Spotify', reason: entry.value);
      expect(request.lines, ['username: asha'], reason: entry.value);
      expect(request.secrets, {SecretKind.password: 'Rain42x'},
          reason: entry.value);
    }
    final request =
        RecordRequest.parse('添加Spotify，密码Rain42x，用户名asha', _language('zh'))!;
    expect(request.secrets.values, isNot(contains(contains('asha'))));
    expect('${request.title} ${request.lines}', isNot(contains('Rain')));
  });

  forEachLanguage('its own questions are shown as typed', (language) {
    for (final question in questions.keys) {
      final asked = language.text(question);
      final shown = _service(language).shown(asked);
      if (shown != asked) return '"$asked" is shown as "$shown"';
    }
    return null;
  });

  test('less common words for a password or PIN are known', () {
    const requests = {
      'ko': ['Netflix 암호 tiger 추가', 'Netflix 코드 4821 추가'],
      'ja': ['Netflixを追加、パスコード4821', 'Netflixを追加、ﾊﾟｽﾜｰﾄﾞ tiger'],
      'zh': ['添加招商银行PIN码4821', '添加招商银行PIN4821', '添加Netflix验证码4821'],
      'th': ['เพิ่ม Netflix รหัส tiger'],
      'es': [
        'Añade BBVA NIP 4821',
        'Añade Netflix contra tiger42',
        'Añade Netflix código 4821',
      ],
      'pt': ['Adicionar Netflix código 4821'],
      'it': ['Aggiungi Netflix codice 4821'],
      'fr': ['Ajoute Netflix code confidentiel 4821'],
      'vi': ['thêm netflix mk tiger'],
      'id': ['Tambah Netflix katasandi tiger', 'Tambah Netflix kode 4821'],
      'ms': ['Tambah Netflix katalaluan tiger'],
      'de': [
        'Füge Sparkasse Geheimzahl 4821 hinzu',
        'Füge Netflixpasswort tiger hinzu',
      ],
      'fi': ['Lisää Nordea tunnusluku 4821'],
      'sw': ['Ongeza Mpesa namba ya siri 4821'],
      'ta': ['Netflix சேர், பாஸ்வேர்டை tiger', 'SBI சேர், பின்நம்பர் 4821'],
      'nl': ['Voeg Netflix toe, ww tiger'],
      'ru': ['Добавь Netflix, пасс tiger', 'Добавь Netflix, код 4821'],
      'pl': ['Dodaj Netflix geslo tiger', 'Dodaj Netflix kod 4821'],
      'sv': ['Lägg till Netflix kod 4821'],
      'da': ['Tilføj Netflix kode 4821'],
      'he': ['הוסף Netflix קוד 4821'],
      'en': [
        'Add Netflix ｐａｓｓｗｏｒｄ tiger',
        'Add Netflix pass\u00ADword tiger',
        'Add Netflix pa\u200Dssword tiger',
        'Add Netflix \u1107\u1175\u1106\u1175\u11AF\u1107\u1165\u11AB\u1112\u1169 tiger',
        'Add Netflix ハ\u309Aスワート\u3099 tiger',
        'Add Netflix \uFED7\uFEEE\uFEE9 ﻛﻠﻤﺔ ﺍﻟﻤﺮﻭﺭ tiger',
      ],
    };
    for (final entry in requests.entries) {
      for (final text in entry.value) {
        final request = RecordRequest.parse(text, _language(entry.key));
        expect(request, isNotNull, reason: text);
        final open = '${request!.title} ${request.lines}';
        expect(open, isNot(contains('tiger')), reason: '$text: $open');
        expect(open, isNot(contains('4821')), reason: '$text: $open');
        expect(request.secrets.isNotEmpty || request.isSecretUnclear, isTrue,
            reason: text);
        final shown = _service(_language(entry.key)).shown(text);
        expect(shown, isNot(contains('tiger')), reason: shown);
        expect(shown, isNot(contains('4821')), reason: shown);
      }
    }
  });

  test('a password with an ending written on to it is left for the user', () {
    for (final entry in {
      'ko': 'Netflix 비밀번호 tiger로 저장',
      'zh': '添加Netflix，密码Tiger42。',
      'ja': 'Netflix パスワード tiger42で追加',
      'gu': 'Netflix ઉમેરો પાસવર્ડ tigerથી',
      'tr': "Netflix ekle, şifre tiger'dır",
    }.entries) {
      final request = RecordRequest.parse(entry.value, _language(entry.key))!;
      expect(request.title, 'Netflix', reason: entry.value);
      expect(request.secrets, isEmpty, reason: entry.value);
      expect(request.isSecretUnclear, isTrue, reason: entry.value);
    }
  });

  test('a password that stands before its word is left for the user', () {
    for (final entry in {
      'tr': [
        'Tiger42 şifresiyle Netflix ekle',
        'tiger şifresiyle Netflix ekle'
      ],
      'ko': ['Tiger42 비밀번호로 Netflix 추가', 'tiger 비밀번호로 Netflix 추가'],
      'ta': ['Tiger42 கடவுச்சொல்லுடன் Netflix சேர்'],
      'fi': ['Lisää Tiger42 salasanalla Netflix'],
      'hu': ['Add hozzá Tiger42 jelszóval Netflix'],
      'zh': [
        '添加Tiger42密码Netflix',
        '添加密码Tiger42的Netflix',
        '保存密码Tiger42到Netflix',
      ],
      'ja': ['パスワードTiger42でNetflixを追加'],
      'th': ['เพิ่มรหัสผ่านTiger42ให้Netflix'],
      'en': ['Add Tiger42 password Netflix', 'Add password Tiger42 Netflix'],
      'es': ['Añade contraseña Tiger42'],
    }.entries) {
      for (final text in entry.value) {
        final request = RecordRequest.parse(text, _language(entry.key))!;
        final open = '${request.title} ${request.lines}'.toLowerCase();
        expect(open, isNot(contains('tiger')), reason: '$text: $open');
        expect(request.secrets, isEmpty, reason: text);
        expect(request.isSecretUnclear, isTrue, reason: text);
      }
    }
    expect(
        RecordRequest.parse('Add Office365 password tiger', _language('en'))!
            .secrets,
        {SecretKind.password: 'tiger'});
    expect(
        RecordRequest.parse(
                'Add contraseña tiger for Netflix', _language('en'))!
            .title,
        isNot(contains('tiger')));
  });

  test('a password word of another language can be an English name', () {
    for (final name in [
      'Sandi Shah',
      'Clave Bank',
      'Parole Board',
      'MDP Realty',
      'MK Stores',
      'WW Community',
      'Contra Costa Library',
      'Team WW Club',
      'Seguro NIP Forum',
    ]) {
      for (final language in ['en', 'es', 'nl', 'vi']) {
        final request = RecordRequest.parse(
            'Add $name, username asha, password Rain42x', _language(language))!;
        expect(request.title, name, reason: '$name $language');
        expect(request.lines, ['username: asha']);
        expect(request.secrets, {SecretKind.password: 'Rain42x'});
      }
    }
    expect(RecordRequest.parse('Add clave: tiger', _language('en'))!.title,
        isNot(contains('tiger')));
  });

  test('a name that only sounds alike is the closest match', () {
    final gujarati = _language('gu');
    VaultAssistantService service(String name) => VaultAssistantService(
          language: gujarati,
          titles: [_title('x', name)],
          descriptions: const [],
          insights: VaultInsightsService.buildSummary(
              titles: const [], descriptions: const []),
          categoryNameFor: (_) => 'Web Logins',
        );
    expect(
        service('Ratio').answer('રીટા બતાવો').text, contains('સૌથી નજીકનું'));
    expect(service('Ratio').answer('Ratio બતાવો').text,
        isNot(contains('સૌથી નજીકનું')));
  });

  test('a long question in a big vault is quick', () {
    final names =
        'Rose Lotus Maple Cedar Willow Garden River Mountain'.split(' ');
    for (final code in ['gu', 'en', 'zh']) {
      final service = VaultAssistantService(
        language: _language(code),
        titles: [
          for (var i = 0; i < 1000; i++)
            _title('$i', '${names[i % 8]} ${names[i ~/ 8 % 8]}x$i'),
        ],
        descriptions: const [],
        insights: VaultInsightsService.buildSummary(
            titles: const [], descriptions: const []),
        categoryNameFor: (_) => 'Web Logins',
      );
      final question = 'પાસવર્ડ ${'બગીચો નદી પર્વત ફૂલ ' * 15}';
      final watch = Stopwatch()..start();
      service.shown(question);
      service.answer(question);
      expect(watch.elapsedMilliseconds, lessThan(1500), reason: code);
      // ignore: avoid_print
      print('$code ${watch.elapsedMilliseconds} ms');
    }
  });

  test('questions about adding or saved passwords are no request', () {
    for (final entry in {
      'zh': '保存的密码有多少',
      'vi': 'Làm sao để sao lưu',
      'de': 'Wie kann ich einen Eintrag hinzufügen?',
      'gu': 'પાસવર્ડ કેવી રીતે સાચવવો?',
      'es': '¿Dónde puedo guardar mi cuenta?',
    }.entries) {
      expect(RecordRequest.parse(entry.value, _language(entry.key)), isNull,
          reason: entry.value);
    }
  });

  test('finds a name typed in another script', () {
    for (final question in [
      'ફેસબુકનો પાસવર્ડ બતાવો',
      'मेरा फेसबुक पासवर्ड दिखाओ',
      'ফেসবুক পাসওয়ার্ড দেখাও',
      'ఫేస్‌బుక్ పాస్‌వర్డ్ చూపించు',
      'அன்பு ஃபேஸ்புக் கடவுச்சொல்',
      'покажи пароль фейсбук',
      'كلمة مرور فيسبوك',
      'فیس بک کا پاس ورڈ Facebook',
      'הסיסמה של פייסבוק',
    ]) {
      expect(_found(question), ['Facebook'], reason: question);
    }
    expect(_found('એસબીઆઈ નો પાસવર્ડ આપો'), ['SBI Bank']);
    expect(_found('एसबीआई का पासवर्ड'), ['SBI Bank']);
    expect(_found('ફોનપે'), ['Phone Pe']);
    expect(_found('显示微信密码'), ['微信']);
    expect(_found('મારું ઘર'), ['મારું ઘર WiFi']);
  });

  test('sounds only match across scripts', () {
    expect(NameSound.isSame('facebook', 'fasbak'), isFalse);
    expect(NameSound.isSame('નેટફ્લિક્સ', 'netflix'), isTrue);
    expect(NameSound.isSame('વોટ્સએપ', 'whatsapp'), isTrue);
    expect(NameSound.isSame('જીમેલ', 'gmail'), isTrue);
    expect(NameSound.isSame('પેટીએમ', 'paytm'), isTrue);
    expect(NameSound.isSame('એચડીએફસી', 'hdfc'), isTrue);
    expect(NameSound.isSame('સનરાઇઝ', 'sunrise'), isTrue);
    expect(NameSound.isSame('ગૂગલ', 'gmail'), isFalse);
    expect(NameSound.isSame('инстаграм', 'instagram'), isTrue);
  });

  test('keeps the language until a question is in another one', () {
    final gujarati = _language('gu');
    AssistantLanguage next(String question, AssistantLanguage current,
            {String? phone}) =>
        AssistantLanguage.of(question,
            current: current, names: _service(current).nameWords, phone: phone);
    expect(next('facebook', gujarati), gujarati);
    expect(next('show my weak passwords', gujarati).code, 'en');
    expect(
        next('mane facebook no password joiye chhe', gujarati).code, 'gu-Latn');
    expect(next('मेरा पासवर्ड', AssistantLanguage.english).code, 'hi');
    expect(next('Netflix', AssistantLanguage.english).code, 'en');
    expect(next('La Caixa', AssistantLanguage.english).code, 'en');
    expect(next('password', AssistantLanguage.english, phone: 'id').code, 'en');
    expect(next('密码', AssistantLanguage.english, phone: 'zh').code, 'zh');
  });

  test('folding keeps the positions of the original', () {
    const text = 'Contraseña ﬁn ÅÄÖ straße';
    final folded = FoldedText(text);
    expect(folded.text, contains('contrasena'));
    expect(folded.text, contains('strasse'));
    expect(folded.originalAt(folded.text.indexOf('strasse')),
        text.indexOf('straße'));
    expect(folded.originalAt(folded.text.length), text.length);
  });
}
