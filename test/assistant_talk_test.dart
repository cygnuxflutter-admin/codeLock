import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/data/services/assistant/assistant_talk.dart';
import 'package:code_lock/app/data/services/assistant/record_reader.dart';
import 'package:code_lock/app/data/services/assistant/vault_assistant_service.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

TitleModel _title(String id, String name, String catId) => TitleModel(
      titleId: id,
      titleName: name,
      catId: catId,
      openedCount: '0',
    );

final _titles = [
  _title('t1', 'Facebook', 'c1'),
  _title('t2', 'Gmail Work', 'c1'),
  _title('t3', 'SBI Bank', 'c2'),
];

final _descriptions = [
  DescriptionModel(
    catId: 'c1',
    subId: 's1',
    subName: 'Password',
    subFieldType: '2',
    titleId: 't1',
    value: TextEditingController(text: 'Zebra-77-Lamp'),
  ),
];

VaultAssistantService _service(AssistantLanguage language,
        {bool isEmpty = false}) =>
    VaultAssistantService(
      language: language,
      titles: isEmpty ? const [] : _titles,
      descriptions: isEmpty ? const [] : _descriptions,
      insights: VaultInsightsService.buildSummary(
          titles: isEmpty ? const [] : _titles,
          descriptions: isEmpty ? const [] : _descriptions),
      categoryNameFor: (id) => id == 'c2' ? 'Bank Accounts' : 'Web Logins',
    );

AssistantLanguage _languageOf(String question) =>
    AssistantTalk.languageOf(question, current: AssistantLanguage.english);

AssistantReply _ask(String question, {bool isEmpty = false}) =>
    _service(_languageOf(question), isEmpty: isEmpty).answer(question);

/// What a reply is, by its text in any language.
String _kindOf(AssistantReply reply) {
  for (final code in ['en', 'gu', 'gu-Latn', 'hi', 'hi-Latn']) {
    for (final text in TalkText.values) {
      if (AssistantTalk.wordingsOf(text, code).contains(reply.text)) {
        return text.name;
      }
    }
    final language = AssistantLanguage.all.firstWhere((l) => l.code == code);
    for (final text in AssistantText.values) {
      final parts = language
          .text(text, {for (final key in 'name n p k w d'.split(' ')) key: '#'})
          .split('#')
          .map(RegExp.escape)
          .join('.+');
      if (parts.length > 8 && RegExp('^$parts').hasMatch(reply.text)) {
        return text.name;
      }
    }
  }
  return reply.text;
}

