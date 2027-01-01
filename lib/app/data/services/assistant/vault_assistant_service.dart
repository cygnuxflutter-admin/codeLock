import 'dart:math' as math;

import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/services/assistant/assistant_command.dart';
import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/data/services/assistant/assistant_talk.dart';
import 'package:code_lock/app/data/services/assistant/folded_text.dart';
import 'package:code_lock/app/data/services/assistant/name_sound.dart';
import 'package:code_lock/app/data/services/assistant/record_reader.dart';
import 'package:code_lock/app/data/services/assistant/secret_words.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:intl/intl.dart';

/// What a question is about. Suggestions carry their topic directly.
enum AssistantTopic {
  forgotPasscode,
  reused,
  weak,
  expiring,
  backup,
  twoFactor,
  strongPassword,
  count,
  privacy,
  health,
  appLock,
  findRecord,
  help,

  /// The label is asked as if the user typed it.
  command,
}

/// A button offered under a reply.
enum AssistantAction { openBackup, openGenerator, openSettings }

class AssistantSuggestion {
  final String label;
  final AssistantTopic topic;

  /// Set when the suggestion looks up one record.
  final String? titleId;

  const AssistantSuggestion(this.label, this.topic, {this.titleId});
}

/// One value of a found record.
class AssistantField {
  final String name;
  final String value;
  final bool isSensitive;

  const AssistantField({
    required this.name,
    required this.value,
    required this.isSensitive,
  });
}

/// A record shown under a reply. [note] explains why it is listed.
class AssistantRecord {
  final TitleModel title;
  final String? note;
  final List<AssistantField> fields;

  const AssistantRecord({
    required this.title,
    this.note,
    this.fields = const [],
  });
}

class AssistantReply {
  final String text;
  final List<AssistantRecord> records;
  final AssistantAction? action;

  /// The row of Settings that [action] is about, if it is one.
  final String? settingRow;

  /// Questions to tap, for when this one was not understood.
  final List<AssistantSuggestion> examples;

  /// Offers an empty form for a new record, of type [newKind] if that is known.
  final bool offersNew;
  final DocumentKind? newKind;

  const AssistantReply(this.text,
      {this.records = const [],
      this.action,
      this.settingRow,
      this.examples = const [],
      this.offersNew = false,
      this.newKind});
}

/// Answers questions about the open vault with fixed rules, on the device, in
/// [language]. Names and values of records are never translated.
///
/// It has no network, storage or logging code: questions and answers exist only
/// in the memory of the screen that shows them. Keep it that way, because the
/// privacy text in the app promises it.
class VaultAssistantService {
  VaultAssistantService({
    AssistantLanguage? language,
    required this.titles,
    required this.descriptions,
    required this.insights,
    required this.categoryNameFor,
  }) : language = language ?? AssistantLanguage.english;

  final AssistantLanguage language;

  final List<TitleModel> titles;
  final List<DescriptionModel> descriptions;
  final VaultInsightsSummary insights;
  final String Function(String? catId) categoryNameFor;

  static const int _maxRecords = 5;

  /// Words that carry no meaning for a lookup, understood in every language: in
  /// English and in the Gujarati and Hindi people type with English letters.
  static const Set<String> _fillerWords = {
    'a', 'an', 'the', 'my', 'me', 'i', 'is', 'are', 'am', 'was', 'do', 'does',
    'did', 'have', 'has', 'can', 'could', 'you', 'your', 'to', 'of', 'for',
    'in', 'on', 'at', 'and', 'or', 'with', 'it', 'this', 'that', 'what',
    'whats', 'which', 'where', 'when', 'how', 'why', 'who', 'please', 'show',
    'find', 'give', 'get', 'tell', 'open', 'search', 'see', 'need', 'want',
    'all', 'any', 'soon', 'saved', 'password', 'passwords', 'pass', 'pwd',
    'login', 'logins', 'account', 'details', 'detail', 'record', 'records',
    's', 'up', 'date', 'not', 'if', 'be', 'about',
    // Gujarati
    'mara', 'maro', 'mari', 'maru', 'mane', 'mare', 'nu', 'no', 'na', 'ni',
    'ne', 'aapo', 'aap', 'api', 'apo', 'batavo', 'batav', 'joiye', 'joie',
    'joye', 'joiae', 'chhe', 'che', 'shu', 'su', 'kai', 'kayu', 'kaya', 'kem',
    'karvu', 'karo', 'ane', 'aa', 'te', 'ma', 'thi', 'kadho', 'shodho', 'shodh',
    // Hindi
    'mera', 'meri', 'mere', 'mujhe', 'ka', 'ki', 'ke', 'ko', 'kya', 'hai',
    'hain', 'dikhao', 'batao', 'chahiye', 'kaise', 'kare', 'karna', 'se',
    'dhundo', 'aur',
  };

