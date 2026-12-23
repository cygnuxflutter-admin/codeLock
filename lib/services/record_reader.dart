import 'package:code_lock/custom/field_validation_helper.dart';
import 'package:code_lock/models/get_database/get_subcat.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// One line of text and where it stands on the photo.
class TextLine {
  final String text;
  final double left, top, right, bottom;

  const TextLine(this.text,
      {this.left = 0, this.top = 0, this.right = 0, this.bottom = 0});

  double get height => bottom - top;
}

/// What a photo shows, and which record types can hold it.
class DocumentKind {
  final String name;

  /// Words that a fitting record type has in its name, best first.
  final List<String> typeWords;

  const DocumentKind(this.name, this.typeWords);

  static const pan = DocumentKind('PAN card', ['pan', 'tax']);
  static const aadhaar = DocumentKind('Aadhaar card', ['aadhaar', 'aadhar']);
  static const passport = DocumentKind('Passport', ['passport']);
  static const licence =
      DocumentKind('Driving licence', ['driving', 'license', 'licence']);
  static const vehicle =
      DocumentKind('Vehicle document', ['car', 'vehicle', 'bike', 'rc']);
  static const insurance = DocumentKind('Insurance policy', ['insurance']);
  static const card = DocumentKind('Bank card', ['card']);
  static const bank = DocumentKind('Bank account', ['bank']);
  static const wifi =
      DocumentKind('Wi-Fi network', ['wi-fi', 'wifi', 'router']);
  static const login =
      DocumentKind('Login', ['web login', 'login', 'computer']);
}

/// Finds the values of a record in text from a photo or a typed request.
///
/// Works with fixed rules on the phone and never saves anything: the user checks
/// the filled form and saves it. PINs and card security codes are left to the
/// user, because a wrong guess there is worse than an empty field.
class RecordReader {
  RecordReader(List<TextLine> lines)
      : lines = lines
            .map((line) => TextLine(line.text.trim(),
                left: line.left,
                top: line.top,
                right: line.right,
                bottom: line.bottom))
            .where((line) => line.text.isNotEmpty)
            .toList();

  final List<TextLine> lines;

  late final String _all = lines.map((line) => line.text).join('\n');
  late final String _upper = _all.toUpperCase();

  static final _pan = RegExp(r'\b[A-Z]{5}\d{4}[A-Z]\b');
  static final _gstin = RegExp(r'\b\d{2}[A-Z]{5}\d{4}[A-Z][A-Z\d]Z[A-Z\d]\b');
  static final _aadhaar = RegExp(r'(?<!\d)(?<!\d )\d{4} ?\d{4} ?\d{4}(?! ?\d)');
  static final _passport = RegExp(r'\b[A-Z] ?\d{7}\b');
  static final _licence = RegExp(r'\b[A-Z]{2}[- ]?\d{2}[- ]?\d{4} ?\d{7}\b');
  static final _plate =
      RegExp(r'\b[A-Z]{2}[ -]?\d{1,2}[ -]?[A-Z]{1,3}[ -]?\d{4}\b');
  static final _ifsc = RegExp(r'\b[A-Z]{4}0[A-Z\d]{6}\b');
  static final _cardRun = RegExp(r'(?<!\d)\d(?:[ -]?\d){12,18}(?!\d)');
  static final _email = RegExp(r'[\w.+-]+@[\w-]+(?:\.[\w-]+)+');
  static final _url =
      RegExp(r'\b(?:\w+://|www\.)[^\s,;]+', caseSensitive: false);
  static final _phone =
      RegExp(r'(?<!\d)(?:\+?91[ -]?)?[6-9]\d{4}[ -]?\d{5}(?!\d)');

  String? _first(RegExp pattern) => pattern.firstMatch(_upper)?.group(0);

  String? get _cardNumber {
    for (final match in _cardRun.allMatches(_all)) {
      final digits = match.group(0)!.replaceAll(RegExp(r'\D'), '');
      if (_passesLuhn(digits)) return digits;
    }
    return null;
  }

  static bool _passesLuhn(String digits) {
    var sum = 0;
    for (var i = 0; i < digits.length; i++) {
      var digit = int.parse(digits[digits.length - 1 - i]);
      if (i.isOdd) {
        digit *= 2;
        if (digit > 9) digit -= 9;
      }
      sum += digit;
    }
    return sum > 0 && sum % 10 == 0;
  }

