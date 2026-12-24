import 'dart:math' as math;

import 'package:code_lock/services/assistant_language.dart';
import 'package:code_lock/services/folded_text.dart';

/// What a word such as "password" or "cvv" announces.
enum SecretKind { password, pin, cardCode, other }

/// Such a word and where it stands in the text.
class SecretWord {
  final SecretKind kind;
  final int start, end;

  const SecretWord(this.kind, this.start, this.end);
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

  static RegExp _words(String pattern) => RegExp('$_before(?:$pattern)$_after',
      caseSensitive: false, unicode: true);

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
  };

  static RegExp _wordsAbout(AssistantWord about) {
    // By word, because the longest has to come first.
    final spaced = <String, String>{}, unspaced = <String, String>{};
    for (final language in AssistantLanguage.all) {
      for (final entry in language.wordsAbout(about)) {
        final word = entry.key;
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
          final ending = entry.value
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

  /// Every secret word in [text], in order and without overlaps.
  static List<SecretWord> find(String text) {
    final folded = FoldedText(text);
    final found = [
      for (final entry in _patterns.entries)
        for (final match in entry.value.allMatches(text))
          SecretWord(entry.key, match.start, match.end),
      for (final entry in _otherLanguages.entries)
        for (final match in entry.value.allMatches(folded.text))
          SecretWord(entry.key, folded.originalAt(match.start),
              folded.originalAt(match.end)),
      for (final match in _longWord.allMatches(text))
        if (_isMisspelt(match.group(0)!.toLowerCase()))
          SecretWord(SecretKind.password, match.start, match.end),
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
