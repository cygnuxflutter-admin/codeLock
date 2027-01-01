import 'dart:math' as math;

import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/data/services/assistant/folded_text.dart';
import 'package:code_lock/app/data/services/assistant/plain_text.dart';

/// What a word such as "password" or "cvv" announces.
enum SecretKind { password, pin, cardCode, other }

/// Such a word and where it stands in the text.
class SecretWord {
  final SecretKind kind;
  final int start, end;

  /// In neither English, Hindi nor Gujarati. It can be a name there, such as
  /// "Sandi".
  final bool isForeign;

  const SecretWord(this.kind, this.start, this.end, {this.isForeign = false});
}

/// Finds the words that announce a secret: in English, Hindi and Gujarati with
/// common typing mistakes, and in every other language of the assistant.
///
/// Record names are not encrypted and the chat shows what was asked, so what
/// follows such a word must stay out of both.
class SecretWords {
  SecretWords._();

  static const _before = r'(?<![\p{L}\p{M}\p{N}])';
  static const _after = r'(?![\p{L}\p{M}])';

  /// Chinese, Japanese, Korean and Thai write "PIN" without a space next to it.
  static const _unspaced =
      r'[\u0E00-\u0E7F\u3041-\u30FF\u4E00-\u9FFF\uAC00-\uD7A3]';

  static RegExp _words(String pattern) => RegExp(
      '(?<!(?!$_unspaced)[\\p{L}\\p{M}\\p{N}])(?:$pattern)'
      '(?!(?!$_unspaced)[\\p{L}\\p{M}])',
      caseSensitive: false,
      unicode: true);

  static final Map<SecretKind, RegExp> _patterns = {
    SecretKind.password: _words(
        r'(?:network|security|wpa2?)\s+key|(?<=wi-?fi\s+)key|psk|'
        r'pass\s?words?|pass\s?codes?|pass\s?phrases?|pass\s?keys?|'
        // Not a bus pass.
        r'(?<!(?:bus|metro|train|rail|season|gate|entry|travel|toll|event|'
        r'parking|boarding|gym|park|day|monthly|visitor|zoo)\s+)pass|'
        r'p[@a4]s?[s$5]\s?w[o0]?r?d|pwd|pswd|pswrd|pwrd|psw|pword|pw|p[./]w|'
        r'पास्?\s?वर्?ड़?|पास्?कोड|પાસ્?\s?વર?્?ડ|પાસ્?કોડ'),
    SecretKind.pin: _words(
        r'(?:(?:atm|upi|card|security)\s+)?(?:[mt][\s-]?pinn?|pinn?)(?:\s?(?:code|number|no))?|'
        r'(?:एम\s?)?प[िी]न|(?:એમ\s?)?પ[િી]ન'),
    SecretKind.cardCode: _words(
        r'(?:cvv2(?!\d)|cvc2(?!\d)|cvv|ccv|cvc|cvn|cv(?=\s*[:=]?\s*\d{3,4}(?!\d))|security\s+code)(?:\s+(?:code|number|no))?|'
        r'सीवीवी|સીવીવી'),
    SecretKind.other: _words(
        r'otp|totp|2fa|puk|secrets?(?:\s+(?:key|code|answer))?|'
        r'(?:recovery|backup|seed)\s+(?:code|key|phrase|words?)|seed|'
        r'combination|private\s+key|security\s+answer|authenticator\s+key|'
        // "house key" is a name, "key 4821" is not.
        r'(?:key|code|कोड|કોડ)(?=\s*(?:is\s|[:=])?\s*\S*\p{Nd})|'
        r'ओटीपी|ઓટીપી|(?:गुप्त|ગુપ્ત|स[िी]क्रेट|સ[િી]ક્રેટ)(?:\s+(?:कोड|नंबर|કોડ|નંબર))?'),
  };

  static final _longWord = _words(r'p[a-z]{4,9}');

  /// The words of the other languages, without accents.
  static final Map<SecretKind, RegExp> _otherLanguages = {
    SecretKind.password: _wordsAbout(AssistantWord.password),
    SecretKind.pin: _wordsAbout(AssistantWord.pin),
    // "code 4821", but not "código postal".
    SecretKind.other: RegExp(
        '$_before(?:codigo|codice|codi|kod|kode|koodi|cod|code\\s+\\p{L}+|код|קוד|رمز|كود)'
        '(?=\\s*(?:(?:is|es|e|est|ist|er|ar|jest)\\s|[:=])?\\s*\\S*\\p{Nd})'
        '|(?:代码|代碼|验证码|驗證碼|コード|코드)(?=[是はは는은:=\\s]*\\p{Nd})',
        unicode: true),
  };