  /// Null when nothing on the photo is familiar.
  late final DocumentKind? kind = _findKind();

  DocumentKind? _findKind() {
    bool has(String pattern) => RegExp(pattern).hasMatch(_upper);
    if (has(r'PASSPORT|P<[A-Z]{3}')) return DocumentKind.passport;
    if (has(r'DRIVING LICEN|DRIVER.?S LICEN')) return DocumentKind.licence;
    if (has(r'INCOME TAX|PERMANENT ACCOUNT')) return DocumentKind.pan;
    if (has(r'AADHA+R|UNIQUE IDENTIFICATION|आधार')) return DocumentKind.aadhaar;
    if (has(r'INSURANCE|POLICY N')) return DocumentKind.insurance;
    if (has(r'CHASSIS|ENGINE N|REGISTRATION CERT')) return DocumentKind.vehicle;
    if (_cardNumber != null) return DocumentKind.card;
    if (has(r'\bIFSC\b|\bA/C\b|ACCOUNT N') || _first(_ifsc) != null) {
      return DocumentKind.bank;
    }
    if (has(r'\bSSID\b|\bWI-?FI\b')) return DocumentKind.wifi;
    if (has(r'PASSWORD|USER ?NAME|USER ?ID|LOGIN')) return DocumentKind.login;
    if (_first(_pan) != null) return DocumentKind.pan;
    if (_first(_plate) != null) return DocumentKind.vehicle;
    return null;
  }

  /// The value for each of [fields], by position. Fields without a sure value
  /// are left out.
  Map<int, String> valuesFor(List<SubCat> fields) {
    final values = <int, String>{};
    for (var i = 0; i < fields.length; i++) {
      final name = fields[i].subName?.trim() ?? '';
      final type = fields[i].subFieldType;
      final raw = _valueOf(name, type);
      if (raw == null) continue;
      final value = _asTyped(raw, name, type);
      final problem = FieldValidationHelper.getValidator(type,
          fieldName: name, isMandatory: false)(value);
      if (value.isNotEmpty && problem == null) values[i] = value;
    }
    return values;
  }

  String? _valueOf(String name, String? type) {
    // Checkbox, photo, time and authenticator key.
    if (const {'3', '5', '7', '11'}.contains(type)) return null;
    if (FieldValidationHelper.isPinField(name) ||
        FieldValidationHelper.isCvvField(name)) return null;
    if (type == '6') return _dateFor(name.toLowerCase());

    if (FieldValidationHelper.isCardNumberField(name)) return _cardNumber;
    if (FieldValidationHelper.isBankAccountField(name)) {
      final labelled = _labelled(
          RegExp(r'(?:A/C|ACC(?:OUN)?T?)\.? *(?:NO|NUMBER|NUM|#)?',
              caseSensitive: false),
          accept: RegExp(r'\d[\d -]{4,21}\d'));
      return labelled?.replaceAll(RegExp(r'\D'), '');
    }
    if (FieldValidationHelper.isIfscField(name)) return _first(_ifsc);
    if (FieldValidationHelper.isLicensePlateField(name)) return _first(_plate);
    if (FieldValidationHelper.isEngineNumberField(name)) {
      final label =
          name.toLowerCase().contains('engine') ? 'ENGINE' : 'CHASSIS';
      return _labelled(RegExp('$label *(?:NO|NUMBER)?', caseSensitive: false),
          accept: RegExp(r'\b(?=[A-Z\d-]*\d)[A-Z\d-]{6,20}\b',
              caseSensitive: false));
    }
    if (FieldValidationHelper.isTaxNumberField(name)) {
      final wantsGst = name.toLowerCase().contains('gst');
      return wantsGst
          ? _first(_gstin)
          : _first(_pan) ?? _first(_gstin) ?? _byName(name);
    }
    if (FieldValidationHelper.isDocumentNumberField(name)) {
      return _documentNumber(name.toLowerCase()) ?? _byName(name);
    }
    if (FieldValidationHelper.isEmailField(name, type) && type != '2') {
      return _byName(name) ?? _email.firstMatch(_all)?.group(0);
    }
    if (FieldValidationHelper.isUrlField(name, type)) {
      return _byName(name) ?? _url.firstMatch(_all)?.group(0);
    }
    if (FieldValidationHelper.isPhoneField(name, type)) {
      return _byName(name) ?? _phone.firstMatch(_all)?.group(0);
    }
    return _byName(name);
  }