  /// Everyday words that can also be part of a record name. They are skipped
  /// when the question already has a topic, as in "does it work offline".
  static const Set<String> _everydayWords = {
    'work',
    'works',
    'working',
    'without',
    'use',
    'using',
    'change',
    'keep',
    'phone',
    'mobile',
    'app',
    'vault',
    'long',
    'good',
    'ok',
    'time',
  };

  /// Checked in this order, so a more specific topic wins.
  static const Map<AssistantTopic, Set<String>> _topicWords = {
    AssistantTopic.forgotPasscode: {
      'forgot',
      'forget',
      'forgotten',
      'recover',
      'bhuli',
      'bhul',
      'bhool',
    },
    AssistantTopic.reused: {
      'reused',
      'reuse',
      'reusing',
      'duplicate',
      'duplicates',
      'same',
      'repeated',
      'repeat',
      'sarkha',
      'sarkho',
    },
    AssistantTopic.weak: {
      'weak',
      'weakest',
      'kamjor',
      'kamzor',
      'nabla',
      'bad',
    },
    AssistantTopic.expiring: {
      'expire',
      'expires',
      'expired',
      'expiring',
      'expiry',
      'renew',
      'renewal',
      'due',
    },
    AssistantTopic.backup: {
      'backup',
      'backups',
      'back',
      'restore',
      'drive',
      'export',
    },
    AssistantTopic.twoFactor: {
      '2fa',
      'otp',
      'totp',
      'authenticator',
      'code',
      'codes',
    },
    AssistantTopic.strongPassword: {
      'strong',
      'stronger',
      'tip',
      'tips',
      'better',
      'improve',
      'create',
      'make',
      'generate',
      'generator',
      'random',
      'new',
      'majbut',
      'mazboot',
      'banavo',
      'banavvo',
      'banao',
      'suggest',
    },
    AssistantTopic.privacy: {
      'private',
      'privacy',
      'offline',
      'internet',
      'online',
      'server',
      'upload',
      'leak',
      'trust',
      'data',
      'share',
      'policy',
    },
    AssistantTopic.health: {
      'secure',
      'security',
      'safe',
      'safety',
      'score',
      'health',
      'audit',
      'check',
      'hack',
      'hacked',
      'risk',
      'surakshit',
      'suraksha',
      'salamat',
      'secutiy',
      'securty',
    },
    AssistantTopic.count: {'many', 'count', 'total', 'ketla', 'kitne'},
    AssistantTopic.appLock: {
      'lock',
      'autolock',
      'fingerprint',
      'face',
      'biometric',
      'screenshot',
      'screenshots',
      'passcode',
    },
    AssistantTopic.help: {'hi', 'hello', 'hey', 'help', 'namaste', 'thanks'},
  };

  /// The same topics in the words of [language], also in this order.
  static const Map<AssistantTopic, AssistantWord> _topicOfWord = {
    AssistantTopic.forgotPasscode: AssistantWord.forgot,
    AssistantTopic.reused: AssistantWord.reused,
    AssistantTopic.weak: AssistantWord.weak,
    AssistantTopic.expiring: AssistantWord.expiring,
    AssistantTopic.backup: AssistantWord.backup,
    AssistantTopic.strongPassword: AssistantWord.strong,
    AssistantTopic.privacy: AssistantWord.privacy,
    AssistantTopic.health: AssistantWord.health,
    AssistantTopic.count: AssistantWord.count,
    AssistantTopic.appLock: AssistantWord.lock,
    AssistantTopic.help: AssistantWord.hello,
  };

  List<String> _words(String text) =>
      language.tokensOf(text).map((token) => token.text).toList();

  static AssistantTopic? _topicOf(List<String> words) {
    for (final entry in _topicWords.entries) {
      if (words.any(entry.value.contains)) return entry.key;
    }
    return null;
  }

  /// Words that say nothing about the language of a question.
  late final Set<String> nameWords = {
    for (final title in titles) ..._wordsOf(title),
  };

