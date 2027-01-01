import 'package:code_lock/app/core/utils/field_validation_helper.dart';
import 'package:code_lock/app/data/models/get_subcat.dart';
import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/data/services/assistant/folded_text.dart';
import 'package:code_lock/app/data/services/assistant/secret_words.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

/// What a request is about, and which record types can hold it.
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

/// Finds the values of a record in the lines of a typed request.
///
/// Works with fixed rules on the phone and never saves anything: the user checks
/// the filled form and saves it.
class RecordReader {
  RecordReader(List<String> lines,
      {this.secrets = const {}, this.isChange = false, this.typedName = ''})
      : lines = lines
            .map((line) => line.trim())
            .where((line) => line.isNotEmpty)
            .toList();

  final List<String> lines;

  /// Secrets the user typed, exactly as typed.
  final Map<SecretKind, String> secrets;

  /// For a saved record: only a field that the user named gets a value.
  final bool isChange;

  /// What stood before the first label. In "Gmail SMTP password" it says which
  /// of two password fields is meant.
  final String typedName;

  late final String _all = lines.join('\n');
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

  /// Null when nothing in the text is familiar.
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
    final values = <int, String>{
      for (final entry in secretPlaces(fields).entries)
        entry.value: secrets[entry.key]!,
    };
    for (var i = 0; i < fields.length; i++) {
      if (values.containsKey(i)) continue;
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

  /// The field for each typed secret, by position. A field that would change the
  /// secret, for example because it is too short, does not get it.
  Map<SecretKind, int> secretPlaces(List<SubCat> fields) {
    final places = <SecretKind, int>{};
    Set<String> wordsOf(String text) => FoldedText.of(text)
        .split(RegExp(r'[^\p{L}\p{M}\d]+', unicode: true))
        .toSet()
      ..remove('');
    final typed = wordsOf(typedName);
    int namedWords(int index) =>
        wordsOf(fields[index].subName ?? '').intersection(typed).length;
    for (final secret in secrets.entries) {
      final fitting = [
        for (var i = 0; i < fields.length; i++)
          if (_kindOf(
                  fields[i].subName?.trim() ?? '', fields[i].subFieldType) ==
              secret.key)
            i,
      ];
      if (fitting.isNotEmpty) {
        // The first one, unless the user named another.
        final i =
            fitting.reduce((a, b) => namedWords(b) > namedWords(a) ? b : a);
        final name = fields[i].subName?.trim() ?? '';
        final type = fields[i].subFieldType;
        if (_formatted(secret.value, name, type) == secret.value &&
            FieldValidationHelper.getValidator(type,
                    fieldName: name, isMandatory: false)(secret.value) ==
                null) {
          places[secret.key] = i;
        }
      }
    }
    return places;
  }

  static SecretKind? _kindOf(String name, String? type) {
    if (const {'3', '5', '6', '7', '11'}.contains(type)) return null;
    if (FieldValidationHelper.isPinField(name)) return SecretKind.pin;
    if (FieldValidationHelper.isCvvField(name)) return SecretKind.cardCode;
    final words = SecretWords.find(name);
    if (words.isNotEmpty) {
      return words.first.kind == SecretKind.other ? null : words.first.kind;
    }
    return type == '2' ? SecretKind.password : null;
  }

  String? _valueOf(String name, String? type) {
    // Checkbox, photo, time and authenticator key.
    if (const {'3', '5', '7', '11'}.contains(type)) return null;
    if (FieldValidationHelper.isPinField(name) ||
        FieldValidationHelper.isCvvField(name)) return null;
    if (type == '6') return _dateFor(name.toLowerCase());
    if (isChange) return _byName(name);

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
    {'phone', 'phone number', 'mobile', 'mobile number'},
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
    // Every symbol of a password counts.
    final isExact = _kindOf(name, null) == SecretKind.password;
    for (final label in names) {
      final words = label.split(RegExp(r'[\s_-]+')).map(RegExp.escape);
      final value = _labelled(
          RegExp('^\\W*${words.join(r'[\s_-]*')}(?![A-Za-z\\d])',
              caseSensitive: false),
          accept: RegExp(r'.+'),
          isExact: isExact);
      if (value != null) return value;
    }
    return null;
  }

  /// The text after [label] on the same line.
  String? _labelled(RegExp label,
      {required RegExp accept, bool isExact = false}) {
    final gap = RegExp(isExact ? r'^\s*[:=]?\s*' : r'^[\s:=.\-–/]+');
    for (final line in lines) {
      final match = label.firstMatch(line);
      if (match == null) continue;
      final value = accept
          .firstMatch(line.substring(match.end).replaceFirst(gap, '').trim())
          ?.group(0)
          ?.trim();
      if (value != null && value.isNotEmpty) return value;
    }
    return null;
  }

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
      final match = label.firstMatch(line.toUpperCase());
      if (match == null) continue;
      final sameLine = _dateIn(line.substring(match.end));
      if (sameLine != null) return sameLine;
    }
    // A bank card often has just one month and year.
    if (words == _expiryWords && kind == DocumentKind.card) {
      final dates = {
        for (final line in lines)
          if (_dateIn(line) != null) _dateIn(line)!,
      };
      if (dates.length == 1) return dates.first;
    }
    return null;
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
  static String _asTyped(String value, String name, String? type) =>
      type == '6' ? value : _formatted(value.trim(), name, type).trim();