  String? _documentNumber(String name) {
    if (name.contains('aadha')) return _first(_aadhaar);
    if (name.contains('passport')) return _first(_passport);
    if (name.contains('licen')) return _first(_licence);
    if (kind == DocumentKind.pan) return _first(_pan);
    if (kind == DocumentKind.aadhaar) return _first(_aadhaar);
    if (kind == DocumentKind.passport) return _first(_passport);
    if (kind == DocumentKind.licence) return _first(_licence);
    if (kind == DocumentKind.insurance) {
      return _labelled(RegExp(r'POLICY *(?:NO|NUMBER|#)', caseSensitive: false),
          accept: RegExp(r'\b(?=[A-Z\d/-]*\d)[A-Z\d/-]{5,24}\b',
              caseSensitive: false));
    }
    return null;
  }

  /// Other words that forms use for a field.
  static const _otherNames = [
    {'username', 'user name', 'user id', 'userid', 'login id', 'user'},
    {'password', 'pass', 'pwd', 'passcode', 'wifi password', 'key'},
    {'name', 'full name', 'holder name', 'name on card'},
    {'company', 'insurer', 'issued by'},
    {'website', 'url', 'web address', 'link'},
    {'email', 'e-mail', 'email id', 'mail id', 'email address'},
    {'note', 'notes'},
    {'network name (ssid)', 'network name', 'ssid'},
  ];

  String? _byName(String name) {
    final wanted = name.toLowerCase().trim();
    if (wanted.length < 2) return null;
    final names = {
      wanted,
      for (final group in _otherNames)
        if (group.contains(wanted)) ...group,
    }.toList()
      ..sort((a, b) => b.length.compareTo(a.length));
    for (final label in names) {
      final words = label.split(RegExp(r'[\s_-]+')).map(RegExp.escape);
      final value = _labelled(
          RegExp('^\\W*${words.join(r'[\s_-]*')}(?![A-Za-z])',
              caseSensitive: false),
          accept: RegExp(r'.+'));
      if (value != null) return value;
    }
    return null;
  }

  /// The text after [label]: on the same line, else beside it, else below it.
  String? _labelled(RegExp label, {required RegExp accept}) {
    String? taken(String text) {
      final clean = text.replaceFirst(RegExp(r'^[\s:=.\-–/]+'), '').trim();
      return accept.firstMatch(clean)?.group(0)?.trim();
    }

    for (final line in lines) {
      final match = label.firstMatch(line.text);
      if (match == null) continue;
      final sameLine = taken(line.text.substring(match.end));
      if (sameLine != null && sameLine.isNotEmpty) return sameLine;
      if (line.height <= 0) continue;
      final near = [
        for (final other in lines)
          if (!identical(other, line) && !_isLabel(other.text)) other,
      ];
      final beside = near
          .where((other) =>
              other.left >= line.right - line.height &&
              ((other.top + other.bottom) - (line.top + line.bottom)).abs() /
                      2 <
                  line.height * 0.7)
          .toList()
        ..sort((a, b) => a.left.compareTo(b.left));
      final below = near
          .where((other) =>
              other.top >= line.bottom - line.height * 0.4 &&
              other.top - line.bottom < line.height * 2 &&
              other.left < line.right &&
              other.right > line.left)
          .toList()
        ..sort((a, b) => a.top.compareTo(b.top));
      for (final other in [...beside.take(1), ...below.take(1)]) {
        final value = taken(other.text);
        if (value != null && value.isNotEmpty) return value;
      }
    }
    return null;
  }

  static final _labelLine = RegExp(
      r"^(?:(?:father|mother|spouse|holder)'?s? *)?(?:name|surname|given names?|"
      r'date of [a-z]+|valid(?:ity)?[a-z ]*|user ?name|password|account|ifsc|'
      r'sex|gender|nationality|address|place of [a-z]+|signature)'
      r'[ ./()a-z]*[:.]?$',
      caseSensitive: false);

  static bool _isLabel(String text) => _labelLine.hasMatch(text.trim());

  static const _expiryWords =
      r'EXPI|VALID (?:TILL|THRU|UPTO|UP TO|TO|UNTIL)|VALIDITY|DUE DATE|EXP\b|'
      r'GOOD THRU|RENEW|END DATE|PERIOD OF INSURANCE.* TO\b';
  static const _issueWords =
      r'ISSUE|ISSUED|VALID FROM|START DATE|MEMBER SINCE|\bDOI\b';
  static const _birthWords = r'BIRTH|\bDOB\b|जन्म';