  final Map<TitleModel, List<String>> _wordsOfTitles = {};
  final Map<String, NameSound> _sounds = {};

  /// The words of a name, worked out once.
  List<String> _wordsOf(TitleModel title) =>
      _wordsOfTitles.putIfAbsent(title, () => _words(title.titleName ?? ''));

  Iterable<String> wordsOf(TitleModel title) => _wordsOf(title);

  bool _isSameSound(String typed, String name) =>
      NameSound.isSame(typed, name, _sounds);

  String _text(AssistantText text, [Map<String, Object> values = const {}]) =>
      language.text(text, values);

  /// Shown as soon as the assistant opens. Only what applies to this vault.
  List<AssistantSuggestion> suggestions() {
    final audit = insights.auditReport;
    AssistantSuggestion about(AssistantText text, AssistantTopic topic) =>
        AssistantSuggestion(_text(text), topic);
    return [
      about(AssistantText.askHealth, AssistantTopic.health),
      if (language == AssistantLanguage.english)
        const AssistantSuggestion(
            'Turn on dark mode', AssistantTopic.command),
      if (audit.weakCount > 0)
        AssistantSuggestion(
            '${_text(AssistantText.askWeak)} (${audit.weakCount})',
            AssistantTopic.weak),
      if (audit.duplicateCount > 0)
        about(AssistantText.askReused, AssistantTopic.reused),
      if (insights.expiringItems.isNotEmpty)
        about(AssistantText.askExpiring, AssistantTopic.expiring),
      for (final title in insights.frequentlyUsedTitles.take(2))
        if ((title.titleName ?? '').trim().isNotEmpty)
          AssistantSuggestion(
            _text(AssistantText.askFind, {'name': title.titleName!.trim()}),
            AssistantTopic.findRecord,
            titleId: title.titleId,
          ),
      about(AssistantText.askBackup, AssistantTopic.backup),
      about(AssistantText.askStrong, AssistantTopic.strongPassword),
      about(AssistantText.askPrivacy, AssistantTopic.privacy),
    ];
  }

  AssistantReply answerSuggestion(AssistantSuggestion suggestion) {
    if (suggestion.titleId != null) {
      final match =
          titles.where((t) => t.titleId == suggestion.titleId).toList();
      if (match.isNotEmpty) return _foundReply(match);
    }
    return answerTopic(suggestion.topic);
  }

  /// [question] for the chat, without anything that can be a password or code.
  ///
  /// After a word such as "password" only words the app knows are shown: record
  /// names, topics and small words. Before it, words with digits or symbols are
  /// hidden too, as in "Tiger#42 is my password".
  String shown(String question) {
    final secrets = SecretWords.find(question, language);
    if (secrets.isEmpty) return SecretWords.hideLoose(question);
    // "How do I save a password": every word is one of the app's own.
    final talk = AssistantTalk(question, language);
    if (talk.isAllKnown &&
        talk.appQuestion != null &&
        RegExp(r'^[\p{L}\p{M}\s,]*[?.!]?$', unicode: true)
            .hasMatch(question)) {
      return question;
    }
    final known = {
      ..._fillerWords,
      ..._everydayWords,
      for (final words in _topicWords.values) ...words,
      ...nameWords,
      for (final category in {for (final title in titles) title.catId})
        ..._words(categoryNameFor(category)),
    };
    final tokens = language.tokensOf(question);
    final unknown = [...tokens];
    for (final hit in language.hitsIn(tokens)) {
      unknown.removeWhere(tokens.sublist(hit.start, hit.end).contains);
    }
    // A record's name may be typed in another script.
    unknown.removeWhere((token) =>
        known.contains(token.text) ||
        nameWords.any((name) => _isSameSound(token.text, name)));
    bool isKnown(Match token) =>
        RegExp(r"^[¿¡]?[\p{L}\p{M}\p{N}\p{Cf}&'’/-]*[?.,!;؟،।？。，！、]*$",
                unicode: true)
            .hasMatch(token.group(0)!) &&
        !unknown
            .any((word) => word.start < token.end && token.start < word.end);
    // The words themselves, as in "wifi key" or "security code".
    bool isSecretWord(Match token) => secrets.any((secret) =>
        token.start >= secret.start &&
        question
            .substring(
                secret.end, token.end < secret.end ? secret.end : token.end)
            .replaceAll(RegExp(r'[?.,!:؟،।？。，！、：]'), '')
            .isEmpty);

    final text = StringBuffer();
    var at = 0;
    for (final token in RegExp(r'\S+').allMatches(question)) {
      final word = token.group(0)!;
      final isAfter = token.end > secrets.first.end;
      final isHidden = !isSecretWord(token) &&
          !isKnown(token) &&
          (isAfter ||
              RegExp(r"[^\p{L}\p{M}\p{Cf}.,!?'’؟،।？。，！、-]", unicode: true)
                  .hasMatch(word));
      text.write(question.substring(at, token.start));
      text.write(isHidden ? SecretWords.hidden : word);
      // A password can have spaces.
      if (isHidden && isAfter) return text.toString();
      at = token.end;
    }
    return text.toString();
  }

