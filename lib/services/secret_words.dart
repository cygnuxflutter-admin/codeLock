import 'dart:math' as math;

/// What a word such as "password" or "cvv" announces.
enum SecretKind { password, pin, cardCode, other }

/// Such a word and where it stands in the text.
class SecretWord {
  final SecretKind kind;
  final int start, end;

  const SecretWord(this.kind, this.start, this.end);
}

/// Finds the words that announce a secret, in English, Hindi and Gujarati and
/// with common typing mistakes.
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
        r'pass\s?words?|pass\s?codes?|pass\s?phrases?|pass\s?keys?|pass|'
        r'p[@a4]s?[s$5]\s?w[o0]?r?d|pwd|pswd|pswrd|pwrd|psw|pword|pw|p[./]w|'
        r'पासवर्ड|पासवर्ड़|पासकोड|પાસવર્ડ|પાસવડ|પાસકોડ'),
    SecretKind.pin: _words(
        r'(?:(?:atm|upi|card|security)\s+)?(?:[mt][\s-]?pin|pin)(?:\s?(?:code|number|no))?|'
        r'पिन|एमपिन|પિન|એમપિન'),
    SecretKind.cardCode: _words(
        r'(?:cvv2(?!\d)|cvc2(?!\d)|cvv|ccv|cvc|cvn|security\s+code)(?:\s+(?:code|number|no))?|'
        r'सीवीवी|સીવીવી'),
    SecretKind.other:
        _words(r'otp|totp|2fa|secrets?(?:\s+(?:key|code|answer))?|'
            r'(?:recovery|backup|seed)\s+(?:code|key|phrase|words?)|seed|'
            r'combination|private\s+key|security\s+answer|authenticator\s+key|'
            // "house key" is a name, "key 4821" is not.
            r'(?:key|code)(?=\s*(?:is\s|[:=])?\s*\S*\d)|'
            r'ओटीपी|ઓટીપી'),
  };

  static final _longWord = _words(r'p[a-z]{5,9}');

  /// Every secret word in [text], in order and without overlaps.
  static List<SecretWord> find(String text) {
    final found = [
      for (final entry in _patterns.entries)
        for (final match in entry.value.allMatches(text))
          SecretWord(entry.key, match.start, match.end),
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

  static bool _isMisspelt(String word) =>
      !word.contains('port') &&
      !word.contains('book') &&
      (editDistance(word, 'password') <= 2 ||
          editDistance(word, 'passcode') <= 2);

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