  String? _dateFor(String name) {
    final String words;
    if (RegExp(r'expir|valid (?:to|till|until|upto)|validity|due|renew|end')
        .hasMatch(name)) {
      words = _expiryWords;
    } else if (RegExp(r'issue|start|from').hasMatch(name)) {
      words = _issueWords;
    } else if (RegExp(r'birth|dob').hasMatch(name)) {
      words = _birthWords;
    } else {
      final typed = _byName(name);
      return typed == null ? null : _dateIn(typed);
    }
    final label = RegExp(words);
    for (final line in lines) {
      final match = label.firstMatch(line.text.toUpperCase());
      if (match == null) continue;
      final sameLine = _dateIn(line.text.substring(match.end));
      if (sameLine != null) return sameLine;
      if (line.height <= 0) continue;
      final dated = [
        for (final other in lines)
          if (!identical(other, line) && _dateIn(other.text) != null) other,
      ]..sort((a, b) => _distance(line, a).compareTo(_distance(line, b)));
      if (dated.isNotEmpty && _distance(line, dated.first) < line.height * 4) {
        return _dateIn(dated.first.text);
      }
    }
    // A bank card often has just one month and year.
    if (words == _expiryWords && kind == DocumentKind.card) {
      final dates = {
        for (final line in lines)
          if (_dateIn(line.text) != null) _dateIn(line.text)!,
      };
      if (dates.length == 1) return dates.first;
    }
    return null;
  }

  static double _distance(TextLine from, TextLine to) {
    final across = to.left > from.right ? to.left - from.right : 0.0;
    final down = ((to.top + to.bottom) - (from.top + from.bottom)) / 2;
    // A value stands beside its label or under it, not above it.
    return down < -from.height * 0.7
        ? double.infinity
        : across / 2 + down.abs();
  }

  static const _months = [
    'JAN', 'FEB', 'MAR', 'APR', 'MAY', 'JUN',
    'JUL', 'AUG', 'SEP', 'OCT', 'NOV', 'DEC', //
  ];

  /// The first date in [text], written the way the date picker does.
  static String? _dateIn(String text) {
    final upper = text.toUpperCase();
    var match = RegExp(r'(?<!\d)(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})(?!\d)')
        .firstMatch(upper);
    if (match != null) {
      return _date(match.group(1)!, match.group(2)!, match.group(3)!);
    }
    match = RegExp(
            r'(?<!\d)(\d{1,2}) ?[-/.] ?(\d{1,2}) ?[-/.] ?(\d{4}|\d{2})(?!\d)')
        .firstMatch(upper);
    if (match != null) {
      return _date(match.group(3)!, match.group(2)!, match.group(1)!);
    }
    match = RegExp(
            '(?<!\\d)(\\d{1,2})[ -/.]*(${_months.join('|')})[A-Z]*[ ,-/.]*(\\d{4}|\\d{2})(?!\\d)')
        .firstMatch(upper);
    if (match != null) {
      final month = _months.indexOf(match.group(2)!) + 1;
      return _date(match.group(3)!, '$month', match.group(1)!);
    }
    match = RegExp(r'(?<![\d/])(0[1-9]|1[0-2]) ?/ ?(\d{4}|\d{2})(?![\d/])')
        .firstMatch(upper);
    if (match != null) {
      // Valid until the last day of that month.
      final year = _year(match.group(2)!);
      final last = DateTime(year, int.parse(match.group(1)!) + 1, 0);
      return DateFormat('dd-MMM-yyyy').format(last);
    }
    return null;
  }

  static int _year(String text) {
    final year = int.parse(text);
    if (text.length == 4) return year;
    return year > 60 ? 1900 + year : 2000 + year;
  }

  static String? _date(String year, String month, String day) {
    final y = _year(year), m = int.parse(month), d = int.parse(day);
    final date = DateTime(y, m, d);
    if (y < 1900 || y > 2200 || date.month != m || date.day != d) return null;
    return DateFormat('dd-MMM-yyyy').format(date);
  }

  /// The form checks only what is typed, so its limits are applied here.
  static String _asTyped(String value, String name, String? type) {
    if (type == '6') return value;
    var typed = TextEditingValue(text: value.trim());
    for (final formatter
        in FieldValidationHelper.getInputFormatters(type, fieldName: name) ??
            const <TextInputFormatter>[]) {
      typed = formatter.formatEditUpdate(TextEditingValue.empty, typed);
    }
    return typed.text.trim();
  }

