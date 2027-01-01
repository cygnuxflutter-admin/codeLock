import 'package:code_lock/app/data/services/assistant/plain_text.dart';

/// Text in lower case, without accents and spelling variants, so "contrasena"
/// matches "contraseña" and "કમજોર" matches however its vowels were typed.
///
/// Every character remembers where it came from.
class FoldedText {
  FoldedText(String original) {
    final plain = PlainText(original);
    final folded = StringBuffer();
    for (var i = 0; i < plain.text.length; i++) {
      final unit = plain.text.codeUnitAt(i);
      if (_isDropped(unit)) continue;
      var letter = plain.text[i];
      letter = _table[letter] ?? letter.toLowerCase();
      letter = _table[letter] ?? letter;
      if (letter.length > 1 && letter.startsWith('i')) letter = 'i';
      for (var k = 0; k < letter.length; k++) {
        _starts.add(plain.starts[i]);
      }
      folded.write(letter);
    }
    _starts.add(original.length);
    text = folded.toString();
  }

  late final String text;
  final List<int> _starts = [];

  /// The position in the original text of position [at] in [text].
  int originalAt(int at) => _starts[at];

  static String of(String original) => FoldedText(original).text;

  static bool _isDropped(int unit) =>
      unit >= 0x0300 && unit <= 0x036F || // combining accents
      unit >= 0x064B && unit <= 0x0652 || // Arabic vowel marks
      unit == 0x0670 ||
      unit == 0x0640 ||
      unit >= 0x0591 && unit <= 0x05C7 && unit != 0x05BE || // Hebrew points
      const {0x093C, 0x09BC, 0x0A3C, 0x0ABC, 0x0CBC}.contains(unit); // nukta

  static final Map<String, String> _table = _makeTable();

  static Map<String, String> _makeTable() {
    const same = {
      'a': 'àáâãäåāăąạảấầẩẫậắằẳẵặ',
      'b': 'ḅ',
      'c': 'çćčĉ',
      'd': 'ďđð',
      'e': 'èéêëēėęěẹẻẽếềểễệ',
      'g': 'ğģĝ',
      'i': 'ìíîïīįıịỉĩ',
      'k': 'ķ',
      'l': 'ĺļľł',
      'n': 'ñńņňŋ',
      'o': 'òóôõöøōőọỏốồổỗộơớờởỡợ',
      'r': 'ŕřŗ',
      's': 'śšşșŝ',
      't': 'ťţț',
      'u': 'ùúûüūůűųụủũưứừửữự',
      'y': 'ýÿỳỵỷỹ',
      'z': 'źżž',
      // Greek and Cyrillic
      'α': 'ά', 'ε': 'έ', 'η': 'ή', 'ι': 'ίϊΐ', 'ο': 'ό', 'υ': 'ύϋΰ',
      'ω': 'ώ', 'σ': 'ς', 'е': 'ё',
      // Arabic, Persian and Urdu
      'ا': 'أإآٱ', 'ي': 'ىیئ', 'ك': 'ک', 'ه': 'ةہھۀە', 'و': 'ؤ',
      // Devanagari
      'ि': 'ी', 'ु': 'ू', 'ं': 'ँ', 'क': '\u0958', 'ख': '\u0959',
      'ग': '\u095A', 'ज': '\u095B', 'ड': '\u095C', 'ढ': '\u095D',
      'फ': '\u095E', 'य': '\u095F',
      // Gujarati
      'િ': 'ી', 'ુ': 'ૂ', 'ં': 'ઁ',
      // Bengali
      'ি': 'ী', 'ু': 'ূ', 'ড': '\u09DC', 'ঢ': '\u09DD', 'য': '\u09DF',
      // Gurmukhi
      'ਿ': 'ੀ', 'ੁ': 'ੂ', 'ਲ': '\u0A33', 'ਸ': '\u0A36', 'ਖ': '\u0A59',
      'ਗ': '\u0A5A', 'ਜ': '\u0A5B', 'ਫ': '\u0A5E',
    };
    final table = {
      'ß': 'ss', 'æ': 'ae', 'œ': 'oe',
      // Malayalam letters that also exist as letter and virama
      'ൺ': 'ണ്', 'ൻ': 'ന്', 'ർ': 'ര്', 'ൽ': 'ല്', 'ൾ': 'ള്',
    };
    same.forEach((to, variants) {
      for (final variant in variants.split('')) {
        table[variant] = to;
      }
    });
    return table;
  }
}