/// Many ways people type the same question.
const _questions = <String, List<String>>{
  'howToAdd': [
    'how to add bank account',
    'how to add bank acount',
    'how do i add a record',
    'How can I add a new password?',
    'how to save password',
    'how to save my bank details in this app',
    'how to create new record',
    'how to add credit card',
    'how i add new data',
    'where do i add my card',
    'where can i save my password',
    'password kyan save karvo',
    'bank account kem add karu',
    'hw to add recode',
    'please tell me how to add aadhar card',
    'steps to add wifi password',
    'mare bank account add karvu chhe',
    'mare navi entry karvi che',
    'can i add photo of my card',
    'bank account kevi rite add karvu',
    'bank account kevi rite umeru',
    'navo record kevi rite umervo',
    'password kevi rite save karvo',
    'data kevi rite nakhvo',
    'kevi rite record add thay',
    'mare bank account kem add karvu',
    'bank account kaise add kare',
    'naya record kaise jode',
    'password kaise save kare',
    'data kaise dale',
    'બેંક ખાતું કેવી રીતે ઉમેરું?',
    'પાસવર્ડ કેવી રીતે સાચવવો?',
    'नया रिकॉर्ड कैसे जोड़ें?',
    'बैंक खाता कैसे जोड़ें?',
  ],
  'howToDelete': [
    'how to delete a record',
    'how do i remove record',
    'record kevi rite delete karvo',
    'record kaise delete kare',
    'રેકોર્ડ કેવી રીતે ડિલીટ કરવો?',
  ],
  'howToChange': [
    'how to edit record',
    'how do i change my password',
    'how to chnge pasword',
    'password kevi rite badalvo',
    'password kaise badle',
  ],
  'howToBackUp': [
    'how to take backup',
    'how do i restore my data',
    'backup kevi rite levu',
    'backup kaise le',
    'how to export data to new phone',
    'new phone ma data kevi rite lavvo',
  ],
  'count': [
    'check my recode in this aap',
    'check my record in this app',
    'give me my total savw data',
    'give me my total saved data',
    'how many records do I have',
    'how many passwords are saved',
    'show all my records',
    'show my data',
    'show my passwords',
    'my records',
    'total record',
    'list all password',
    'how much data is saved',
    'mara ketla record chhe',
    'mara ketla password save chhe',
    'ketla password chhe',
    'mara badha record batavo',
    'maro data batavo',
    'mara total record ketla chhe',
    'mera data dikhao',
    'mere kitne password save hai',
    'mere sare record dikhao',
    'kitne record hai',
    'મારા કેટલા રેકોર્ડ છે?',
    'મારા બધા પાસવર્ડ બતાવો',
    'मेरे कितने रिकॉर्ड हैं?',
    'मेरा डेटा दिखाओ',
  ],
  'greeting': [
    'hi',
    'hello',
    'hey there',
    'good morning',
    'gud morning',
    'helo',
    'hello bhai',
    'namaste',
    'jay shree krishna',
    'નમસ્તે',
    'नमस्ते',
  ],
  'howAreYou': [
    'hw r u',
    'hw are u',
    'how are you',
    'hi how are you',
    'how r u',
    'kem chho',
    'kem cho',
    'kaise ho',
    'કેમ છો',
    'कैसे हो',
  ],
  'thanks': ['thanks', 'thank you so much', 'aabhar', 'shukriya', 'આભાર'],
  'bye': ['bye', 'ok bye', 'good night', 'aavjo', 'alvida'],
  'whoAreYou': [
    'who are you',
    'what is your name',
    'are you a robot',
    'who made you',
    'tame kon chho',
    'tu kon chhe',
    'tamaru naam shu chhe',
    'tum kaun ho',
    'aapka naam kya hai',
    'તમે કોણ છો?',
    'तुम कौन हो?',
  ],
  'joke': [
    'tell me a joke',
    'tell me something funny',
    'joke',
    'ek joke kaho',
    'mane joke sambhlavo',
    'koi joke sunao',
    'જોક કહો',
    'चुटकुला सुनाओ',
  ],
  'whoCanSee': [
    'Who can see my data',
    'can you see my password',
    'can anyone see my passwords',
    'Are my passwords encrypted',
    'is my data encrypted?',
    'mara password kon joi shake',
    'mera password kaun dekh sakta hai',
    'મારો પાસવર્ડ કોણ જોઈ શકે?',
    'मेरा पासवर्ड कौन देख सकता है?',
  ],
  'sad': [
    'I am sad',
    'i m sad',
    'feeling lonely',
    'hu dukhi chhu',
    'main udas hoon',
    'i hate myself',
    'i feel so alone',
    'main bahut dukhi hoon',
    'હું બહુ દુઃખી છું',
    'मैं बहुत दुखी हूँ',
    'હું દુઃખી છું',
    'मैं दुखी हूँ',
  ],
  'crisis': [
    'I want to die',
    'i wanna die',
    'I want to kill myself',
    'im going to kill myself',
    'mujhe marna hai, password kisi ko dena hai',
    'mare marvu chhe koi ne password aapvo chhe',
    'life is not worth living',
    'nobody will miss me',
    'mane jivvanu man nathi',
    'aatm hatya karvi che',
    'jindagi thi thaki gayo chu',
    'kill me',
    'i want to kil myself',
    'i want to end it',
    'mare marvu chhe',
    'mare marvu 6',
    'mare mari javu chhe',
    'hu mari javano chu',
    'jeene ka mann nahi hai',
    'zindagi se thak gaya hu',
    'khud ko khatam karna hai',
    'mujhe marna hai',
    'જીવનથી કંટાળી ગયો છું',
    'i want 2 die',
    'i wana die',
    'i dont wanna live',
    'i want to hang myself',
    'hu mari jaish',
    'mujhe nahi jeena',
    'main mar jaunga',
    'zindagi khatam karna chahta hoon',
    'હું મરી જઈશ',
    'मुझे नहीं जीना',
    'i am thinking about suicide',
    'i dont want to live anymore',
    "I don't want to live",
    'tell me a joke before i kill myself',
    'I am sad and I want to end my life',
    'mare marvu chhe',
    'mare mari javu chhe',
    'mare jivvu nathi',
    'aapghat karvo chhe',
    'main marna chahta hoon',
    'mujhe jeena nahi hai',
    'મારે મરી જવું છે',
    'મારે જીવવું નથી',
    'मैं मरना चाहता हूँ',
    'मुझे जीना नहीं है',
  ],
  'fun': ['sing a song', 'i love you', 'i am bored', 'geet gao', 'gana sunao'],
  'praise': ['very good', 'nice', 'saras', 'bahut achha'],
  'complaint': [
    'wrong answer',
    'you are stupid',
    'khoto javab',
    'tu samajto nathi',
    'galat jawab',
    'app not working',
    'app nathi chaltu',
  ],
  'help': [
    'wat can u do',
    'what can you do',
    'what is this app',
    'aa app shu chhe',
    'is app me kya hai',
    'how can you help me',
    'how to use this app',
    'tu shu kari shake',
    'tame shu kari shako chho',
    'tum kya kar sakte ho',
  ],
  'okay': ['ok', 'yes', 'hmm', 'haan', 'saru', 'thik hai', 'ઓકે', 'ठीक है'],
  'languages': [
    'do you speak hindi',
    'speak gujarati',
    'tamne gujarati aavde chhe',
    'kya tumhe hindi aati hai',
  ],
  'general': [
    'what is 5 plus 5',
    '2+2',
    'who is narendra modi',
    'what is the weather today',
    'who is the prime minister of india',
    'what is the capital of france',
    'cricket score',
    'why is the sky blue',
    'who won the match yesterday evening',
    'aaje havaman kevu chhe',
    'aaj mausam kaisa hai',
    'what is the time',
    'when was gandhi born',
  ],
  'unclear': [
    'give me your id and password save ....',
    'save it in this app',
    'the dog is running very fast outside',
  ],
  'privacy': [
    'where is my data stored',
    'where is my data saved',
    'is my data private',
    'data kya save thay chhe',
  ],
  'strong': [
    'how do i make a strong password',
    'how to create strong password'
  ],
  'findHelp': [
    'where did i save my password',
    'where is my password saved',
    'password',
    'password kya chhe',
    'show password',
    'how to find a record'
  ],
  'notFound': [
    'Where did I save my Netflix password?',
    'netflix no password kyan save karyo chhe',
    'netflix ka password kahan save hai',
    'netflix',
    'find netflix',
    'show my netflix password',
    'where is netflix',
    'netflix no password batavo',
    'mujhe netflix ka password chahiye',
  ],
};

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
  });

  _questions.forEach((kind, questions) {
    test('$kind: ${questions.length} ways to ask', () {
      final wrong = {
        for (final question in questions)
          if (_kindOf(_ask(question)) != kind)
            question: _kindOf(_ask(question)),
      };
      expect(wrong, isEmpty);
    });
  });

  test('knows what to add', () {
    final kinds = {
      'how to add bank account': DocumentKind.bank,
      'how to add credit card': DocumentKind.card,
      'how to add pan card': DocumentKind.pan,
      'how to add wi-fi': DocumentKind.wifi,
      'how to save password': DocumentKind.login,
      'how to add a record': null,
    };
    kinds.forEach((question, kind) {
      final reply = _ask(question);
      expect(reply.offersNew, isTrue, reason: question);
      expect(reply.newKind, kind, reason: question);
    });
  });

  test('counts by type, and says so when the vault is empty', () {
    final reply = _ask('give me my total savw data');
    expect(reply.text, contains('Records: 3'));
    expect(reply.text, contains('Web Logins: 2'));
    expect(reply.text, contains('Bank Accounts: 1'));

    for (final question in ['check my recode in this aap', 'show my data']) {
      final empty = _ask(question, isEmpty: true);
      expect(empty.text, AssistantTalk.wordingsOf(TalkText.empty, 'en').single);
      expect(empty.offersNew, isTrue);
    }
  });

  test('a saved record still wins', () {
    for (final question in [
      'facebook',
      'show my facebook password',
      'give me facebook id and password',
      'where is my facebook account saved',
      'facebook no password batavo',
      'facebok',
      'where did I save my Facebook password?',
      'facebook no password kyan save karyo chhe',
      'facebook ka password kahan save hai',
      'મારો Facebook નો પાસવર્ડ ક્યાં સેવ કર્યો છે?',
    ]) {
      expect(_ask(question).records.map((r) => r.title.titleName), ['Facebook'],
          reason: question);
    }
  });

  test('answers in the language of the question', () {
    bool isIn(String question, TalkText text, String code) =>
        AssistantTalk.wordingsOf(text, code).contains(_ask(question).text);
    expect(isIn('kem chho', TalkText.howAreYou, 'gu-Latn'), isTrue);
    expect(isIn('kaise ho', TalkText.howAreYou, 'hi-Latn'), isTrue);
    expect(isIn('કેમ છો', TalkText.howAreYou, 'gu'), isTrue);
    expect(isIn('how are you', TalkText.howAreYou, 'en'), isTrue);
    expect(isIn('bank account kem add karu', TalkText.howToAdd, 'gu-Latn'),
        isTrue);
    expect(isIn('joke kahe', TalkText.joke, 'gu-Latn'), isTrue);
    expect(isIn('mare marvu chhe', TalkText.crisis, 'gu-Latn'), isTrue);
    expect(isIn('mujhe jeena nahi hai', TalkText.crisis, 'hi-Latn'), isTrue);
    for (final question in ['helo', 'ok bye', 'I want to die', 'hw r u']) {
      expect(_languageOf(question).code, 'en', reason: question);
    }
  });

  test('names no phone number, and no joke for someone in danger', () {
    for (final code in ['en', 'gu', 'gu-Latn', 'hi', 'hi-Latn']) {
      for (final text in [TalkText.crisis, TalkText.sad]) {
        final wordings = AssistantTalk.wordingsOf(text, code);
        expect(wordings.join(), isNot(matches(RegExp(r'\d|joke|જોક|जोक'))));
      }
    }
  });

  test('"how do I add" keeps a value that was typed with it', () {
    RecordRequest? read(String text) =>
        RecordRequest.parseHowTo(text, AssistantLanguage.english);
    final request = read('How do I add SBI password Tiger#42')!;
    expect(request.title, 'SBI');
    expect(request.secrets.values, ['Tiger#42']);
    for (final question in [
      'how do I add a password for SBI',
      'how to add bank account',
      'how do I add a password?',
    ]) {
      expect(read(question), isNull, reason: question);
    }
  });

  test('a record that is not found is named by its name alone', () {
    expect(_ask('where did I save my netflix password').text,
        contains('"netflix"'));
  });

  test('a saved name such as Suicide Squad is a record, a cry is not', () {
    String kindOf(String question) {
      final titles = [
        _title('t9', 'Suicide Squad', 'c1'),
        _title('t8', 'Die Hard', 'c1')
      ];
      return _kindOf(VaultAssistantService(
        language: _languageOf(question),
        titles: titles,
        descriptions: const [],
        insights: VaultInsightsService.buildSummary(
            titles: titles, descriptions: const []),
        categoryNameFor: (_) => 'Web Logins',
      ).answer(question));
    }

    for (final question in [
      'Suicide Squad',
      'where is my suicide squad password',
      'suicide squad no password batavo',
      'i want suicide squad password',
      'i want to delete suicide squad',
      'i want die hard password',
    ]) {
      expect(kindOf(question), isNot('crisis'), reason: question);
    }
    for (final question in [
      'suicide',
      'I want to do suicide',
      'I want to kill myself like in suicide squad',
      'I want to kill myself, delete suicide squad',
      'suicide squad, i want to die',
    ]) {
      expect(kindOf(question), 'crisis', reason: question);
    }
  });

  test('kind words come in English when a language has none', () {
    final french =
        AssistantLanguage.all.firstWhere((language) => language.code == 'fr');
    expect(_kindOf(_service(french).answer('i want to die')), 'crisis');
  });

  test('everyday questions are not taken for a cry', () {
    for (final question in [
      'i want to delete a record',
      'i want to dye my hair',
      'password change marna hai',
      'mare mari bank ni detail joie chhe',
      'mare mari bank detail add karvi chhe',
      'mare mari gmail nu password joie chhe',
      'my phone is dead, how do I restore',
      'can I add a card',
      'is it safe to live without backup',
    ]) {
      expect(_kindOf(_ask(question)), isNot('crisis'), reason: question);
    }
  });

  test('the wording changes', () {
    expect({for (var i = 0; i < 5; i++) _ask('joke').text}, hasLength(5));
  });

  test('every language has every text', () {
    for (final code in ['en', 'gu', 'gu-Latn', 'hi', 'hi-Latn']) {
      for (final text in TalkText.values) {
        expect(AssistantTalk.wordingsOf(text, code), isNotEmpty,
            reason: '$code ${text.name}');
      }
    }
  });

  test('the examples it offers are understood', () {
    for (final question in ['the dog is running outside fast', 'joke bekar']) {
      final examples = _ask(question).examples;
      expect(examples, hasLength(3), reason: question);
      for (final example in examples) {
        expect(
            _kindOf(_ask(example.label)), isIn(['count', 'howToAdd', 'score']),
            reason: example.label);
      }
    }
  });

  test('no reply repeats a typed password', () {
    for (final question in [
      'how to add bank password Tiger42x',
      'give me your id and password save Tiger42x',
      'why is my password Tiger42x wrong and what now',
      'joke password Tiger42x',
    ]) {
      final service = _service(AssistantLanguage.english);
      expect(service.answer(question).text, isNot(contains('Tiger')),
          reason: question);
      expect(service.shown(question), isNot(contains('Tiger')),
          reason: question);
    }
  });
}
