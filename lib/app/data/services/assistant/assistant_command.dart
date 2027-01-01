import 'package:code_lock/app/data/services/assistant/assistant_language.dart';

/// A setting the assistant can change, explain or open.
enum AppSetting {
  theme,
  color,
  textSize,
  screenSecurity,
  autoLock,
  clipboard,
  fingerprint,
  passcode,
  language,
  autofill,
}

/// What "delete ..." is about. It never decides by itself: the user taps first.
class DeleteRequest {
  const DeleteRequest(this.isClear, this.name);

  /// Besides the name there are only words that are part of the command.
  final bool isClear;

  /// The words that are not part of the command. For finding a record whose name
  /// was not typed in full.
  final String name;

  static const _commandWords = {
    AssistantWord.delete,
    AssistantWord.filler,
    AssistantWord.also,
  };

  /// These ask for something else than a whole record, or for nothing.
  static const _otherWords = {
    AssistantWord.negation,
    AssistantWord.password,
    AssistantWord.pin,
    AssistantWord.user,
  };

  /// Null when [question] does not ask to delete one record: "do not delete",
  /// "delete the password of ..." or no name at all.
  static DeleteRequest? parse(String question, AssistantLanguage language,
      {Set<String> recordName = const {}}) {
    final tokens = language.tokensOf(question, isCommand: true);
    final about = SettingRequest.wordsIn(tokens, language);
    if (about.any((words) => words.contains(AssistantWord.negation))) {
      return null;
    }
    final rest = <String>[];
    var isClear = true, isOther = false;
    for (var i = 0; i < tokens.length; i++) {
      final isCommand = about[i].any(_commandWords.contains);
      if (recordName.contains(tokens[i].text)) continue;
      if (about[i].any(_otherWords.contains)) isOther = true;
      if (isCommand) continue;
      isClear = false;
      rest.add(question.substring(tokens[i].start, tokens[i].end).trim());
    }
    if (isOther || recordName.isEmpty && rest.isEmpty) return null;
    return DeleteRequest(isClear, rest.join(' '));
  }
}

/// What a typed sentence asks about a setting.
///
/// [value] is set only when every word is known, none of them says "not" and
/// they fit one value. Otherwise the user has to choose.
class SettingRequest {
  final AppSetting setting;

  /// "dark", "on", "30", "bigger" and such. A color is its place in the presets.
  final String? value;

  /// The sentence asks for a change, but not clearly which one.
  final bool isUnclear;

  const SettingRequest(this.setting, {this.value, this.isUnclear = false});

  static const _settingOf = {
    AssistantWord.theme: AppSetting.theme,
    AssistantWord.dark: AppSetting.theme,
    AssistantWord.light: AppSetting.theme,
    AssistantWord.color: AppSetting.color,
    AssistantWord.textSize: AppSetting.textSize,
    AssistantWord.screenshot: AppSetting.screenSecurity,
    AssistantWord.autoLock: AppSetting.autoLock,
    AssistantWord.clipboard: AppSetting.clipboard,
    AssistantWord.finger: AppSetting.fingerprint,
    AssistantWord.passcode: AppSetting.passcode,
    AssistantWord.language: AppSetting.language,
    AssistantWord.autofill: AppSetting.autofill,
  };

  /// Color names in English and in Gujarati and Hindi with English letters.
  static const _colors = [
    {'emerald', 'green', 'lilo', 'lila', 'hara'},
    {'indigo'},
    {'cyan'},
    {'purple', 'violet', 'jambli'},
    {'amber', 'orange', 'yellow', 'narangi', 'pilo'},
    {'red', 'rose', 'crimson', 'pink', 'lal', 'laal'},
    {'blue', 'cobalt', 'vadli', 'neela'},
    {'teal', 'mint'},
  ];

  static final _screenSecurity =
      RegExp(r'screen\s*security', caseSensitive: false);

  static final _amount = RegExp(r'^(\d{1,4})(?:s|sec|secs|seconds?)?$');

  static const _zeros = [
    0x660, 0x6F0, 0x966, 0x9E6, 0xA66, 0xAE6, 0xBE6, 0xC66, 0xCE6, 0xD66, //
    0xE50,
  ];

  /// [text] with digits such as "૩૦" as "30".
  static String _withPlainDigits(String text) =>
      String.fromCharCodes(text.codeUnits.map((unit) {
        for (final zero in _zeros) {
          if (unit >= zero && unit < zero + 10) return 0x30 + unit - zero;
        }
        return unit;
      }));

  /// Words of [language], and English ones where it knows none.
  static List<Set<AssistantWord>> wordsIn(
      List<WordToken> tokens, AssistantLanguage language) {
    final about = [for (final _ in tokens) <AssistantWord>{}];
    for (final source in {language, AssistantLanguage.english}) {
      for (final hit in source.hitsIn(tokens, isCommand: true)) {
        final places = about.sublist(hit.start, hit.end);
        if (places.any((words) => words.isNotEmpty)) continue;
        for (final words in places) {
          words.addAll(hit.about);
        }
      }
    }
    return about;
  }

