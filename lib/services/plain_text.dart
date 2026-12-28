/// Text with letters in their usual form, for finding words only: "ｐｉｎ" and
/// "ﾋﾟﾝ" are "pin" and "ピン". Invisible characters inside a word are left out.
///
/// Every character remembers where it came from.
class PlainText {
  PlainText(String original) {
    final units = <int>[];
    void add(int unit, int at) {
      units.add(unit);
      starts.add(at);
    }

    for (var i = 0; i < original.length; i++) {
      final unit = original.codeUnitAt(i);
      if (unit < 0x80) {
        add(unit, i);
        continue;
      }
      if (isInvisible(unit)) continue;
      if (unit >= 0xFF01 && unit <= 0xFF5E) {
        add(unit - 0xFEE0, i);
        continue;
      }
      final usual = _usual[unit];
      if (usual != null) {
        for (final letter in usual.codeUnits) {
          _join(units, letter) ?? add(letter, i);
        }
        continue;
      }
      _join(units, unit) ?? add(unit, i);
    }
    starts.add(original.length);
    text = String.fromCharCodes(units);
  }

  late final String text;

  /// The position in the original of every position in [text].
  final List<int> starts = [];

  static bool isInvisible(int unit) =>
      unit == 0xAD ||
      unit >= 0x200B && unit <= 0x200F ||
      unit >= 0x202A && unit <= 0x202E ||
      unit >= 0x2060 && unit <= 0x2069 ||
      unit == 0xFEFF;

  /// Joins [unit] with the letter before it, as in "ハ" and a separate "゜".
  static bool? _join(List<int> units, int unit) {
    if (units.isEmpty) return null;
    final last = units.last;
    int? joined;
    if (unit == 0x3099) {
      joined = _voiced[last];
    } else if (unit == 0x309A) {
      joined = _halfVoiced[last];
    } else if (unit >= 0x1161 && unit <= 0x1175) {
      // Korean letters that are typed one by one.
      if (last >= 0x1100 && last <= 0x1112) {
        joined = 0xAC00 + ((last - 0x1100) * 21 + unit - 0x1161) * 28;
      }
    } else if (unit >= 0x11A8 && unit <= 0x11C2) {
      if (last >= 0xAC00 && last <= 0xD7A3 && (last - 0xAC00) % 28 == 0) {
        joined = last + unit - 0x11A7;
      }
    }
    if (joined == null) return null;
    units.last = joined;
    return true;
  }

  static Map<int, int> _pairs(String from, String to) =>
      Map.fromIterables(from.codeUnits, to.codeUnits);

  static final Map<int, int> _voiced = _pairs(
      '\u3046\u304B\u304D\u304F\u3051\u3053\u3055\u3057'
          '\u3059\u305B\u305D\u305F\u3061\u3064\u3066\u3068'
          '\u306F\u3072\u3075\u3078\u307B\u309D\u30A6\u30AB'
          '\u30AD\u30AF\u30B1\u30B3\u30B5\u30B7\u30B9\u30BB'
          '\u30BD\u30BF\u30C1\u30C4\u30C6\u30C8\u30CF\u30D2'
          '\u30D5\u30D8\u30DB\u30EF\u30F0\u30F1\u30F2\u30FD',
      '\u3094\u304C\u304E\u3050\u3052\u3054\u3056\u3058'
          '\u305A\u305C\u305E\u3060\u3062\u3065\u3067\u3069'
          '\u3070\u3073\u3076\u3079\u307C\u309E\u30F4\u30AC'
          '\u30AE\u30B0\u30B2\u30B4\u30B6\u30B8\u30BA\u30BC'
          '\u30BE\u30C0\u30C2\u30C5\u30C7\u30C9\u30D0\u30D3'
          '\u30D6\u30D9\u30DC\u30F7\u30F8\u30F9\u30FA\u30FE');

  static final Map<int, int> _halfVoiced = _pairs(
      '\u306F\u3072\u3075\u3078\u307B\u30CF\u30D2\u30D5'
          '\u30D8\u30DB',
      '\u3071\u3074\u3077\u307A\u307D\u30D1\u30D4\u30D7'
          '\u30DA\u30DD');

