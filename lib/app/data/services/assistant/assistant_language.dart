import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:code_lock/app/data/services/assistant/languages/east_asia.dart';
import 'package:code_lock/app/data/services/assistant/languages/eastern_europe.dart';
import 'package:code_lock/app/data/services/assistant/languages/indian_main.dart';
import 'package:code_lock/app/data/services/assistant/languages/middle_east_and_islands.dart';
import 'package:code_lock/app/data/services/assistant/languages/south_asia.dart';
import 'package:code_lock/app/data/services/assistant/languages/western_europe.dart';
import 'package:code_lock/app/data/services/assistant/folded_text.dart';

/// Everything the assistant can say. Each language has a line for every one.
enum AssistantText {
  askHealth,
  askWeak,
  askReused,
  askExpiring,
  askBackup,
  askStrong,
  askPrivacy,
  askFind,
  found,
  foundMany,
  foundTop,
  notFound,
  findHelp,
  help,
  count,
  strong,
  privacy,
  forgot,
  lock,
  score,
  noPasswords,
  issues,
  allGood,
  nothingToDo,
  toImprove,
  turnOnBiometrics,
  turnOnScreenSecurity,
  replacePasswords,
  makeBackup,
  noWeak,
  noReused,
  weak,
  reused,
  noExpiring,
  attention,
  noBackup,
  oldBackup,
  freshBackup,
  noTwoFactor,
  twoFactor,
  canAdd,
  newType,
  chooseType,
  filled,
  unclearSecret,
  nameWarning,
  noField,
  checkFirst,
  checkAndSave,
  chooseTheType,
  chooseAnother,
  add,
  saved,
  cleared,
  openBackup,
  openGenerator,
  openSettings,
  closest,
  setAsk,
  setSame,
  setUnclear,
  needPasscode,
  setDone,
  undo,
  undone,
  undoLost,
  change,
  on,
  off,
  ownScreen,
  openScreen,
  editAsk,
  editWhich,
  editOpen,
  noDelete,
  delAsk,
  delWhich,
  delDone,
  delButton,
  canChange,
  xTheme,
  xColor,
  xText,
  xScreen,
  xLock,
  xClip,
  xFinger,
  xAutofill, //
}

/// What a word that the assistant understands is about.
enum AssistantWord {
  filler,
  add,
  user,
  password,
  pin,
  forgot,
  reused,
  weak,
  expiring,
  backup,
  strong,
  privacy,
  health,
  count,
  lock,
  hello,

  // Only for commands, see [AssistantLanguage.hitsIn].
  edit,
  delete,
  turnOn,
  turnOff,
  bigger,
  smaller,
  dark,
  light,
  theme,
  color,
  textSize,
  screenshot,
  autoLock,
  clipboard,
  finger,
  passcode,
  language,
  autofill,
  negation,
  seconds,

  /// Small words of a command, such as "make" and "set".
  also, //
}

/// A word of a question, folded, and where it stands in the question.
class WordToken {
  final String text;
  final int start, end;

  const WordToken(this.text, this.start, this.end);
}

/// One or more words, from token [start] up to [end], that a language knows.
class WordHit {
  final int start, end;
  final Set<AssistantWord> about;

  /// Typed with the same accents as in the word list.
  final bool isExact;

  const WordHit(this.start, this.end, this.about, this.isExact);
}

class _Phrase {
  _Phrase(this.raw, this.isPrefix, this.about)
      : words = AssistantLanguage._runs(FoldedText.of(raw))
            .map((match) => match.group(0)!)
            .toList();

  final String raw;
  final List<String> words;
  final AssistantWord about;

  /// Also stands for every word that starts with it.
  final bool isPrefix;
}

/// The assistant's wording in one language, and the words it understands there.
///
/// All languages are part of the app, so nothing is downloaded or sent. Each one
/// is a text with a line for its code, its name, every [AssistantText] and every
/// [AssistantWord]. Words are divided by commas, and `*` stands for any ending.
class AssistantLanguage {
  AssistantLanguage._(this.code, this.name, this._texts, List<_Phrase> phrases)
      : _phrases = [
          for (final phrase in phrases)
            if (phrase.about.index < AssistantWord.edit.index) phrase,
        ],
        _commandPhrases = phrases;