  /// Records that [name] can mean, and whether only the first one can be meant.
  /// A name that is close, sounds alike or fits several records is not sure.
  MapEntry<bool, List<TitleModel>> recordsCalled(String name) {
    final typed = _words(name);
    if (typed.isEmpty) return const MapEntry(false, []);
    final folded = FoldedText.of(name).trim();
    final same = titles
        .where((title) => FoldedText.of(title.titleName ?? '').trim() == folded)
        .toList();
    if (same.length == 1) return MapEntry(true, same);
    if (same.isNotEmpty) return MapEntry(false, same);
    final found = _findTitles(typed);
    final isSure = found.length == 1 &&
        typed.every(_wordsOf(found.first).contains) &&
        titles.where((title) => typed.any(_wordsOf(title).contains)).length ==
            1;
    return MapEntry(isSure, found.take(_maxRecords).toList());
  }

  /// Records whose whole name is typed in [question], word for word. A name made
  /// of command words, such as "Theme", does not count.
  List<TitleModel> recordsNamedIn(String question) {
    final tokens = language.tokensOf(question, isCommand: true);
    final about = SettingRequest.wordsIn(tokens, language);
    final typed = {for (final token in tokens) token.text};
    final free = {
      for (var i = 0; i < tokens.length; i++)
        if (about[i].isEmpty) tokens[i].text,
    };
    return titles.where((title) {
      final words = _wordsOf(title);
      return words.any(free.contains) && words.every(typed.contains);
    }).toList();
  }

  /// How the user feels, unless the words are the name of a saved record, such
  /// as "Suicide Squad", alone or with "password" or a command.
  TalkTopic? feelingIn(String question, AssistantTalk talk) =>
      talk.feeling == null || talk.speaksOfSelf && !talk.hasTask
          ? talk.feeling
          : talk.feelingWithout({
              for (final title in recordsNamedIn(question)) ..._wordsOf(title),
            });