  /// Short words that are also names or other words elsewhere. They count only
  /// in a question in their own language.
  static const _onlyInLanguage = {
    'mk': 'vi',
    'ww': 'nl',
    'contra': 'es',
    'nip': 'es',
    'пасс': 'ru',
  };

  static final Map<String, RegExp> _shortWords = {
    for (final entry in _onlyInLanguage.entries)
      entry.key: RegExp('$_before${entry.key}$_after', unicode: true),
  };

  /// Words of other languages that are common in English names.
  static bool isEnglishName(String word) => const {
        'sandi', 'clave', 'claves', 'parole', 'parola', 'mdp', 'senha', //
        'kod', 'kode', 'codi', 'cod',
      }.contains(FoldedText.of(word));

  /// Whether [word] is one of the short words, which are easily something else.
  static bool isShort(String word) =>
      _onlyInLanguage.containsKey(FoldedText.of(word));

  static final Set<String> _exactWords = {
    for (final language in AssistantLanguage.all)
      for (final about in const [AssistantWord.password, AssistantWord.pin])
        for (final entry in language.wordsAbout(about)) entry.key,
  };

  /// Whether [word] has an ending that no word list has, as in "şifresiyle",
  /// "with the password". Korean "는" and such only mark the word.
  static bool isInflected(String word) {
    final folded = FoldedText.of(word).trim();
    return !_exactWords.contains(folded) &&
        !_exactWords
            .contains(folded.replaceFirst(RegExp(r'(?<=[가-힣])[은는을를이가]$'), ''));
  }

  /// Languages the assistant does not speak, but takes for a related one.
  static const _otherPasswords = ['geslo', 'gesla', 'parool', 'slaptazodis'];

  /// Germanic languages join words, as in "Netflixpasswort".
  static final _joined = RegExp(
      r'(?<=[\p{L}]{2})(?:passwort|kennwort|wachtwoord|losenord|passord|'
      r'adgangskode|geheimzahl|password)'
      '$_after',
      unicode: true);

  static RegExp _wordsAbout(AssistantWord about) {
    // By word, because the longest has to come first.
    final spaced = <String, String>{
      if (about == AssistantWord.password)
        for (final word in _otherPasswords) word: word,
    };
    final unspaced = <String, String>{};
    for (final language in AssistantLanguage.all) {
      for (final entry in language.wordsAbout(about)) {
        final word = entry.key;
        if (_onlyInLanguage.containsKey(word)) continue;
        if (_patterns.values
            .any((pattern) => pattern.stringMatch(word) == word)) continue;
        final pattern = RegExp.escape(word).replaceAll(' ', r'\s+');
        if (language.isUnspaced) {
          // "ピン" is not the start of "ピンク".
          unspaced[word] = word.length > 2 || !RegExp(r'[ァ-ヿ]').hasMatch(word)
              ? pattern
              : '(?<![ァ-ヿ])$pattern(?![ァ-ヿ])';
        } else {
          // Other scripts write endings on to the word.
          final hasEnding =
              !RegExp(r'^[a-z]').hasMatch(word) && word.length > 3 ||
                  RegExp(r'^[가-힣]{2,}$').hasMatch(word);
          // "암호화폐" is a cryptocurrency.
          final ending = word == '암호'
              ? r'(?!화)[\p{L}\p{M}]{0,2}'
              : entry.value
                  ? r'[\p{L}\p{M}]*'
                  : hasEnding
                      ? r'[\p{L}\p{M}]{0,4}'
                      : '';
          spaced[word] = '$pattern$ending';
        }
      }
    }
    String longestFirst(Map<String, String> words) =>
        (words.keys.toList()..sort((a, b) => b.length.compareTo(a.length)))
            .map((word) => words[word])
            .join('|');
    // "and", "the" and "in" stand before the word in Arabic and Hebrew.
    return RegExp(
        '$_before(?:[وفبلكהובלמש]{0,2}|[وفبلك]?ال)(?:${longestFirst(spaced)})$_after'
        '|${longestFirst(unspaced)}',
        unicode: true);
  }