  factory AssistantLanguage.parse(String source) {
    final lines = {
      for (final line in source.trim().split('\n'))
        line.substring(0, line.indexOf(': ')):
            line.substring(line.indexOf(': ') + 2).trim(),
    };
    return AssistantLanguage._(
      lines['code']!,
      lines['name']!,
      {for (final text in AssistantText.values) text: lines[text.name]!},
      [
        for (final about in AssistantWord.values)
          for (final word in lines['words.${about.name}']!.split(','))
            _Phrase(word.replaceAll('*', ''), word.endsWith('*'), about),
      ]..sort((a, b) => b.words.length.compareTo(a.words.length)),
    );
  }

  final String code;
  final String name;
  final Map<AssistantText, String> _texts;

  /// Longest first.
  final List<_Phrase> _phrases;

  /// The same with the words for commands. They are kept apart, so they change
  /// nothing about finding and adding records.
  final List<_Phrase> _commandPhrases;

  @visibleForTesting
  List<String> commandWords(AssistantWord about) => [
        for (final phrase in _commandPhrases)
          if (phrase.about == about) phrase.words.join(' '),
      ];

  /// Command words that may have an ending. The others decide what happens, so
  /// they must be exactly as listed: "kapatma" is not "kapat".
  static const _endingAllowed = {
    AssistantWord.theme,
    AssistantWord.color,
    AssistantWord.textSize,
    AssistantWord.screenshot,
    AssistantWord.autoLock,
    AssistantWord.clipboard,
    AssistantWord.finger,
    AssistantWord.passcode,
    AssistantWord.language,
    AssistantWord.autofill,
  };

  static final List<AssistantLanguage> all = [
    for (final source in const [
      ...indianMain,
      ...westernEurope,
      ...southAsia,
      ...middleEastAndIslands,
      ...eastAsia,
      ...easternEurope,
    ])
      AssistantLanguage.parse(source),
  ];

  static final AssistantLanguage english =
      all.firstWhere((language) => language.code == 'en');

  bool get isRightToLeft => const {'ar', 'fa', 'he', 'ur'}.contains(code);

  /// Written without spaces between words.
  late final bool isUnspaced =
      const {_Script.han, _Script.kana, _Script.thai}.contains(_script);

  bool get isLatin => _script == _Script.latin;

  late final _Script _script = _scriptOf(_texts[AssistantText.askHealth]!);

  /// [values] fill the places in braces and are shown exactly as they are.
  String text(AssistantText text, [Map<String, Object> values = const {}]) =>
      _texts[text]!.replaceAllMapped(
          RegExp(r'\{(\w+)\}'), (place) => '${values[place.group(1)!] ?? ''}');

  /// The words of one kind, folded, and whether any ending may follow.
  Iterable<MapEntry<String, bool>> wordsAbout(AssistantWord about) =>
      _phrases.where((phrase) => phrase.about == about).map((phrase) =>
          MapEntry(FoldedText.of(phrase.raw).trim(), phrase.isPrefix));

  // ---------------------------------------------------------------- reading

  static final _run = RegExp(
      r'[\p{Script=Latin}\p{N}]+|(?:(?![\p{Script=Latin}\p{N}])[\p{L}\p{M}])+',
      unicode: true);

  /// Words, also divided where the script changes, as in "Gmailનો".
  static Iterable<Match> _runs(String folded) => _run.allMatches(folded);