  /// Answers typed text: a record that is named wins over a general topic.
  AssistantReply answer(String question) {
    final tokens = language.tokensOf(question);
    if (tokens.isEmpty) return answerTopic(AssistantTopic.help);
    final talk = AssistantTalk(question, language);
    final feeling = feelingIn(question, talk);
    if (feeling != null || talk.appQuestion == TalkTopic.howToAdd) {
      final reply = _talkReply(feeling ?? TalkTopic.howToAdd, talk);
      if (reply != null) return reply;
    }

    // What each word is about in the language of the question.
    final about = [for (final _ in tokens) <AssistantWord>{}];
    for (final hit in language.hitsIn(tokens)) {
      for (var i = hit.start; i < hit.end; i++) {
        about[i].addAll(hit.about);
      }
    }
    final isEnglish = language == AssistantLanguage.english;
    bool isFiller(int i) =>
        _fillerWords.contains(tokens[i].text) ||
        about[i].contains(AssistantWord.filler) ||
        about[i].contains(AssistantWord.password) ||
        !isEnglish &&
            (about[i].contains(AssistantWord.pin) ||
                about[i].contains(AssistantWord.user) ||
                about[i].contains(AssistantWord.add));
    final meaningful = [
      for (var i = 0; i < tokens.length; i++)
        if (!isFiller(i)) i,
    ];
    final words = [for (final i in meaningful) tokens[i].text];
    AssistantTopic? topic;
    for (final entry in _topicOfWord.entries) {
      if (topic == null && about.any((a) => a.contains(entry.value))) {
        topic = entry.key;
      }
    }
    final isTwoFactor = words.any(const {'2fa', 'otp', 'totp'}.contains);
    if (topic == null || isEnglish || isTwoFactor) {
      topic = _topicOf(words) ?? topic;
    }

    final named = _titlesNamedIn(question, words, {
      for (var i = 0; i < tokens.length; i++)
        if (isFiller(i)) tokens[i].text,
    });
    if (named.isNotEmpty) return _foundReply(named, typed: words);

    final talkTopic = talk.smallTalk ??
        talk.appQuestion ??
        (talk.isGeneral ? TalkTopic.general : null);
    if (talkTopic != null) {
      final reply = _talkReply(talkTopic, talk);
      if (reply != null) return reply;
      if (talkTopic == TalkTopic.okay) return answerTopic(AssistantTopic.help);
    }

    final searchWords = topic == null
        ? words
        : [
            for (final i in meaningful)
              if (!(_topicWords[topic]!.contains(tokens[i].text) ||
                  about[i].any(_topicOfWord.values.contains) ||
                  _everydayWords.contains(tokens[i].text)))
                tokens[i].text,
          ];
    final matches = _findTitles([
      for (final word in searchWords)
        if (!talk.isPlain(word)) word,
    ]);
    if (matches.isNotEmpty) return _foundReply(matches, typed: searchWords);

    if (topic != null) return answerTopic(topic);
    final otherwise = talk.otherwise;
    if (otherwise != null) {
      final reply = _talkReply(otherwise, talk);
      if (reply != null) return reply;
    }
    if (words.isEmpty) return answerTopic(AssistantTopic.findRecord);
    // Never repeats what the chat hides.
    final visible = shown(question);
    // "Where did I save my Netflix password" looks for "Netflix".
    final nameWords = words.where((word) => !talk.isPlain(word)).toList();
    final name = [
      for (final token in language.tokensOf(visible))
        if ((nameWords.isEmpty ? words : nameWords).contains(token.text))
          visible.substring(token.start, token.end).trim(),
    ].join(' ');
    if (name.isEmpty) return answerTopic(AssistantTopic.findRecord);
    return AssistantReply(_text(AssistantText.notFound, {'name': name}));
  }

  /// Null when there is no text for [topic] in the language of the question.
  AssistantReply? _talkReply(TalkTopic topic, AssistantTalk talk) {
    var language = talk.language;
    // Kind words in English are better than none.
    if ((topic == TalkTopic.crisis || topic == TalkTopic.sad) &&
        !AssistantTalk.hasTexts(language)) {
      language = AssistantLanguage.english;
    }
    final texts = {
      TalkTopic.howToAdd: TalkText.howToAdd,
      TalkTopic.howToChange: TalkText.howToChange,
      TalkTopic.howToDelete: TalkText.howToDelete,
      TalkTopic.howToBackUp: TalkText.howToBackUp,
      TalkTopic.greeting: TalkText.greeting,
      TalkTopic.howAreYou: TalkText.howAreYou,
      TalkTopic.thanks: TalkText.thanks,
      TalkTopic.bye: TalkText.bye,
      TalkTopic.whoAreYou: TalkText.whoAreYou,
      TalkTopic.joke: TalkText.joke,
      TalkTopic.fun: TalkText.fun,
      TalkTopic.praise: TalkText.praise,
      TalkTopic.complaint: TalkText.complaint,
      TalkTopic.okay: TalkText.okay,
      TalkTopic.languages: TalkText.languages,
      TalkTopic.general: TalkText.general,
      TalkTopic.unclear: TalkText.unclear,
      TalkTopic.whoCanSee: TalkText.whoCanSee,
      TalkTopic.crisis: TalkText.crisis,
      TalkTopic.sad: TalkText.sad,
    };
    if (AssistantTalk.text(TalkText.perType, language) == null) return null;
    switch (topic) {
      case TalkTopic.countRecords:
      case TalkTopic.listRecords:
        return _countReply(language, isList: topic == TalkTopic.listRecords);
      case TalkTopic.whereIsData:
        return AssistantReply(language.text(AssistantText.privacy));
      case TalkTopic.howToFind:
        return AssistantReply(language.text(AssistantText.findHelp));
      case TalkTopic.whatCanYouDo:
        return AssistantReply(
            '${language.text(AssistantText.help)} '
            '${language.text(AssistantText.canChange)}',
            examples: _examples(language));
      default:
        return AssistantReply(
          AssistantTalk.text(texts[topic]!, language)!,
          action: topic == TalkTopic.howToBackUp
              ? AssistantAction.openBackup
              : null,
          examples: const {
            TalkTopic.complaint,
            TalkTopic.general,
            TalkTopic.unclear,
          }.contains(topic)
              ? _examples(language)
              : const [],
          offersNew: topic == TalkTopic.howToAdd,
          newKind: topic == TalkTopic.howToAdd ? talk.kind : null,
        );
    }
  }