  /// The record type that fits best, or null when the user has to choose.
  static T? typeFor<T>(
      DocumentKind? kind, List<T> types, String Function(T type) nameOf) {
    if (kind == null) return null;
    for (final word in kind.typeWords) {
      for (final type in types) {
        final name = nameOf(type).toLowerCase();
        if (RegExp('\\b${RegExp.escape(word)}s?\\b').hasMatch(name)) {
          return type;
        }
      }
    }
    return null;
  }
}

/// "Add Netflix, username asha, password abc" as a title and labelled lines.
class RecordRequest {
  final String title;
  final List<TextLine> lines;

  /// A password or PIN was said aloud and left out.
  final bool leftOutSecret;

  const RecordRequest(this.title, this.lines, {this.leftOutSecret = false});

  static final _start = RegExp(
      r'^\s*(?:please\s+)?(?:add|save|store|remember|'
      r'(?:create|make|new)(?=\s+(?:a\s+|an\s+|new\s+)*(?:record|login|account|entry)\b))\b',
      caseSensitive: false);

  /// "Netflix no password add karo".
  static final _end = RegExp(
      r'\s+(?:add|save|umero|umeri|jodo)\s*(?:karo|kari|kar|karvu|karna|do|aap|de|aapo)*\s*[.!]?\s*$',
      caseSensitive: false);

  static final _question = RegExp(
      r'^\s*(?:how|what|where|why|when|who|which|can|could|do|does|is|kem|kevi|kaise|shu)\b',
      caseSensitive: false);

  static final _labels = RegExp(
      r'\b(user\s?name|user\s?id|login\s?id|e-?mail(?:\s+(?:id|address))?|'
      r'password|pwd|pass|pin|website|url|phone(?:\s+number)?|'
      r'mobile(?:\s+number)?|account\s+number|card\s+number|policy\s+number|'
      r'passport\s+number|number|expiry(?:\s+date)?|note)\b\s*(?:is\b|:|=)?',
      caseSensitive: false);

  static final _secret =
      RegExp(r'^(?:password|pwd|pass|pin)$', caseSensitive: false);

  /// Null when [text] does not ask to add a record.
  static RecordRequest? parse(String text, {bool isSpoken = false}) {
    if (_question.hasMatch(text)) return null;
    final String rest;
    final start = _start.firstMatch(text);
    if (start != null) {
      rest = text.substring(start.end);
    } else {
      final end = _end.firstMatch(text);
      if (end == null) return null;
      rest = text.substring(0, end.start);
    }

    // "password for Netflix" names the record, it does not give the password.
    final body = rest
        .replaceFirst(
            RegExp(
                r'^\s*(?:(?:a|an|the|my|new|another)\s+)*(?:(?:password|login|account|record|entry|details?)\s+)+(?:for|of|named|called)\s+',
                caseSensitive: false),
            '')
        .replaceFirst(
            RegExp(r'^\s*(?:(?:a|an|the|my|new|another)\s+)+',
                caseSensitive: false),
            '')
        .trim();

    final matches = _labels.allMatches(body).toList();
    final lines = <TextLine>[];
    var leftOut = false;
    for (var i = 0; i < matches.length; i++) {
      final end = i + 1 < matches.length ? matches[i + 1].start : body.length;
      final label = matches[i].group(1)!;
      final value = body
          .substring(matches[i].end, end)
          .replaceFirst(RegExp(r'[\s,;]*(?:\band\b)?[\s,;]*$'), '')
          .trim();
      if (value.isEmpty) continue;
      if (isSpoken && _secret.hasMatch(label)) {
        leftOut = true;
        continue;
      }
      lines.add(TextLine('$label: $value'));
    }
    final title = (matches.isEmpty
            ? body
            : body.substring(0, matches.first.start))
        .replaceAll(
            RegExp(
                r'[\s,;:]*\b(?:with|record|login|account|entry|details?|and|no|nu|ni|na|ka|ki)\b[\s,;:]*$',
                caseSensitive: false),
            '')
        .replaceAll(RegExp(r'^[\s,;:.]+|[\s,;:.]+$'), '');
    return RecordRequest(title, lines, leftOutSecret: leftOut);
  }
}