  /// Null when [question] is about something else. [names] are the words of
  /// record names.
  static SettingRequest? parse(String question, AssistantLanguage language,
      {Set<String> names = const {}}) {
    final tokens = language.tokensOf(question, isCommand: true);
    final about = wordsIn(tokens, language);
    bool has(AssistantWord word) => about.any((words) => words.contains(word));
    if (has(AssistantWord.forgot) || has(AssistantWord.delete)) return null;

    final settings = {
      for (final words in about)
        for (final word in words)
          if (_settingOf.containsKey(word)) _settingOf[word]!,
    };
    final named = _screenSecurity.firstMatch(question);
    if (named != null) settings.add(AppSetting.screenSecurity);

    final colors = <int>{};
    final amounts = <int>[];
    final unknown = <String>[];
    var isNormal = false;
    for (var i = 0; i < tokens.length; i++) {
      final text = tokens[i].text;
      final color = _colors.indexWhere((color) => color.contains(text));
      final amount = _amount.firstMatch(_withPlainDigits(text));
      if (color >= 0) {
        colors.add(color);
      } else if (amount != null) {
        amounts.add(int.parse(amount.group(1)!));
      } else if (text == 'normal') {
        isNormal = true;
      } else if (about[i].isEmpty &&
          !(named != null &&
              tokens[i].start < named.end &&
              named.start < tokens[i].end)) {
        unknown.add(text);
      }
    }
    // "Theme color" is one setting, and so is "make it blue".
    if (settings.contains(AppSetting.color) ||
        colors.isNotEmpty && tokens.length > 1 && unknown.isEmpty) {
      settings
        ..remove(AppSetting.theme)
        ..add(AppSetting.color);
    }
    if (settings.length != 1 || unknown.any(names.contains)) return null;
    final setting = settings.first;

    final isOn = has(AssistantWord.turnOn), isOff = has(AssistantWord.turnOff);
    final isBigger = has(AssistantWord.bigger);
    final isSmaller = has(AssistantWord.smaller);
    final isDark = has(AssistantWord.dark), isLight = has(AssistantWord.light);
    final isChange = has(AssistantWord.edit) ||
        isOn ||
        isOff ||
        isBigger ||
        isSmaller ||
        amounts.isNotEmpty ||
        colors.isNotEmpty ||
        isNormal ||
        isDark ||
        isLight;
    // A longer sentence only mentions the setting.
    if (unknown.length > (isChange ? 2 : 1)) return null;
    if (setting == AppSetting.passcode && !has(AssistantWord.edit)) return null;

    String? value;
    String? onOrOff() => isOn == isOff
        ? null
        : isOn
            ? 'on'
            : 'off';
    switch (setting) {
      case AppSetting.theme:
        if (isDark != isLight && !(isOn && isOff)) {
          value = isDark != isOff ? 'dark' : 'light';
        }
        break;
      case AppSetting.color:
        if (colors.length == 1 && !isOff) value = '${colors.first}';
        break;
      case AppSetting.textSize:
        if ([isBigger, isSmaller, isNormal].where((is_) => is_).length == 1 &&
            !isOff) {
          value = isNormal
              ? 'normal'
              : isBigger
                  ? 'bigger'
                  : 'smaller';
        }
        break;
      case AppSetting.screenSecurity:
        value = onOrOff();
        // No screenshots means more security.
        if (value != null && named == null) {
          value = value == 'on' ? 'off' : 'on';
        }
        break;
      case AppSetting.autoLock:
        value = amounts.isEmpty
            ? onOrOff()
            : amounts.length == 1 &&
                    !isOff &&
                    amounts.first >= 10 &&
                    amounts.first <= 60
                ? '${amounts.first}'
                : null;
        break;
      case AppSetting.clipboard:
        if (amounts.length == 1 &&
            !isOff &&
            const {15, 30, 60}.contains(amounts.first)) {
          value = '${amounts.first}';
        }
        break;
      case AppSetting.fingerprint:
        value = onOrOff();
        break;
      case AppSetting.passcode:
      case AppSetting.language:
      case AppSetting.autofill:
        break;
    }
    final isStray = setting != AppSetting.autoLock &&
            setting != AppSetting.clipboard &&
            amounts.isNotEmpty ||
        setting != AppSetting.color && colors.isNotEmpty ||
        setting != AppSetting.textSize && (isBigger || isSmaller || isNormal) ||
        setting != AppSetting.theme && (isDark || isLight);
    if (isStray || unknown.isNotEmpty || has(AssistantWord.negation)) {
      value = null;
    }
    return SettingRequest(setting,
        value: value, isUnclear: value == null && isChange);
  }
}