  List<AssistantSuggestion> _examples(AssistantLanguage language) => [
        for (final text in const [TalkText.askCount, TalkText.askHowToAdd])
          AssistantSuggestion(
              AssistantTalk.text(text, language)!, AssistantTopic.command),
        AssistantSuggestion(
            language.text(AssistantText.askHealth), AssistantTopic.command),
      ];

  /// How many records there are, in all and of every type.
  AssistantReply _countReply(AssistantLanguage language,
      {bool isList = false}) {
    if (titles.isEmpty) {
      final text = AssistantTalk.text(TalkText.empty, language);
      if (text != null) return AssistantReply(text, offersNew: true);
    }
    final types = <String, int>{};
    for (final title in titles) {
      final name = categoryNameFor(title.catId).trim();
      types[name] = (types[name] ?? 0) + 1;
    }
    final names = types.keys.where((name) => name.isNotEmpty).toList()
      ..sort((a, b) => types[b]!.compareTo(types[a]!));
    final heading = AssistantTalk.text(TalkText.perType, language);
    return AssistantReply(
      [
        language.text(AssistantText.count, {
          'n': titles.length,
          'p': insights.auditReport.total,
        }),
        if (names.isNotEmpty) ...[
          '',
          if (heading != null) heading,
          for (final name in names) '•  $name: ${types[name]}',
        ],
      ].join('\n'),
      records: [
        if (isList)
          for (final title in titles.take(_maxRecords))
            AssistantRecord(title: title, note: categoryNameFor(title.catId)),
      ],
    );
  }

  AssistantReply answerTopic(AssistantTopic topic) {
    switch (topic) {
      case AssistantTopic.health:
        return _healthReply();
      case AssistantTopic.weak:
        return _issuesReply(weak: true);
      case AssistantTopic.reused:
        return _issuesReply(weak: false);
      case AssistantTopic.expiring:
        return _expiringReply();
      case AssistantTopic.backup:
        return _backupReply();
      case AssistantTopic.twoFactor:
        return _twoFactorReply();
      case AssistantTopic.count:
        return _countReply(language);
      case AssistantTopic.strongPassword:
        return AssistantReply(_text(AssistantText.strong),
            action: AssistantAction.openGenerator);
      case AssistantTopic.privacy:
        return AssistantReply(_text(AssistantText.privacy));
      case AssistantTopic.forgotPasscode:
        return AssistantReply(_text(AssistantText.forgot),
            action: AssistantAction.openSettings,
            settingRow: 'change_passcode_setting');
      case AssistantTopic.appLock:
        return AssistantReply(_text(AssistantText.lock),
            action: AssistantAction.openSettings);
      case AssistantTopic.command:
      case AssistantTopic.findRecord:
        return AssistantReply(_text(AssistantText.findHelp));
      case AssistantTopic.help:
        return AssistantReply(
            '${_text(AssistantText.help)} ${_text(AssistantText.canChange)}');
    }
  }

  AssistantReply _healthReply() {
    final audit = insights.auditReport;
    const advice = {
      VaultChecklistAction.biometrics: AssistantText.turnOnBiometrics,
      VaultChecklistAction.screenSecurity: AssistantText.turnOnScreenSecurity,
      VaultChecklistAction.passwordAudit: AssistantText.replacePasswords,
      VaultChecklistAction.backup: AssistantText.makeBackup,
    };
    final todo = [
      for (final item in insights.checklist)
        if (!item.completed &&
            (item.action != VaultChecklistAction.passwordAudit ||
                audit.hasIssues))
          item,
    ];
    final passwords = audit.total == 0
        ? _text(AssistantText.noPasswords)
        : audit.hasIssues
            ? _text(AssistantText.issues,
                {'w': audit.weakCount, 'd': audit.duplicateCount})
            : _text(AssistantText.allGood);
    final next = todo.isEmpty
        ? _text(AssistantText.nothingToDo)
        : '${_text(AssistantText.toImprove)}\n${todo.map((item) => '•  ${_text(advice[item.action]!)}').join('\n')}';
    return AssistantReply(
      '${_text(AssistantText.score, {'n': insights.healthScore})} '
      '$passwords\n\n$next',
      action: AssistantAction.openSettings,
      settingRow: todo.isEmpty ? null : settingRowFor(todo.first.action),
    );
  }