  static String _formatted(String value, String name, String? type) {
    var typed = TextEditingValue(text: value);
    for (final formatter
        in FieldValidationHelper.getInputFormatters(type, fieldName: name) ??
            const <TextInputFormatter>[]) {
      typed = formatter.formatEditUpdate(TextEditingValue.empty, typed);
    }
    return typed.text;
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

/// "Add Netflix, username asha, password abc" as a title, labelled lines and
/// secrets.
///
/// The title is stored without encryption and shown in the chat, so nothing that
/// follows a secret word may end up in it. A secret is taken only when it is clear
/// where it ends, and then letter for letter.
class RecordRequest {
  final String title;
  final List<String> lines;
  final Map<SecretKind, String> secrets;

  /// A password or code was typed, but not where it starts or ends.
  final bool isSecretUnclear;

  const RecordRequest(this.title, this.lines,
      {this.secrets = const {}, this.isSecretUnclear = false});

  static final _polite = RegExp(
      r'^\s*(?:(?:hey|hi|hello|ok|okay|please)[\s,]+)*'
      r'(?:(?:(?:can|could|will|would)\s+(?:you|u)|'
      r'i\s+(?:want|need|have|would\s+like)\s+(?:you\s+)?to)\s+)?'
      r'(?:(?:please|kindly)\s+)?',
      caseSensitive: false);

  static final _start = RegExp(
      r'^(?:add|save|store|remember|'
      r'(?:create|make|new)(?=\s+(?:a\s+|an\s+|new\s+)*(?:record|login|account|entry)\b))\b',
      caseSensitive: false);

  /// "Netflix no password add karo".
  static final _end = RegExp(
      r'\s+(?:add|save|umero|umeri|jodo)\s*(?:karo|kari|kar|karvu|karna|do|aap|de|aapo)*\s*[.!]?\s*$',
      caseSensitive: false);

  static final _changeStart = RegExp(
      r'^(?:change|edit|update|replace|modify|correct|set)\b',
      caseSensitive: false);

  /// "password of Netflix to abc" as "Netflix password to abc".
  static final _labelFirst = RegExp(
      r'^\s*(?:the\s+|my\s+)*(.{2,30}?)\s+(?:of|for|in|on)\s+(.+?)\s+(?:to|=|:)\s*(\S+)\s*$',
      caseSensitive: false);

  static final _question = RegExp(
      r'^\s*(?:how|what|where|why|when|who|which|can|could|do|does|is|kem|kevi|kaise|shu)\b',
      caseSensitive: false);

  static final _articles =
      RegExp(r'^\s*(?:(?:a|an|the|my|new|another)\s+)+', caseSensitive: false);

  /// "password for Netflix" names the record, it does not give the password.
  static final _namedBy = RegExp(
      r'^\s*(?:(?:password|passcode|pass|pin|mpin|login|account|record|entry|details?)\s+)+(?:for|of|named|called)\s+',
      caseSensitive: false);

  static final _plainLabels = RegExp(
      r'(?<![\p{L}\p{M}\p{N}])(user\s?name|user\s?id|user|login\s?id|'
      r'e-?mail(?:\s+(?:id|address))?|website|url|phone(?:\s+number)?|'
      r'mobile(?:\s+number)?|account\s+number|card\s+number|policy\s+number|'
      r'passport\s+number|number|expiry(?:\s+date)?|note)(?![\p{L}\p{M}\p{N}])',
      caseSensitive: false,
      unicode: true);

  /// What stands between a label and its value.
  static final _separator = RegExp(
      r'^(?:\s+(?:is|[:=：])\s+|\s*[:=：]\s+|[:=：]|\s+)',
      caseSensitive: false);

  static final _changeSeparator = RegExp(
      r'^(?:\s+(?:is|to|as|[:=：])\s+|\s*[:=：]\s+|[:=：]|\s+)',
      caseSensitive: false);

  /// "is" in other languages, in "tiger es la contraseña".
  static final _otherIs = RegExp(
      r"\S+\s+(?:es|é|e'|est|ist|är|er|jest|je|este|este|on|è|это|е|є|είναι|"
      r'adalah|ialah|ay|là|ni)(?:\s.*)?$',
      caseSensitive: false);

  static const _titleJunk =
      'with|record|login|account|entry|details?|and|for|of|is|no|nu|ni|na|ka|ki';

  /// Words that belong to a name. Another word right before "password", as in
  /// "Netflix tiger password", can be the password itself.
  static const _nameWords = {
    'home', 'work', 'office', 'personal', 'family', 'main', 'bank', 'card',
    'account', 'wifi', 'wi-fi', 'router', 'mail', 'email', 'netbanking',
    'banking', 'mobile', 'phone', 'online', 'website', 'login', 'business',
    'school', 'college', 'savings', 'salary', 'current', 'credit', 'debit',
    'laptop', 'computer', 'tablet', 'guest', 'admin', 'server', 'cloud',
    'drive', 'state', 'national', 'india', 'indian', 'insurance', 'record',
    'entry', 'details', 'locker', 'shop', 'store', 'pay', 'wallet', //
  };

  /// Null when [text] does not ask to add a record in English or [language].
  static RecordRequest? parse(String text, [AssistantLanguage? language]) {
    final asked = text.replaceFirst(_polite, '');
    final start = _start.firstMatch(asked);
    final String rest;
    if (start != null) {
      rest = asked.substring(start.end);
    } else {
      final end = _question.hasMatch(text) ? null : _end.firstMatch(text);
      if (end == null) {
        return language == null || language == AssistantLanguage.english
            ? null
            : _OtherLanguage(language).parse(text);
      }
      rest = text.substring(0, end.start);
    }
    return _RequestParser(
      rest.trimLeft(),
      isQuestion: _question.hasMatch(text),
      isInEnglish: true,
      language: language,
    ).parse();
  }

  static final _howTo = RegExp(
      r'^\s*(?:please\s+)?(?:how|hw|where)\s+(?:(?:do|can|could|should|to)\s+)?'
      r'(?:(?:i|we)\s+)?(?=\S)',
      caseSensitive: false);

  /// "How do I add SBI password Tiger42": asks how, but the value is there
  /// already. Null when nothing in it looks like one, as in "how do I add a
  /// password for SBI".
  static RecordRequest? parseHowTo(String text, [AssistantLanguage? language]) {
    final start = _howTo.firstMatch(text);
    if (start == null) return null;
    final request = parse(text.substring(start.end), language);
    final hasValue = request != null &&
        request.secrets.values
            .any((value) => RegExp(r'[^\p{L}\p{M}\s?.!]', unicode: true)
                .hasMatch(value));
    return hasValue ? request : null;
  }

  /// "Change the Netflix password to abc": the record that is meant, and its new
  /// values. Null when [text] does not ask for a change.
  static RecordRequest? parseChange(String text,
      [AssistantLanguage? language]) {
    final asked = text.replaceFirst(_polite, '');
    final start = _changeStart.firstMatch(asked);
    if (start == null) {
      return language == null || language == AssistantLanguage.english
          ? null
          : _OtherLanguage(language, isChange: true).parse(text);
    }
    var rest = asked.substring(start.end).trimLeft();
    final turned = _labelFirst.firstMatch(rest);
    if (turned != null) {
      final label = turned.group(1)!;
      final secrets = SecretWords.find(label);
      final isLabel = _plainLabels.firstMatch(label)?.group(0) == label ||
          secrets.length == 1 &&
              secrets.first.start == 0 &&
              secrets.first.end == label.length;
      if (isLabel) rest = '${turned.group(2)} $label to ${turned.group(3)}';
    }
    return _RequestParser(
      rest,
      isQuestion: _question.hasMatch(text),
      isInEnglish: true,
      isChange: true,
      language: language,
    ).parse();
  }
}

/// Finds the request to add or change something in a sentence of another
/// language. Only that word is taken out, so everything else stays as typed.
class _OtherLanguage {
  const _OtherLanguage(this.language, {this.isChange = false});

  final AssistantLanguage language;
  final bool isChange;

  static const _marks = ' \t,;.!:，、。；！：،؛।';

  RecordRequest? parse(String text) {
    if (RegExp(r'[?？؟;]\s*$').hasMatch(text)) return null;
    final tokens = language.tokensOf(text, isCommand: isChange);
    final hits = language.hitsIn(tokens, isCommand: isChange);
    bool isAdd(WordHit hit) =>
        hit.about.contains(isChange ? AssistantWord.edit : AssistantWord.add);
    bool isFiller(int from, int to) => [
          for (var i = from; i < to; i++)
            hits.any((hit) =>
                hit.start <= i &&
                i < hit.end &&
                (hit.about.contains(AssistantWord.filler) ||
                    hit.about.contains(AssistantWord.also)))
        ].every((isFiller) => isFiller);

    var rest = text;
    var isRequest = false;
    final isStarted = hits.any((hit) => isAdd(hit) && isFiller(0, hit.start));
    // From the end, so earlier positions stay right. German has two parts:
    // "füge Netflix hinzu".
    for (final hit in hits.where(isAdd).toList().reversed) {
      final start = tokens[hit.start].start, end = tokens[hit.end - 1].end;
      final after = text.substring(end);
      final isFirst = isFiller(0, hit.start);
      final isLast = isFiller(hit.end, tokens.length) ||
          after.split('').every(_marks.contains);
      // "Netflix ઉમેરો, username asha".
      final isBeforeLabel = RegExp(r'^\s*[,;，、；،؛]').hasMatch(after) ||
          hits.any((next) =>
              next.start == hit.end &&
              (next.about.contains(AssistantWord.user) ||
                  next.about.contains(AssistantWord.password) ||
                  next.about.contains(AssistantWord.pin)));
      // "保存的密码" are saved passwords.
      if (language.isUnspaced && RegExp('^[的しさ済]').hasMatch(after)) continue;
      // Nothing after a password may be taken for a part of the sentence.
      final secrets = SecretWords.find(text.substring(0, start), language);
      // In "Netflix no password badlo: abc" nothing stands between the two.
      final isRightAfter = isChange &&
          secrets.isNotEmpty &&
          RegExp(r'^\s*[:=：]').hasMatch(after) &&
          text.substring(secrets.last.end, start).trim().isEmpty;
      if (!isFirst && !isLast && !isBeforeLabel && !isRightAfter) continue;
      if (secrets.isNotEmpty && !isRightAfter && (!isLast || isStarted)) {
        continue;
      }
      isRequest = true;
      rest = isFirst && !isLast
          ? rest.substring(end)
          : rest
                  .substring(0, start)
                  .replaceFirst(RegExp(r'[\s]*(?:を|을|를)?\s*$'), '') +
              (isLast ? '' : rest.substring(end));
    }
    if (!isRequest) return null;
    final request = _RequestParser(
      rest.replaceFirst(RegExp('^[${RegExp.escape(_marks)}]+'), ''),
      isQuestion: false,
      isChange: isChange,
      language: language,
    ).parse();
    // "How do I add a record" names nothing.
    return request.title.isEmpty &&
            request.lines.isEmpty &&
            request.secrets.isEmpty &&
            !request.isSecretUnclear &&
            tokens.length > 3
        ? null
        : request;
  }
}

class _Label {
  /// Null for a label that is no secret.
  final SecretKind? kind;
  final String name;
  final int start, end;

  const _Label(this.kind, this.name, this.start, this.end);
}

class _RequestParser {
  _RequestParser(String rest,
      {required this.isQuestion,
      this.isInEnglish = false,
      this.isChange = false,
      AssistantLanguage? language})
      : language = language == AssistantLanguage.english ? null : language {
    var text = rest.replaceFirst(RecordRequest._articles, '');
    final named = RecordRequest._namedBy.firstMatch(text);
    if (named != null) {
      _isNamedBySecret = SecretWords.find(named.group(0)!).isNotEmpty;
      text =
          text.substring(named.end).replaceFirst(RecordRequest._articles, '');
    }
    body = text;
    final secrets = _secretsIn(body);
    labels = [
      for (final word in secrets) _Label(word.kind, '', word.start, word.end),
      for (final match in RecordRequest._plainLabels.allMatches(body))
        if (!secrets
            .any((word) => match.start < word.end && word.start < match.end))
          _Label(null, match.group(1)!, match.start, match.end),
      ..._otherUserLabels(secrets),
    ]..sort((a, b) => a.start.compareTo(b.start));
  }

  /// Set for a language other than English.
  final AssistantLanguage? language;

  /// Whether a saved record is changed, so "to" can stand before a value.
  final bool isChange;

  /// Whether the word for "add" was English.
  final bool isInEnglish;

  /// In "Add Sandi Shah" the word of another language is a name, unless a value
  /// clearly follows.
  List<SecretWord> _secretsIn(String text) => [
        for (final word
            in SecretWords.find(text, isInEnglish ? null : language))
          if (!isInEnglish ||
              !word.isForeign ||
              !SecretWords.isEnglishName(
                  text.substring(word.start, word.end)) ||
              text.substring(0, word.start).trim().isNotEmpty ||
              RegExp(r'^\s*[:=：]').hasMatch(text.substring(word.end)))
            word,
      ];

  /// "user name" in [language].
  List<_Label> _otherUserLabels(List<SecretWord> secrets) {
    final other = language;
    if (other == null) return const [];
    final tokens = other.tokensOf(body);
    return [
      for (final hit in other.hitsIn(tokens))
        if (hit.about.contains(AssistantWord.user) &&
            !RecordRequest._plainLabels.hasMatch(body.substring(
                tokens[hit.start].start, tokens[hit.end - 1].end)) &&
            !secrets.any((word) =>
                tokens[hit.start].start < word.end &&
                word.start < tokens[hit.end - 1].end))
          _Label(null, 'username', tokens[hit.start].start,
              tokens[hit.end - 1].end),
    ];
  }

  /// Whether every word of [text] is a small or known word of [language].
  bool _isOtherEverydayWord(String text) {
    final other = language;
    if (other == null) return false;
    final tokens = other.tokensOf(text);
    var known = 0;
    for (final hit in other.hitsIn(tokens)) {
      known += hit.end - hit.start;
    }
    return tokens.isNotEmpty && known == tokens.length;
  }

  /// [text] without the small words of [language] at its ends. A name such as
  /// "El Corte" keeps its first word.
  String _withoutFillers(String text) {
    final other = language;
    if (other == null) return text;
    var result = text;
    while (true) {
      final tokens = other.tokensOf(result);
      if (tokens.length < 2) return result;
      final fillers = other
          .hitsIn(tokens)
          .where((hit) => hit.about.contains(AssistantWord.filler))
          .toList();
      if (fillers.isEmpty) return result;
      final last = fillers.last, first = fillers.first;
      if (last.end == tokens.length && last.start > 0) {
        result = result.substring(0, tokens[last.start].start).trimRight();
      } else if (first.start == 0 &&
          first.end < tokens.length &&
          result[0] == result[0].toLowerCase()) {
        result = result.substring(tokens[first.end].start);
      } else {
        return result;
      }
    }
  }

  final bool isQuestion;
  late final String body;
  late final List<_Label> labels;
  bool _isNamedBySecret = false;

  /// The last secret word that no value follows.
  _Label? _bareSecret;

  final lines = <String>[];
  final secrets = <SecretKind, String>{};
  bool _isUnclear = false;

  /// Where the name of the record ends.
  int? _titleEnd;

  /// Where the value after [label] starts, or null when nothing divides them.
  int? _valueStart(_Label label) {
    final match =
        (isChange ? RecordRequest._changeSeparator : RecordRequest._separator)
            .firstMatch(body.substring(label.end));
    if (match != null) return label.end + match.end;
    // Chinese, Japanese and Thai: "密码abc123".
    return RegExp(r'[\u0E00-\u0E7F\u3041-\u30FF\u4E00-\u9FFF][!-~]')
                .matchAsPrefix(body, label.end - 1) !=
            null
        ? label.end
        : null;
  }

  static int _firstSpace(String text, int from) {
    final at = text.indexOf(RegExp(r'\s'), from);
    return at < 0 ? text.length : at;
  }

  /// Whether what follows fits the label, so "Phone Pe" stays a name.
  bool _hasValue(_Label label) {
    if (label.kind != null) return true;
    final start = _valueStart(label);
    if (start == null || body.substring(start).trim().isEmpty) return false;
    final value = body.substring(start);
    final first = body.substring(start, _firstSpace(body, start));
    final name = label.name.toLowerCase();
    if (name == 'note') return label.start > 0;
    if (name.contains('mail')) return first.contains('@');
    if (name == 'website' || name == 'url') return first.contains('.');
    if (name.startsWith('user') || name.startsWith('login')) return true;
    if (name.startsWith('expiry')) {
      return RegExp(r'^\S*\d|^[a-z]{3,9}[\s,]+\d', caseSensitive: false)
          .hasMatch(value);
    }
    return RegExp(r'\d').hasMatch(first);
  }

  /// Labels that nobody has inside a password, so they end one.
  static bool _endsSecret(_Label label) =>
      label.kind == null &&
      !RegExp(r'^(?:note|number|phone|mobile|user$)', caseSensitive: false)
          .hasMatch(label.name);

  /// "blue tiger username horse staple" is one long password, not a password
  /// and a user name.
  bool _isPlainlyNext(String secret, _Label next) {
    if (secret.isNotEmpty &&
        RegExp(r'^\p{L}+$', unicode: true).hasMatch(secret)) {
      return false;
    }
    if (!RegExp('^(?:user|login)', caseSensitive: false).hasMatch(next.name)) {
      return true;
    }
    final start = _valueStart(next)!;
    final firstEnd = _firstSpace(body, start);
    return body.substring(firstEnd).trim().isEmpty ||
        labels.any((label) =>
            label.start >= firstEnd &&
            body.substring(firstEnd, label.start).trim().length <= 3 &&
            _hasValue(label)) ||
        RegExp(r'[,;]$').hasMatch(body.substring(start, firstEnd));
  }

  /// "pass" and "pw" are also parts of names, as in "PW Skills".
  bool _isShortWord(_Label label) {
    final word = body.substring(label.start, label.end);
    return RegExp(r'^(?:pass|pw)$', caseSensitive: false).hasMatch(word) ||
        SecretWords.isShort(word);
  }

  /// These languages write "with" on to the word for "password", so what stands
  /// before it can be the password itself: "tiger şifresiyle Netflix ekle".
  static const _endingLanguages = {
    'tr', 'ko', 'ta', 'te', 'kn', 'ml', 'fi', 'hu', 'mr', 'ne', 'bn', 'gu', //
  };

  bool _isWithPassword(_Label label) =>
      _endingLanguages.contains(language?.code) &&
      SecretWords.isInflected(body.substring(label.start, label.end));

  static final _yearlyNames =
      RegExp(r'^(?:office|microsoft|windows|bet)-?\d+$', caseSensitive: false);

  static final _lastWord = RegExp(r'\S+\s*$');

  /// "Tiger42" at the end of what should be a name.
  static bool _endsLikePassword(String name) {
    final last = _lastWord.firstMatch(name)?.group(0)!.trim() ?? '';
    return SecretWords.looksSecret(last) && !_yearlyNames.hasMatch(last);
  }

  /// Only "name, password word, password" says which word is which.
  bool _isInOrder(_Label label) {
    if (_isWithPassword(label)) return false;
    final before = body.substring(0, _titleEnd ?? label.start);
    final name = _withoutFillers(
        before.replaceAll(RegExp(r'^[\s,;:.(，、；：،؛]+|[\s,;:.(，、；：،؛]+$'), ''));
    return !_endsLikePassword(name) &&
        (lines.isNotEmpty || name.isNotEmpty && !_isOtherEverydayWord(name));
  }

  /// "tiger로" and "Tiger42。" have more after the password, and only the user
  /// knows where it ends.
  static final _hasEnding = RegExp(
      r'[!-~][^\p{Script=Latin}\p{N}\x00-\x7F]*'
      r'(?:(?!\p{Script=Latin})[\p{L}\p{M}]|[。．｡！？…।؟۔、，；：؛」』）])+$',
      unicode: true);

  RecordRequest parse() {
    var at = 0;
    for (final label in labels) {
      if (label.start < at || !_hasValue(label)) continue;
      at = label.kind == null ? _readPlain(label) : _readSecret(label);
    }
    return RecordRequest(_title(), lines,
        secrets: secrets, isSecretUnclear: _isUnclear);
  }

  /// Whether [next] ends a value that starts at [start] and has its first
  /// space at [firstEnd]. Chinese and Japanese go on without a space, as in
  /// "用户名asha，密码abc123".
  bool _isAfterValue(_Label next, int start, int firstEnd) =>
      next.start >= firstEnd ||
      next.start > start &&
          RegExp(r'[\u0E00-\u0E7F\u3041-\u30FF\u4E00-\u9FFF]')
                  .matchAsPrefix(body, next.start) !=
              null;

  int _readPlain(_Label label) {
    final start = _valueStart(label)!;
    _titleEnd ??= label.start;
    // "username password abc": the name was left out.
    final firstEnd = _firstSpace(body, start);
    var end = body.length;
    for (final next in labels) {
      final isFirst = next.start == start && next.end <= firstEnd;
      if ((isFirst || _isAfterValue(next, start, firstEnd)) &&
          _hasValue(next)) {
        end = next.start;
        break;
      }
    }
    final value = body
        .substring(start, end)
        .replaceFirst(
            RegExp(r'[\s,;，、；،؛]*(?:\band\b)?[\s,;，、；،؛(]*$',
                caseSensitive: false),
            '')
        .replaceFirst(isQuestion ? RegExp(r'\s*\?+$') : RegExp(r'$^'), '')
        .trim();
    if (value.isNotEmpty) {
      lines.add(
          '${label.name}: ${end < body.length ? _withoutFillers(value) : value}');
    }
    return end;
  }

  /// Returns where reading goes on.
  int _readSecret(_Label label) {
    final after = body.substring(label.end);
    final isDigits =
        label.kind == SecretKind.pin || label.kind == SecretKind.cardCode;
    var start = _valueStart(label);
    // "mpin4821".
    if (start == null && isDigits && RegExp(r'^\d').hasMatch(after)) {
      start = label.end;
    }
    if (start == null) {
      // "password?" and "password, username asha" give no password.
      final gap = RegExp(r'^[,;.!?]*\s*').firstMatch(after)!.end;
      final next = label.end + gap;
      final isLabelNext = gap > 0 &&
          labels.any((other) => other.start == next && _hasValue(other));
      if (next >= body.length || isLabelNext) return _pass(label);
      return _leaveOut(label, label.end);
    }
    if (body.substring(start).trim().isEmpty) return _pass(label);

    if (isDigits) {
      final digits = RegExp(r'^(\d{3,12})(?=[,;.?!)]*(?:\s+(?!\d)|$))')
          .firstMatch(body.substring(start));
      final digitsEnd = start + (digits?.end ?? 0);
      final next = labels.where((other) => other.start >= digitsEnd);
      final rest = body.substring(
          digitsEnd, next.isEmpty ? body.length : next.first.start);
      return digits == null ||
              !_isInOrder(label) ||
              RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(rest) &&
                  !_isOtherEverydayWord(rest) &&
                  !_isEverydayWord(rest.trim())
          ? _leaveOut(label, start)
          : _take(label, digits.group(1)!, start + digits.end);
    }

    final end = _secretEnd(start);
    final isLast = end == body.length;
    var value = body.substring(start, end);
    if (!isLast) {
      value = value
          .trimRight()
          .replaceFirst(RegExp(r'\s+and$', caseSensitive: false), '');
    }
    if (_isEverydayWord(value) || _isOtherEverydayWord(value)) {
      _bareSecret = label;
    }
    final looksTyped = RegExp(r'\p{L}', unicode: true).hasMatch(value) &&
        RegExp(r'[^\p{L}\p{M}]', unicode: true).hasMatch(value);
    final next = isLast ? null : labels.firstWhere((l) => l.start == end);
    final isClear = label.kind == SecretKind.password &&
        (!_isShortWord(label) ||
            looksTyped ||
            lines.isNotEmpty ||
            RegExp(r'^\s*[:=]').hasMatch(after)) &&
        (next == null || _isPlainlyNext(value, next)) &&
        value.isNotEmpty &&
        !value.contains(RegExp(r'\s')) &&
        !value.startsWith(RegExp('[:=]')) &&
        (isLast || !RegExp(r'[,;，、；،؛]$').hasMatch(value)) &&
        _isInOrder(label) &&
        !_hasEnding.hasMatch(value) &&
        !(RegExp(r'\p{Script=Latin}', unicode: true).hasMatch(value) &&
            RegExp(r'(?!\p{Script=Latin})\p{L}', unicode: true)
                .hasMatch(value)) &&
        !RegExp(r'[。．｡！？…।؟۔、，；؛]$').hasMatch(value) &&
        !(language?.code == 'tr' &&
            RegExp(r"['’]\p{L}{1,4}$", unicode: true).hasMatch(value)) &&
        !(isQuestion && value.endsWith('?')) &&
        !_isEverydayWord(value) &&
        !_isOtherEverydayWord(value);
    return isClear ? _take(label, value, end) : _leaveOut(label, start);
  }

  /// "Add Netflix password please".
  static bool _isEverydayWord(String value) => RegExp(
          r'^(?:please|too|also|field|login|account|details?|record|entry|and|for|of|to|as|here|now|manager)[.!?]*$',
          caseSensitive: false)
      .hasMatch(value);

  int _secretEnd(int start) {
    final firstEnd = _firstSpace(body, start);
    for (final next in labels) {
      if (_isAfterValue(next, start, firstEnd) &&
          _endsSecret(next) &&
          _hasValue(next)) {
        return next.start;
      }
    }
    return body.length;
  }

  /// Goes past a secret word that no value follows.
  int _pass(_Label label) {
    _bareSecret = label;
    return label.end;
  }

  int _take(_Label label, String value, int end) {
    _titleEnd ??= label.start;
    if (secrets.containsKey(label.kind)) {
      // Two passwords: the form has one place, and either could be meant.
      secrets.remove(label.kind);
      _isUnclear = true;
    } else {
      secrets[label.kind!] = value;
    }
    return end;
  }

  int _leaveOut(_Label label, int start) {
    _titleEnd ??= label.start;
    _isUnclear = true;
    return _secretEnd(start);
  }

  String _title() {
    var title = body.substring(0, _titleEnd ?? body.length);
    // "change Netflix to abc" does not say what abc is.
    if (isChange && _titleEnd == null) {
      title = _cut(title,
          RegExp(r'\s+(?:to|as)\s.*$|\s*[:=：].*$', caseSensitive: false));
    }
    final hasSecret = labels.any((label) => label.kind != null);
    if (hasSecret) {
      final first = labels.firstWhere((label) => label.kind != null);
      if (_isWithPassword(first)) {
        _isUnclear = true;
        return '';
      }
      if (_endsLikePassword(title)) {
        _isUnclear = true;
        title = title.replaceFirst(_lastWord, '');
      }
    }
    if (_isNamedBySecret || hasSecret) {
      // "Tiger42 is the password", "password for Netflix: Tiger42".
      title = _cut(
          title,
          _isNamedBySecret
              ? RegExp(r'\s+(?:is|to|as)\s.*$|\s*[:=].*$', caseSensitive: false)
              : RegExp(r'\S+\s+(?:is|as)(?:\s.*)?$', caseSensitive: false));
      if (language != null) title = _cut(title, RecordRequest._otherIs);
    }
    final bare = _bareSecret;
    if (_isNamedBySecret || bare != null) {
      title = _withoutSecretBefore(
          title, bare == null ? SecretKind.password : bare.kind!);
    }
    String before;
    do {
      before = title;
      title = title
          .replaceAll(RegExp(r'^[\s,;:.(]+|[\s,;:.(!?]+$'), '')
          .replaceAll(
              RegExp('(?:^|[\\s,;:]+)(?:${RecordRequest._titleJunk})\$',
                  caseSensitive: false),
              '');
      final words = _secretsIn(title);
      if (words.isNotEmpty &&
          words.last.kind == SecretKind.password &&
          words.last.end == title.length) {
        title = title.substring(0, words.last.start);
      }
      if (language != null) {
        title = _withoutFillers(title)
            .replaceFirst(RegExp(r'[\s，、；：。！（،؛।的の]+$'), '');
      }
    } while (title != before);
    return language != null && _isOtherEverydayWord(title) ? '' : title;
  }

  /// "Netflix tiger password" and "4821 SBI mpin": the secret came first.
  String _withoutSecretBefore(String title, SecretKind kind) {
    final words = title.split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
    final kept = <String>[];
    var nameWords = 0;
    for (final word in words) {
      final core = word.toLowerCase().replaceAll(RegExp(r'[,;:.()]'), '');
      final isDigits = RegExp(r'^\p{Nd}{3,}$', unicode: true).hasMatch(core);
      final isSecret = isDigits ||
          SecretWords.looksSecret(word) ||
          kind == SecretKind.password &&
              nameWords > 0 &&
              core.length > 3 &&
              !RecordRequest._nameWords.contains(core) &&
              SecretWords.find(word).isEmpty;
      if (isSecret) {
        _isUnclear = true;
      } else {
        kept.add(word);
        if (core.isNotEmpty) nameWords++;
      }
    }
    return kept.join(' ');
  }

  String _cut(String title, RegExp pattern) {
    final cut = title.replaceFirst(pattern, '');
    if (cut != title) _isUnclear = true;
    return cut;
  }
}