  /// Arabic letters by their place in a word, and narrow Japanese letters.
  static final Map<int, String> _usual = {
    for (var i = 0; i < _shapes.length; i++) _shapes.codeUnitAt(i): _letters[i],
    0xFBDD: '\u06C7\u0674',
    0xFBEA: '\u0626\u0627',
    0xFBEB: '\u0626\u0627',
    0xFBEC: '\u0626\u06D5',
    0xFBED: '\u0626\u06D5',
    0xFBEE: '\u0626\u0648',
    0xFBEF: '\u0626\u0648',
    0xFBF0: '\u0626\u06C7',
    0xFBF1: '\u0626\u06C7',
    0xFBF2: '\u0626\u06C6',
    0xFBF3: '\u0626\u06C6',
    0xFBF4: '\u0626\u06C8',
    0xFBF5: '\u0626\u06C8',
    0xFBF6: '\u0626\u06D0',
    0xFBF7: '\u0626\u06D0',
    0xFBF8: '\u0626\u06D0',
    0xFBF9: '\u0626\u0649',
    0xFBFA: '\u0626\u0649',
    0xFBFB: '\u0626\u0649',
    0xFEF5: '\u0644\u0622',
    0xFEF6: '\u0644\u0622',
    0xFEF7: '\u0644\u0623',
    0xFEF8: '\u0644\u0623',
    0xFEF9: '\u0644\u0625',
    0xFEFA: '\u0644\u0625',
    0xFEFB: '\u0644\u0627',
    0xFEFC: '\u0644\u0627',
  };