  /// Field names stay as saved, and only English explains them further.
  String _note(String fieldName, String inEnglish, [String? date]) =>
      language == AssistantLanguage.english
          ? '$fieldName: $inEnglish'
          : [fieldName, if (date != null) date].join(': ');

  AssistantReply _issuesReply({required bool weak}) {
    final issues = insights.auditReport.issues
        .where((i) => weak ? i.isWeak : i.isDuplicate)
        .toList();
    if (insights.auditReport.total == 0) {
      return AssistantReply(_text(AssistantText.noPasswords));
    }
    if (issues.isEmpty) {
      return AssistantReply(
          _text(weak ? AssistantText.noWeak : AssistantText.noReused));
    }
    return AssistantReply(
      _text(weak ? AssistantText.weak : AssistantText.reused),
      records: [
        for (final issue in issues)
          if (_titleById(issue.titleId) != null)
            AssistantRecord(
              title: _titleById(issue.titleId)!,
              note:
                  _note(issue.fieldName, weak ? issue.strengthLabel : 'reused'),
            ),
      ],
    );
  }

  AssistantReply _expiringReply() {
    if (insights.expiringItems.isEmpty) {
      return AssistantReply(_text(AssistantText.noExpiring,
          {'n': VaultInsightsService.expiryLookaheadDays}));
    }
    return AssistantReply(
      _text(AssistantText.attention),
      records: [
        for (final item in insights.expiringItems)
          if (_titleById(item.titleId) != null)
            AssistantRecord(
              title: _titleById(item.titleId)!,
              note: _note(item.fieldName, item.statusLabel,
                  DateFormat('dd-MM-yyyy').format(item.expiryDate)),
            ),
      ],
    );
  }

  AssistantReply _backupReply() {
    final days = insights.daysSinceBackup;
    return AssistantReply(
      days == null
          ? _text(AssistantText.noBackup)
          : _text(
              insights.hasBackupReminder
                  ? AssistantText.oldBackup
                  : AssistantText.freshBackup,
              {'n': days}),
      action: AssistantAction.openBackup,
    );
  }

  AssistantReply _twoFactorReply() {
    if (insights.totpItems.isEmpty) {
      return AssistantReply(_text(AssistantText.noTwoFactor));
    }
    return AssistantReply(
      _text(AssistantText.twoFactor),
      records: [
        for (final item in insights.totpItems)
          if (_titleById(item.titleId) != null)
            AssistantRecord(title: _titleById(item.titleId)!, note: '2FA'),
      ],
    );
  }

  /// [typed] are the words that led to [found]. A name that only sounds or looks
  /// like them is called the closest match.
  AssistantReply _foundReply(List<TitleModel> found, {List<String>? typed}) {
    final shown = found.take(_maxRecords).toList();
    final name = found.first.titleName?.trim() ?? '';
    final text = found.length == 1 && name.isNotEmpty
        ? _text(
            typed == null || _isTyped(found.first, typed)
                ? AssistantText.found
                : AssistantText.closest,
            {'name': name})
        : found.length > shown.length
            ? _text(
                AssistantText.foundTop, {'n': found.length, 'k': shown.length})
            : _text(AssistantText.foundMany, {'n': found.length});
    return AssistantReply(
      text,
      records: [
        for (final title in shown)
          AssistantRecord(
            title: title,
            note: categoryNameFor(title.catId),
            fields: fieldsOf(title.titleId, descriptions),
          ),
      ],
    );
  }

  bool _isTyped(TitleModel title, List<String> typed) {
    final name = FoldedText.of(title.titleName ?? '');
    return typed.any((word) => word.length > 1 && name.contains(word)) ||
        _wordsOf(title).any((word) =>
            word.length > 1 && typed.any((other) => other.startsWith(word)));
  }

