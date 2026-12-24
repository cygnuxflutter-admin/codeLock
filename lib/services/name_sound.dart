/// Compares names across scripts by their consonants, so "ફેસબુક" and "فيسبوك"
/// find a record named "Facebook".
class NameSound {
  NameSound._(this._word, this._isLatin, this._shape)
      : _consonants = _shape
            .replaceAll('.', '')
            // "m" and "n" sound alike before "p" and "b".
            .replaceAll(RegExp('n(?=[pb])'), 'm')
            // "Sunrise" ends in the sound of "z".
            .replaceAll(RegExp(r'j$'), 's');

  factory NameSound.of(String foldedWord) {
    final isLatin = RegExp(r'^[a-z\d]+$').hasMatch(foldedWord);
    return NameSound._(
        foldedWord,
        isLatin,
        (isLatin ? _fromLatin(foldedWord) : _fromOther(foldedWord))
            .replaceAll(RegExp(r'\.+'), '.')
            // Doubled letters sound like one.
            .replaceAllMapped(
                RegExp(r'([a-z])\1+'), (match) => match.group(1)!));
  }

  final String _word;
  final bool _isLatin;

  /// The consonants with "." where vowels are, for example "f.sb.k".
  final String _shape;
  final String _consonants;

  late final bool _isTamil = RegExp(r'[\u0B80-\u0BFF]').hasMatch(_word);
  late final bool _isLoose =
      _isTamil || RegExp(r'[\u0590-\u06FF]').hasMatch(_word);

  /// The word said letter by letter: "એસબીઆઈ" is SBI.
  late final NameSound? _spelled = _isLatin && _word.length <= 5
      ? NameSound.of(_word.split('').map((l) => _letterNames[l] ?? '').join())
      : null;

  /// Whether both words, already folded, are one name in two scripts. [known]
  /// keeps what was worked out, for comparing many names.
  static bool isSame(String typed, String name,
      [Map<String, NameSound>? known]) {
    NameSound of(String word) =>
        known == null ? NameSound.of(word) : known[word] ??= NameSound.of(word);
    final a = of(typed), b = of(name);
    if (a._isLatin == b._isLatin) return false;
    final latin = a._isLatin ? a : b, other = a._isLatin ? b : a;
    final spelled = latin._spelled;
    return _matches(a, b, other) ||
        spelled != null && _matches(other, spelled, other);
  }

  /// [script] is the one of the two that is not in Latin letters.
  static bool _matches(NameSound a, NameSound b, NameSound script) {
    if (a._consonants.length < 3) {
      return a._consonants.length == 2 && a._shape == b._shape;
    }
    // Arabic, Hebrew and Tamil write p, b, f and v with the same few letters,
    // and Tamil also k and g, and t and d.
    String key(String text) {
      if (!script._isLoose) return text;
      final loose = text.replaceAll(RegExp('[pfv]'), 'b');
      return script._isTamil
          ? loose.replaceAll('j', 'k').replaceAll('d', 't')
          : loose;
    }

    final typed = key(a._consonants), name = key(b._consonants);
    // "ફેસબુકનો" has the word for "of" written on to the name.
    return typed == name ||
        typed.length == name.length + 1 &&
            name.length >= 3 &&
            typed.startsWith(name) &&
            'nmtr'.contains(typed[typed.length - 1]);
  }

  static const _letterNames = {
    'a': 'e', 'b': 'bi', 'c': 'si', 'd': 'di', 'e': 'i', 'f': 'ef', 'g': 'ji',
    'h': 'ech', 'i': 'ai', 'j': 'je', 'k': 'ke', 'l': 'el', 'm': 'em',
    'n': 'en', 'o': 'o', 'p': 'pi', 'q': 'kiu', 'r': 'ar', 's': 'es',
    't': 'ti', 'u': 'iu', 'v': 'vi', 'w': 'dabliu', 'x': 'eks', 'z': 'jed', //
  };