  static const _shapes = '\uFB50\uFB51\uFB52\uFB53\uFB54\uFB55\uFB56\uFB57'
      '\uFB58\uFB59\uFB5A\uFB5B\uFB5C\uFB5D\uFB5E\uFB5F'
      '\uFB60\uFB61\uFB62\uFB63\uFB64\uFB65\uFB66\uFB67'
      '\uFB68\uFB69\uFB6A\uFB6B\uFB6C\uFB6D\uFB6E\uFB6F'
      '\uFB70\uFB71\uFB72\uFB73\uFB74\uFB75\uFB76\uFB77'
      '\uFB78\uFB79\uFB7A\uFB7B\uFB7C\uFB7D\uFB7E\uFB7F'
      '\uFB80\uFB81\uFB82\uFB83\uFB84\uFB85\uFB86\uFB87'
      '\uFB88\uFB89\uFB8A\uFB8B\uFB8C\uFB8D\uFB8E\uFB8F'
      '\uFB90\uFB91\uFB92\uFB93\uFB94\uFB95\uFB96\uFB97'
      '\uFB98\uFB99\uFB9A\uFB9B\uFB9C\uFB9D\uFB9E\uFB9F'
      '\uFBA0\uFBA1\uFBA2\uFBA3\uFBA4\uFBA5\uFBA6\uFBA7'
      '\uFBA8\uFBA9\uFBAA\uFBAB\uFBAC\uFBAD\uFBAE\uFBAF'
      '\uFBB0\uFBB1\uFBD3\uFBD4\uFBD5\uFBD6\uFBD7\uFBD8'
      '\uFBD9\uFBDA\uFBDB\uFBDC\uFBDE\uFBDF\uFBE0\uFBE1'
      '\uFBE2\uFBE3\uFBE4\uFBE5\uFBE6\uFBE7\uFBE8\uFBE9'
      '\uFBFC\uFBFD\uFBFE\uFBFF\uFE80\uFE81\uFE82\uFE83'
      '\uFE84\uFE85\uFE86\uFE87\uFE88\uFE89\uFE8A\uFE8B'
      '\uFE8C\uFE8D\uFE8E\uFE8F\uFE90\uFE91\uFE92\uFE93'
      '\uFE94\uFE95\uFE96\uFE97\uFE98\uFE99\uFE9A\uFE9B'
      '\uFE9C\uFE9D\uFE9E\uFE9F\uFEA0\uFEA1\uFEA2\uFEA3'
      '\uFEA4\uFEA5\uFEA6\uFEA7\uFEA8\uFEA9\uFEAA\uFEAB'
      '\uFEAC\uFEAD\uFEAE\uFEAF\uFEB0\uFEB1\uFEB2\uFEB3'
      '\uFEB4\uFEB5\uFEB6\uFEB7\uFEB8\uFEB9\uFEBA\uFEBB'
      '\uFEBC\uFEBD\uFEBE\uFEBF\uFEC0\uFEC1\uFEC2\uFEC3'
      '\uFEC4\uFEC5\uFEC6\uFEC7\uFEC8\uFEC9\uFECA\uFECB'
      '\uFECC\uFECD\uFECE\uFECF\uFED0\uFED1\uFED2\uFED3'
      '\uFED4\uFED5\uFED6\uFED7\uFED8\uFED9\uFEDA\uFEDB'
      '\uFEDC\uFEDD\uFEDE\uFEDF\uFEE0\uFEE1\uFEE2\uFEE3'
      '\uFEE4\uFEE5\uFEE6\uFEE7\uFEE8\uFEE9\uFEEA\uFEEB'
      '\uFEEC\uFEED\uFEEE\uFEEF\uFEF0\uFEF1\uFEF2\uFEF3'
      '\uFEF4\uFF65\uFF66\uFF67\uFF68\uFF69\uFF6A\uFF6B'
      '\uFF6C\uFF6D\uFF6E\uFF6F\uFF70\uFF71\uFF72\uFF73'
      '\uFF74\uFF75\uFF76\uFF77\uFF78\uFF79\uFF7A\uFF7B'
      '\uFF7C\uFF7D\uFF7E\uFF7F\uFF80\uFF81\uFF82\uFF83'
      '\uFF84\uFF85\uFF86\uFF87\uFF88\uFF89\uFF8A\uFF8B'
      '\uFF8C\uFF8D\uFF8E\uFF8F\uFF90\uFF91\uFF92\uFF93'
      '\uFF94\uFF95\uFF96\uFF97\uFF98\uFF99\uFF9A\uFF9B'
      '\uFF9C\uFF9D\uFF9E\uFF9F';
  static const _letters = '\u0671\u0671\u067B\u067B\u067B\u067B\u067E\u067E'
      '\u067E\u067E\u0680\u0680\u0680\u0680\u067A\u067A'
      '\u067A\u067A\u067F\u067F\u067F\u067F\u0679\u0679'
      '\u0679\u0679\u06A4\u06A4\u06A4\u06A4\u06A6\u06A6'
      '\u06A6\u06A6\u0684\u0684\u0684\u0684\u0683\u0683'
      '\u0683\u0683\u0686\u0686\u0686\u0686\u0687\u0687'
      '\u0687\u0687\u068D\u068D\u068C\u068C\u068E\u068E'
      '\u0688\u0688\u0698\u0698\u0691\u0691\u06A9\u06A9'
      '\u06A9\u06A9\u06AF\u06AF\u06AF\u06AF\u06B3\u06B3'
      '\u06B3\u06B3\u06B1\u06B1\u06B1\u06B1\u06BA\u06BA'
      '\u06BB\u06BB\u06BB\u06BB\u06C0\u06C0\u06C1\u06C1'
      '\u06C1\u06C1\u06BE\u06BE\u06BE\u06BE\u06D2\u06D2'
      '\u06D3\u06D3\u06AD\u06AD\u06AD\u06AD\u06C7\u06C7'
      '\u06C6\u06C6\u06C8\u06C8\u06CB\u06CB\u06C5\u06C5'
      '\u06C9\u06C9\u06D0\u06D0\u06D0\u06D0\u0649\u0649'
      '\u06CC\u06CC\u06CC\u06CC\u0621\u0622\u0622\u0623'
      '\u0623\u0624\u0624\u0625\u0625\u0626\u0626\u0626'
      '\u0626\u0627\u0627\u0628\u0628\u0628\u0628\u0629'
      '\u0629\u062A\u062A\u062A\u062A\u062B\u062B\u062B'
      '\u062B\u062C\u062C\u062C\u062C\u062D\u062D\u062D'
      '\u062D\u062E\u062E\u062E\u062E\u062F\u062F\u0630'
      '\u0630\u0631\u0631\u0632\u0632\u0633\u0633\u0633'
      '\u0633\u0634\u0634\u0634\u0634\u0635\u0635\u0635'
      '\u0635\u0636\u0636\u0636\u0636\u0637\u0637\u0637'
      '\u0637\u0638\u0638\u0638\u0638\u0639\u0639\u0639'
      '\u0639\u063A\u063A\u063A\u063A\u0641\u0641\u0641'
      '\u0641\u0642\u0642\u0642\u0642\u0643\u0643\u0643'
      '\u0643\u0644\u0644\u0644\u0644\u0645\u0645\u0645'
      '\u0645\u0646\u0646\u0646\u0646\u0647\u0647\u0647'
      '\u0647\u0648\u0648\u0649\u0649\u064A\u064A\u064A'
      '\u064A\u30FB\u30F2\u30A1\u30A3\u30A5\u30A7\u30A9'
      '\u30E3\u30E5\u30E7\u30C3\u30FC\u30A2\u30A4\u30A6'
      '\u30A8\u30AA\u30AB\u30AD\u30AF\u30B1\u30B3\u30B5'
      '\u30B7\u30B9\u30BB\u30BD\u30BF\u30C1\u30C4\u30C6'
      '\u30C8\u30CA\u30CB\u30CC\u30CD\u30CE\u30CF\u30D2'
      '\u30D5\u30D8\u30DB\u30DE\u30DF\u30E0\u30E1\u30E2'
      '\u30E4\u30E6\u30E8\u30E9\u30EA\u30EB\u30EC\u30ED'
      '\u30EF\u30F3\u3099\u309A';
}