  /// The filled-in values of a record, with secrets marked as sensitive.
  static List<AssistantField> fieldsOf(
      String? titleId, List<DescriptionModel> descriptions) {
    if (titleId == null) return const [];
    final fields = <AssistantField>[];
    for (final item in descriptions) {
      if (item.titleId != titleId) continue;
      final value = (item.value?.text ?? '').trim();
      final type = (item.subFieldType ?? '').trim();
      // Photos and 2FA secrets belong on the record screen.
      if (value.isEmpty || value == 'null' || type == '5' || type == '11') {
        continue;
      }
      final name = (item.subName ?? '').trim();
      final lower = name.toLowerCase();
      if (lower.contains('2fa') || lower.contains('totp')) continue;
      fields.add(AssistantField(
        name: name.isEmpty ? 'Value' : name,
        value: value,
        isSensitive: VaultInsightsService.isPasswordField(item) ||
            (type != '4' &&
                (const [
                      'cvv',
                      'cvc',
                      'secret',
                      'key',
                      'number',
                      'otp',
                      'code',
                      'seed',
                      'phrase',
                      'recovery',
                      'aadhaar',
                      'aadhar'
                    ] //
                        .any(lower.contains) ||
                    RegExp(r'\b(?:no|num|pan)\b').hasMatch(lower))),
      ));
    }
    return fields;
  }

  TitleModel? _titleById(String titleId) {
    for (final title in titles) {
      if (title.titleId == titleId) return title;
    }
    return null;
  }

  /// Records whose whole name appears in the question, whichever script it is
  /// typed in.
  List<TitleModel> _titlesNamedIn(
      String question, List<String> typed, Set<String> fillers) {
    final folded = FoldedText.of(question);
    return titles.where((title) {
      final name = FoldedText.of(title.titleName ?? '').trim();
      // Chinese, Japanese and Thai have no spaces around a name.
      if (language.isUnspaced &&
          name.length > 1 &&
          !RegExp(r'^[\x00-\x7F]*$').hasMatch(name) &&
          folded.contains(name)) return true;
      final words = _wordsOf(title)
          .where((w) => !_fillerWords.contains(w) && !fillers.contains(w))
          .toList();
      return words.isNotEmpty &&
          (words.every((word) =>
                  typed.any((t) => t == word || _isSameSound(t, word))) ||
              typed.any((t) => _isSameSound(t, words.join())));
    }).toList();
  }

  List<TitleModel> _findTitles(List<String> searchWords) {
    if (searchWords.isEmpty) return const [];
    final scored = <MapEntry<TitleModel, double>>[];
    final categories = {
      for (final id in {for (final title in titles) title.catId})
        id: _words(categoryNameFor(id)),
    };
    for (final title in titles) {
      final nameWords = _wordsOf(title);
      final categoryWords = categories[title.catId]!;
      double score = 0;
      for (final word in searchWords) {
        double best = 0;
        for (final name in nameWords) {
          best = math.max(best, _similarity(word, name));
        }
        if (best == 0 && word.length >= 3 && categoryWords.contains(word)) {
          best = 0.5;
        }
        score += best;
      }
      if (score > 0) scored.add(MapEntry(title, score));
    }
    if (scored.isEmpty) return const [];
    scored.sort((a, b) {
      final byScore = b.value.compareTo(a.value);
      if (byScore != 0) return byScore;
      final aOpened = int.tryParse(a.key.openedCount ?? '0') ?? 0;
      final bOpened = int.tryParse(b.key.openedCount ?? '0') ?? 0;
      return bOpened.compareTo(aOpened);
    });
    // Drop much weaker matches once there is a clear one.
    final cutoff = scored.first.value / 2;
    return [
      for (final entry in scored)
        if (entry.value >= cutoff) entry.key,
    ];
  }

  /// 3 for the same word, less for a prefix, part or small typing mistake.
  double _similarity(String typed, String name) {
    if (typed == name) return 3;
    if (_isSameSound(typed, name)) return 2.5;
    if (typed.length >= 2 && name.startsWith(typed)) return 2;
    if (typed.length >= 3 && name.contains(typed)) return 1.5;
    if (name.length >= 4 && typed.startsWith(name)) return 1.5;
    final allowed = typed.length >= 7 ? 2 : (typed.length >= 4 ? 1 : 0);
    if (allowed > 0 &&
        name.length >= 4 &&
        (typed.length - name.length).abs() <= allowed &&
        SecretWords.editDistance(typed, name) <= allowed) {
      return 1;
    }
    return 0;
  }
}