  /// Every secret word in [text], in order and without overlaps. [language] is
  /// the one of the question, and adds its short words.
  static List<SecretWord> find(String text, [AssistantLanguage? language]) {
    final folded = FoldedText(text), plain = PlainText(text);
    SecretWord inFolded(SecretKind kind, Match match) => SecretWord(
        kind, folded.originalAt(match.start), folded.originalAt(match.end),
        isForeign: true);
    final found = [
      for (final entry in _patterns.entries)
        for (final match in entry.value.allMatches(plain.text))
          SecretWord(
              entry.key, plain.starts[match.start], plain.starts[match.end]),
      for (final entry in _otherLanguages.entries)
        for (final match in entry.value.allMatches(folded.text))
          inFolded(entry.key, match),
      for (final match in _joined.allMatches(folded.text))
        inFolded(
            match.group(0)! == 'geheimzahl'
                ? SecretKind.pin
                : SecretKind.password,
            match),
      for (final entry in _onlyInLanguage.entries)
        if (entry.value == language?.code)
          for (final match in _shortWords[entry.key]!.allMatches(folded.text))
            inFolded(entry.key == 'nip' ? SecretKind.pin : SecretKind.password,
                match),
      for (final match in _longWord.allMatches(plain.text))
        if (_isMisspelt(match.group(0)!.toLowerCase()))
          SecretWord(SecretKind.password, plain.starts[match.start],
              plain.starts[match.end]),
    ]..sort((a, b) {
        final byStart = a.start.compareTo(b.start);
        return byStart != 0 ? byStart : b.end.compareTo(a.end);
      });
    final kept = <SecretWord>[];
    for (final word in found) {
      if (kept.isEmpty || word.start >= kept.last.end) kept.add(word);
    }
    return kept;
  }

  static bool _isMisspelt(String word) {
    if (word.contains('port') ||
        word.contains('book') ||
        word.contains('post')) {
      return false;
    }
    // "paswad" and "psswd" keep the consonants of "password".
    final consonants = word
        .replaceAll(RegExp('[aeiou]'), '')
        .replaceAllMapped(RegExp(r'(.)\1+'), (match) => match.group(1)!);
    return const {'pswrd', 'pswd', 'pswrds', 'pswds', 'pscd', 'pskd', 'pscds'}
            .contains(consonants) ||
        word.length >= 6 &&
            (editDistance(word, 'password') <= 2 ||
                editDistance(word, 'passcode') <= 2);
  }

  static final _email = RegExp(r'^[\w.+-]+@[\w-]+(?:\.[\w-]+)+$');
  static final _plate =
      RegExp(r'^[a-z]{2}-?\d{1,2}-?[a-z]{1,3}-?\d{4}$', caseSensitive: false);

  /// Whether [word] looks like a password although no word before it says so:
  /// letters and digits mixed, or an unusual symbol.
  static bool looksSecret(String word) {
    final core = word.replaceAll(RegExp(r'^[(¿¡]+|[.,;:)?؟،؛।。，！？、]+$'), '');
    if (_email.hasMatch(core) || _plate.hasMatch(core)) return false;
    final hasLetter = RegExp(r'\p{L}', unicode: true).hasMatch(core);
    final hasDigit = RegExp(r'\p{Nd}', unicode: true).hasMatch(core);
    final hasSymbol =
        RegExp(r"[^\p{L}\p{M}\p{N}\p{Cf}&.,;:'’()/+،؛।。，！？、：-]", unicode: true)
            .hasMatch(core);
    return core.length >= 6 && hasLetter && hasDigit ||
        core.length >= 5 && hasSymbol;
  }

  /// [text] with every word after the first that looks like a password hidden.
  static String hideLoose(String text) {
    var isFirst = true;
    return text.replaceAllMapped(RegExp(r'\S+'), (match) {
      final word = match.group(0)!;
      final isHidden = !isFirst && looksSecret(word);
      isFirst = false;
      return isHidden ? hidden : word;
    });
  }

  static const hidden = '••••';

  /// How many letters have to change to turn [a] into [b].
  static int editDistance(String a, String b) {
    var previous = List<int>.generate(b.length + 1, (i) => i);
    for (int i = 1; i <= a.length; i++) {
      final current = List<int>.filled(b.length + 1, i);
      for (int j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        current[j] = math.min(
          math.min(current[j - 1] + 1, previous[j] + 1),
          previous[j - 1] + cost,
        );
      }
      previous = current;
    }
    return previous[b.length];
  }
}