  List<WordToken> tokensOf(String question, {bool isCommand = false}) {
    final phrases = isCommand ? _commandPhrases : _phrases;
    final folded = FoldedText(question);
    final tokens = <WordToken>[];
    for (final run in _runs(folded.text)) {
      final word = run.group(0)!;
      var from = 0;
      void add(int to) {
        if (to > from) {
          tokens.add(WordToken(
              word.substring(from, to),
              folded.originalAt(run.start + from),
              folded.originalAt(run.start + to)));
        }
        from = to;
      }

      if (isUnspaced && _scriptOf(word) != _Script.latin) {
        // Known words divide the run.
        var at = 0;
        while (at < word.length) {
          var length = 0;
          for (final phrase in phrases) {
            if (phrase.words.length == 1 &&
                phrase.words.first.length > length &&
                word.startsWith(phrase.words.first, at)) {
              length = phrase.words.first.length;
            }
          }
          if (length > 0) {
            add(at);
            add(at + length);
            at += length;
          } else {
            at++;
          }
        }
      }
      add(word.length);
    }
    return tokens;
  }

  /// The known words among [tokens], longest first and without overlaps.
  List<WordHit> hitsIn(List<WordToken> tokens,
      {String? question, bool isCommand = false}) {
    final hits = <WordHit>[];
    var at = 0;
    while (at < tokens.length) {
      final about = <AssistantWord>{};
      var length = 0;
      var isExact = false;
      for (final phrase in isCommand ? _commandPhrases : _phrases) {
        if (phrase.words.length < length) break;
        if (!_matches(phrase, tokens, at)) continue;
        length = phrase.words.length;
        about.add(phrase.about);
        isExact = isExact ||
            question != null &&
                question
                        .substring(
                            tokens[at].start, tokens[at + length - 1].end)
                        .trim()
                        .toLowerCase() ==
                    phrase.raw;
      }
      if (length > 0) hits.add(WordHit(at, at + length, about, isExact));
      at += length == 0 ? 1 : length;
    }
    return hits;
  }

  static final _arabicStart = RegExp(r'^(?:[وفبلك]?ال|[وفبلك])');
  static final _hebrewStart = RegExp(r'^[ובלמשהכ]{1,2}');

  bool _matches(_Phrase phrase, List<WordToken> tokens, int at) {
    final words = phrase.words;
    if (words.isEmpty || at + words.length > tokens.length) return false;
    for (var i = 0; i < words.length - 1; i++) {
      if (tokens[at + i].text != words[i]) return false;
    }
    final typed = tokens[at + words.length - 1].text, word = words.last;
    if (typed == word || phrase.isPrefix && typed.startsWith(word)) return true;
    if (phrase.about == AssistantWord.add ||
        isUnspaced ||
        phrase.about.index >= AssistantWord.edit.index &&
            !_endingAllowed.contains(phrase.about)) return false;
    final extra = typed.length - word.length;
    switch (_script) {
      case _Script.latin:
        return false;
      case _Script.arabic:
      case _Script.hebrew:
        // "and", "the", "to" and such are part of the word.
        return words.length == 1 &&
            word.length >= 3 &&
            extra > 0 &&
            typed.replaceFirst(
                    _script == _Script.arabic ? _arabicStart : _hebrewStart,
                    '') ==
                word;
      case _Script.hangul:
        return word.length >= 2 && extra <= 2 && typed.startsWith(word);
      default:
        // Endings such as "નો" and "ের" are written on to the word.
        return word.length >= 4 && extra <= 3 && typed.startsWith(word);
    }
  }

  // --------------------------------------------------------------- choosing

  /// The language [question] is in, or [current] when it does not tell.
  ///
  /// Words in [names], such as the names of records, tell nothing. [phone] is
  /// the language of the phone and decides between languages that share a word.
  static AssistantLanguage of(String question,
      {required AssistantLanguage current,
      Set<String> names = const {},
      String? phone}) {
    final script = _scriptOf(question);
    final candidates = all
        .where((language) =>
            language._script == script ||
            script == _Script.han && language._script == _Script.kana)
        .toList();
    if (candidates.isEmpty) return current;

    int rank(AssistantLanguage language) => language == current
        ? 0
        : language.code == phone
            ? 1
            : language == english
                ? 2
                : 3;
    var best = candidates.first;
    double bestScore = -1;
    for (final language in candidates) {
      final score = language._score(question, names);
      if (score > bestScore ||
          score == bestScore && rank(language) < rank(best)) {
        best = language;
        bestScore = score;
      }
    }
    // One small word, such as "la", can be anything.
    if (bestScore < 2 &&
        (script == _Script.latin || candidates.contains(current))) {
      return current;
    }
    return best;
  }