  static String _fromLatin(String word) => word
      .replaceAll('ph', 'f')
      .replaceAll(RegExp('sch|sh'), 's')
      .replaceAll('ck', 'k')
      .replaceAll('ch', '1')
      .replaceAll(RegExp('c(?=[eiy])'), 's')
      .replaceAll(RegExp('[cq]'), 'k')
      .replaceAll('1', 'c')
      .replaceAll('x', 'ks')
      .replaceAll('w', 'v')
      .replaceAll(RegExp('[gz]'), 'j')
      .replaceAll(RegExp('(?<!^)[hy]|^h'), '')
      .replaceAll(RegExp('[aeiou]'), '.')
      .replaceAll(RegExp('n(?=[pb])'), 'm');

  static String _fromOther(String word) {
    final sounds = StringBuffer();
    for (var i = 0; i < word.length; i++) {
      final unit = word.codeUnitAt(i);
      // The Indic blocks hold the same letters in the same order.
      final isIndic = unit >= 0x900 && unit < 0xD80;
      var sound = (isIndic ? _indic[unit & 0x7F] : _letters[word[i]]) ?? '';
      if (i == 0) sound = const {'و': 'v', 'ي': 'y'}[word[i]] ?? sound;
      if (i > 0 && sound == 'y' || sound == 'h') sound = '';
      sounds.write(sound);
    }
    return '$sounds'.replaceAll(RegExp('n(?=[pb])'), 'm');
  }

  /// By position in the Unicode block of the script.
  static final Map<int, String> _indic = {
    0x01: 'n', 0x02: 'n', //
    for (var vowel = 0x05; vowel <= 0x14; vowel++) vowel: '.',
    0x15: 'k', 0x16: 'k', 0x17: 'j', 0x18: 'j', 0x19: 'n', 0x1A: 'c',
    0x1B: 'c', 0x1C: 'j', 0x1D: 'j', 0x1E: 'n', 0x1F: 't', 0x20: 't',
    0x21: 'd', 0x22: 'd', 0x23: 'n', 0x24: 't', 0x25: 't', 0x26: 'd',
    0x27: 'd', 0x28: 'n', 0x29: 'n', 0x2A: 'p', 0x2B: 'f', 0x2C: 'b',
    0x2D: 'b', 0x2E: 'm', 0x2F: 'y', 0x30: 'r', 0x31: 'r', 0x32: 'l',
    0x33: 'l', 0x34: 'l', 0x35: 'v', 0x36: 's', 0x37: 's', 0x38: 's',
    0x39: 'h',
    for (var sign = 0x3E; sign <= 0x4C; sign++) sign: '.',
  };

  static final Map<String, String> _letters = {
    // Cyrillic
    ..._table({
      '.': 'аеиоуыэіїєюя', 'b': 'б', 'v': 'в', 'j': 'гжзґџ', 'd': 'дђ',
      'k': 'кќ', 'l': 'лљ', 'm': 'м', 'n': 'нњ', 'p': 'п', 'r': 'р',
      's': 'сшщ', 't': 'тћ', 'f': 'ф', 'c': 'чц', //
    }),
    // Greek
    ..._table({
      '.': 'αεηιουω', 'b': 'β', 'j': 'γζ', 'd': 'δ', 't': 'θτ', 'k': 'κχ',
      'l': 'λ', 'm': 'μ', 'n': 'ν', 'ks': 'ξ', 'p': 'π', 'r': 'ρ', 's': 'σ',
      'f': 'φ', 'ps': 'ψ', //
    }),
    // Arabic, Persian and Urdu
    ..._table({
      '.': 'اويےع', 'n': 'نں', 'b': 'ب', 'p': 'پ', 't': 'تثٹط',
      'j': 'جزذژغگظ', 'c': 'چ', 'k': 'كقخ', 'd': 'دضڈ', 'r': 'رڑ', 's': 'سشص',
      'f': 'ف', 'l': 'ل', 'm': 'م', 'v': 'ڤ', //
    }),
    // Hebrew
    ..._table({
      '.': 'אויע', 'b': 'ב', 'j': 'גז', 'd': 'ד', 't': 'טת', 'k': 'כךקח',
      'l': 'ל', 'm': 'מם', 'n': 'נן', 's': 'סשצץ', 'p': 'פף', 'r': 'ר', //
    }),
  };

  static Map<String, String> _table(Map<String, String> sounds) => {
        for (final entry in sounds.entries)
          for (final letter in entry.value.split('')) letter: entry.key,
      };
}