  double _score(String question, Set<String> names) {
    final tokens = tokensOf(question);
    double score = 0;
    for (final hit in hitsIn(tokens, question: question)) {
      final typed = tokens.sublist(hit.start, hit.end);
      if (typed.every((token) => names.contains(token.text))) continue;
      final isFiller =
          hit.about.length == 1 && hit.about.first == AssistantWord.filler;
      final length =
          typed.fold<int>(0, (sum, token) => sum + token.text.length);
      score += isFiller ? (length < 3 ? 0.5 : 1) : 2;
      if (hit.isExact) score += 0.25;
    }
    return score + _commandScore(question, names);
  }

  /// The same for words that only commands use, such as "dark mode".
  double _commandScore(String question, Set<String> names) {
    final tokens = tokensOf(question, isCommand: true);
    double score = 0;
    for (final hit in hitsIn(tokens, question: question, isCommand: true)) {
      final typed = tokens.sublist(hit.start, hit.end);
      final isSmall = hit.about.every(const {
        AssistantWord.filler,
        AssistantWord.also,
        AssistantWord.negation
      }.contains);
      // Those were counted already. "On" is a small word, but also a command.
      final isCounted = hit.about.any((word) =>
          word.index < AssistantWord.edit.index &&
          (isSmall || word != AssistantWord.filler));
      if (isCounted || typed.every((token) => names.contains(token.text))) {
        continue;
      }
      score += isSmall ? 0.5 : 2;
      if (hit.isExact) score += 0.25;
    }
    return score;
  }

  /// The script of [text]. Latin names between other letters do not count.
  static _Script _scriptOf(String text) {
    final counts = <_Script, int>{};
    for (final unit in text.codeUnits) {
      final script = _scriptOfUnit(unit);
      if (script != null) counts[script] = (counts[script] ?? 0) + 1;
    }
    if (counts.containsKey(_Script.kana)) return _Script.kana;
    counts.remove(_Script.latin);
    if (counts.isEmpty) return _Script.latin;
    return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  static _Script? _scriptOfUnit(int unit) {
    if (unit < 0x370) return _Script.latin;
    for (final range in _ranges.entries) {
      if (unit >= range.value[0] && unit <= range.value[1]) return range.key;
    }
    return null;
  }

  static const _ranges = {
    _Script.greek: [0x370, 0x3FF],
    _Script.cyrillic: [0x400, 0x52F],
    _Script.hebrew: [0x590, 0x5FF],
    _Script.arabic: [0x600, 0x6FF],
    _Script.devanagari: [0x900, 0x97F],
    _Script.bengali: [0x980, 0x9FF],
    _Script.gurmukhi: [0xA00, 0xA7F],
    _Script.gujarati: [0xA80, 0xAFF],
    _Script.tamil: [0xB80, 0xBFF],
    _Script.telugu: [0xC00, 0xC7F],
    _Script.kannada: [0xC80, 0xCFF],
    _Script.malayalam: [0xD00, 0xD7F],
    _Script.thai: [0xE00, 0xE7F],
    _Script.kana: [0x3041, 0x30FF],
    _Script.han: [0x4E00, 0x9FFF],
    _Script.hangul: [0xAC00, 0xD7A3],
  };
}

enum _Script {
  latin,
  greek,
  cyrillic,
  hebrew,
  arabic,
  devanagari,
  bengali,
  gurmukhi,
  gujarati,
  tamil,
  telugu,
  kannada,
  malayalam,
  thai,
  kana,
  han,
  hangul, //
}
