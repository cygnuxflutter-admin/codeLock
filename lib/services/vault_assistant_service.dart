import 'dart:math' as math;

import 'package:code_lock/models/get_database/get_description.dart';
import 'package:code_lock/models/get_database/get_titles.dart';
import 'package:code_lock/services/secret_words.dart';
import 'package:code_lock/services/vault_insights_service.dart';

/// What a question is about. Suggestions carry their topic directly.
enum AssistantTopic {
  forgotPasscode,
  reused,
  weak,
  expiring,
  backup,
  twoFactor,
  strongPassword,
  count,
  privacy,
  health,
  appLock,
  findRecord,
  help,
}

/// A button offered under a reply.
enum AssistantAction { openBackup, openGenerator, openSettings }

class AssistantSuggestion {
  final String label;
  final AssistantTopic topic;

  /// Set when the suggestion looks up one record.
  final String? titleId;

  const AssistantSuggestion(this.label, this.topic, {this.titleId});
}

/// How the user opens the assistant from the home screen.
enum AssistantStart { type, photo, voice }

/// One value of a found record.
class AssistantField {
  final String name;
  final String value;
  final bool isSensitive;

  const AssistantField({
    required this.name,
    required this.value,
    required this.isSensitive,
  });
}

/// A record shown under a reply. [note] explains why it is listed.
class AssistantRecord {
  final TitleModel title;
  final String? note;
  final List<AssistantField> fields;

  const AssistantRecord({
    required this.title,
    this.note,
    this.fields = const [],
  });
}

class AssistantReply {
  final String text;
  final List<AssistantRecord> records;
  final AssistantAction? action;

  const AssistantReply(this.text, {this.records = const [], this.action});
}

/// Answers questions about the open vault with fixed rules, on the device.
///
/// It has no network, storage or logging code: questions and answers exist only
/// in the memory of the screen that shows them. Keep it that way, because the
/// privacy text in the app promises it.
class VaultAssistantService {
  const VaultAssistantService({
    required this.titles,
    required this.descriptions,
    required this.insights,
    required this.categoryNameFor,
  });

  final List<TitleModel> titles;
  final List<DescriptionModel> descriptions;
  final VaultInsightsSummary insights;
  final String Function(String? catId) categoryNameFor;

  static const int _maxRecords = 5;

  /// Words that carry no meaning for a lookup, in English and in the Gujarati
  /// and Hindi people type with English letters.
  static const Set<String> _fillerWords = {
    'a', 'an', 'the', 'my', 'me', 'i', 'is', 'are', 'am', 'was', 'do', 'does',
    'did', 'have', 'has', 'can', 'could', 'you', 'your', 'to', 'of', 'for',
    'in', 'on', 'at', 'and', 'or', 'with', 'it', 'this', 'that', 'what',
    'whats', 'which', 'where', 'when', 'how', 'why', 'who', 'please', 'show',
    'find', 'give', 'get', 'tell', 'open', 'search', 'see', 'need', 'want',
    'all', 'any', 'soon', 'saved', 'password', 'passwords', 'pass', 'pwd',
    'login', 'logins', 'account', 'details', 'detail', 'record', 'records',
    's', 'up', 'date', 'not', 'if', 'be', 'about',
    // Gujarati
    'mara', 'maro', 'mari', 'maru', 'mane', 'mare', 'nu', 'no', 'na', 'ni',
    'ne', 'aapo', 'aap', 'api', 'apo', 'batavo', 'batav', 'joiye', 'joie',
    'joye', 'joiae', 'chhe', 'che', 'shu', 'su', 'kai', 'kayu', 'kaya', 'kem',
    'karvu', 'karo', 'ane', 'aa', 'te', 'ma', 'thi', 'kadho', 'shodho', 'shodh',
    // Hindi
    'mera', 'meri', 'mere', 'mujhe', 'ka', 'ki', 'ke', 'ko', 'kya', 'hai',
    'hain', 'dikhao', 'batao', 'chahiye', 'kaise', 'kare', 'karna', 'se',
    'dhundo', 'aur',
    'પાસવર્ડ', 'મારો', 'મારા', 'મારું', 'મારી', 'છે', 'બતાવો', 'આપો', 'નો', 'ના', 'નું',
    'पासवर्ड', 'मेरा', 'मेरे', 'मेरी', 'है', 'दिखाओ', 'बताओ', 'का', 'के', 'की',
  };

  /// Everyday words that can also be part of a record name. They are skipped
  /// when the question already has a topic, as in "does it work offline".
  static const Set<String> _everydayWords = {
    'work', 'works', 'working', 'without', 'use', 'using', 'change', 'keep',
    'phone', 'mobile', 'app', 'vault', 'long', 'good', 'ok', 'time',
  };

  /// Checked in this order, so a more specific topic wins.
  static const Map<AssistantTopic, Set<String>> _topicWords = {
    AssistantTopic.forgotPasscode: {
      'forgot', 'forget', 'forgotten', 'recover', 'bhuli', 'bhul', 'bhool',
    },
    AssistantTopic.reused: {
      'reused', 'reuse', 'reusing', 'duplicate', 'duplicates', 'same',
      'repeated', 'repeat', 'sarkha', 'sarkho',
    },
    AssistantTopic.weak: {
      'weak', 'weakest', 'kamjor', 'kamzor', 'nabla', 'bad',
      'નબળા', 'કમજોર', 'कमजोर',
    },
    AssistantTopic.expiring: {
      'expire', 'expires', 'expired', 'expiring', 'expiry', 'renew', 'renewal',
      'due',
    },
    AssistantTopic.backup: {
      'backup', 'backups', 'back', 'restore', 'drive', 'export',
      'બેકઅપ', 'बैकअप',
    },
    AssistantTopic.twoFactor: {
      '2fa', 'otp', 'totp', 'authenticator', 'code', 'codes',
    },
    AssistantTopic.strongPassword: {
      'strong', 'stronger', 'tip', 'tips', 'better', 'improve', 'create',
      'make', 'generate', 'generator', 'random', 'new', 'majbut', 'mazboot',
      'banavo', 'banavvo', 'banao', 'suggest',
    },
    AssistantTopic.count: {'many', 'count', 'total', 'ketla', 'kitne'},
    AssistantTopic.privacy: {
      'private', 'privacy', 'offline', 'internet', 'online', 'server',
      'upload', 'leak', 'trust', 'data', 'share', 'policy',
    },
    AssistantTopic.health: {
      'secure', 'security', 'safe', 'safety', 'score', 'health', 'audit',
      'check', 'hack', 'hacked', 'risk', 'surakshit', 'suraksha', 'salamat',
      'secutiy', 'securty', 'સુરક્ષા', 'સુરક્ષિત', 'સલામત', 'सुरक्षा', 'सुरक्षित',
    },
    AssistantTopic.appLock: {
      'lock', 'autolock', 'fingerprint', 'face', 'biometric', 'screenshot',
      'screenshots', 'passcode',
    },
    AssistantTopic.help: {'hi', 'hello', 'hey', 'help', 'namaste', 'thanks'},
  };

  static List<String> _words(String text) => text
      .toLowerCase()
      .split(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true))
      .where((w) => w.isNotEmpty)
      .toList();

  static AssistantTopic? _topicOf(List<String> words) {
    for (final entry in _topicWords.entries) {
      if (words.any(entry.value.contains)) return entry.key;
    }
    return null;
  }

  /// Shown as soon as the assistant opens. Only what applies to this vault.
  List<AssistantSuggestion> suggestions() {
    final audit = insights.auditReport;
    return [
      const AssistantSuggestion(
          'How safe is my vault?', AssistantTopic.health),
      if (audit.weakCount > 0)
        AssistantSuggestion(
            'Show weak passwords (${audit.weakCount})', AssistantTopic.weak),
      if (audit.duplicateCount > 0)
        const AssistantSuggestion(
            'Show reused passwords', AssistantTopic.reused),
      if (insights.expiringItems.isNotEmpty)
        const AssistantSuggestion(
            'What is expiring soon?', AssistantTopic.expiring),
      for (final title in insights.frequentlyUsedTitles.take(2))
        if ((title.titleName ?? '').trim().isNotEmpty)
          AssistantSuggestion(
            'Find ${title.titleName!.trim()}',
            AssistantTopic.findRecord,
            titleId: title.titleId,
          ),
      const AssistantSuggestion(
          'Is my backup up to date?', AssistantTopic.backup),
      const AssistantSuggestion(
          'How do I make a strong password?', AssistantTopic.strongPassword),
      const AssistantSuggestion(
          'Does my data stay private?', AssistantTopic.privacy),
    ];
  }

  AssistantReply answerSuggestion(AssistantSuggestion suggestion) {
    if (suggestion.titleId != null) {
      final match =
          titles.where((t) => t.titleId == suggestion.titleId).toList();
      if (match.isNotEmpty) return _foundReply(match);
    }
    return answerTopic(suggestion.topic);
  }

  /// [question] for the chat, without anything that can be a password or code.
  ///
  /// After a word such as "password" only words the app knows are shown: record
  /// names, topics and small words. Before it, words with digits or symbols are
  /// hidden too, as in "Tiger#42 is my password".
  String shown(String question) {
    final secrets = SecretWords.find(question);
    if (secrets.isEmpty) return SecretWords.hideLoose(question);
    final known = {
      ..._fillerWords,
      ..._everydayWords,
      for (final words in _topicWords.values) ...words,
      for (final title in titles) ...[
        ..._words(title.titleName ?? ''),
        ..._words(categoryNameFor(title.catId)),
      ],
    };
    bool isKnown(String token) =>
        RegExp(r"^[\p{L}\p{M}\p{N}&'/-]*[?.,!]*$", unicode: true)
            .hasMatch(token) &&
        _words(token).every(known.contains);
    // The words themselves, as in "wifi key" or "security code".
    bool isSecretWord(Match token) => secrets.any((secret) =>
        token.start >= secret.start &&
        question
            .substring(secret.end, token.end < secret.end ? secret.end : token.end)
            .replaceAll(RegExp(r'[?.,!:]'), '')
            .isEmpty);

    final text = StringBuffer();
    var at = 0;
    for (final token in RegExp(r'\S+').allMatches(question)) {
      final word = token.group(0)!;
      final isAfter = token.end > secrets.first.end;
      final isHidden = !isSecretWord(token) &&
          !isKnown(word) &&
          (isAfter ||
              RegExp(r"[^\p{L}\p{M}.,!?'-]", unicode: true).hasMatch(word));
      text.write(question.substring(at, token.start));
      text.write(isHidden ? SecretWords.hidden : word);
      // A password can have spaces.
      if (isHidden && isAfter) return text.toString();
      at = token.end;
    }
    return text.toString();
  }

  /// Answers typed text: a record that is named wins over a general topic.
  AssistantReply answer(String question) {
    final words = _words(question);
    if (words.isEmpty) return answerTopic(AssistantTopic.help);

    final meaningful = words.where((w) => !_fillerWords.contains(w)).toList();
    final topic = _topicOf(meaningful);

    final named = _titlesFullyNamedIn(meaningful.toSet());
    if (named.isNotEmpty) return _foundReply(named);

    final searchWords = topic == null
        ? meaningful
        : meaningful
            .where((w) =>
                !_topicWords[topic]!.contains(w) &&
                !_everydayWords.contains(w))
            .toList();
    final matches = _findTitles(searchWords);
    if (matches.isNotEmpty) return _foundReply(matches);

    if (topic != null) return answerTopic(topic);
    if (meaningful.isEmpty) return answerTopic(AssistantTopic.findRecord);
    // Never repeats what the chat hides.
    final name = _words(shown(question))
        .where((w) => !_fillerWords.contains(w))
        .join(' ');
    if (name.isEmpty) return answerTopic(AssistantTopic.findRecord);
    return AssistantReply(
      'I could not find a record named "$name". Check the '
      'spelling, or type part of the name you saved it under.',
    );
  }

  AssistantReply answerTopic(AssistantTopic topic) {
    switch (topic) {
      case AssistantTopic.health:
        return _healthReply();
      case AssistantTopic.weak:
        return _issuesReply(weak: true);
      case AssistantTopic.reused:
        return _issuesReply(weak: false);
      case AssistantTopic.expiring:
        return _expiringReply();
      case AssistantTopic.backup:
        return _backupReply();
      case AssistantTopic.twoFactor:
        return _twoFactorReply();
      case AssistantTopic.count:
        final passwords = insights.auditReport.total;
        return AssistantReply(
          'You have ${_plural(titles.length, 'record')}, with '
          '${_plural(passwords, 'saved password')}.',
        );
      case AssistantTopic.strongPassword:
        return const AssistantReply(
          'Use at least 14 characters, mix letters, numbers and symbols, and '
          'use a different password for every account. Avoid names, birthdays '
          'and phone numbers. The generator makes one for you.',
          action: AssistantAction.openGenerator,
        );
      case AssistantTopic.privacy:
        return const AssistantReply(
          'I work without internet. I read your records on this phone to '
          'answer you, and CodeLock does not save or send your questions or my '
          'answers. If you ask by voice, your phone\'s speech service hears it. '
          'This chat is cleared when you close it. Backups leave the phone '
          'only when you start one.',
        );
      case AssistantTopic.forgotPasscode:
        return const AssistantReply(
          'CodeLock cannot recover a forgotten passcode, so keep it somewhere '
          'safe. While you are unlocked, you can change it in Settings if you '
          'still know the current one.',
          action: AssistantAction.openSettings,
        );
      case AssistantTopic.appLock:
        return const AssistantReply(
          'In Settings you can change your passcode, turn on fingerprint or '
          'face unlock, block screenshots and choose how quickly the app locks.',
          action: AssistantAction.openSettings,
        );
      case AssistantTopic.findRecord:
        return const AssistantReply(
          'Type the name of the record, for example "Gmail" or "SBI", and I '
          'will find it.',
        );
      case AssistantTopic.help:
        return const AssistantReply(
          'I can find a record by name, add a new one and check how safe your '
          'vault is. Type a name, or something like "Add Netflix, username '
          'asha".',
        );
    }
  }

  AssistantReply _healthReply() {
    final audit = insights.auditReport;
    const advice = {
      VaultChecklistAction.biometrics: 'Turn on fingerprint or face unlock',
      VaultChecklistAction.screenSecurity: 'Turn on Screen Security',
      VaultChecklistAction.passwordAudit: 'Replace weak and reused passwords',
      VaultChecklistAction.backup: 'Make a new backup',
    };
    final todo = [
      for (final item in insights.checklist)
        if (!item.completed &&
            (item.action != VaultChecklistAction.passwordAudit ||
                audit.hasIssues))
          advice[item.action]!,
    ];
    final passwords = audit.total == 0
        ? 'There are no saved passwords to check yet.'
        : audit.hasIssues
            ? 'Out of ${_plural(audit.total, 'password')}, ${audit.weakCount} '
                '${audit.weakCount == 1 ? 'is' : 'are'} weak and '
                '${audit.duplicateCount} reused.'
            : 'Your saved passwords are strong and all different.';
    final next = todo.isEmpty
        ? '\n\nNothing needs your attention.'
        : '\n\nTo improve it:\n${todo.map((t) => '•  $t').join('\n')}';
    return AssistantReply(
      'Your security score is ${insights.healthScore} out of 100. '
      '$passwords$next',
      action: AssistantAction.openSettings,
    );
  }

  AssistantReply _issuesReply({required bool weak}) {
    final issues = insights.auditReport.issues
        .where((i) => weak ? i.isWeak : i.isDuplicate)
        .toList();
    if (insights.auditReport.total == 0) {
      return const AssistantReply(
          'There are no saved passwords to check yet.');
    }
    if (issues.isEmpty) {
      return AssistantReply(weak
          ? 'Good news: none of your saved passwords are weak.'
          : 'Good news: every saved password is different.');
    }
    return AssistantReply(
      weak
          ? 'These passwords are easy to guess. Open one and change it, first '
              'on the website and then here.'
          : 'These records share a password. If one leaks, the others are at '
              'risk too. Give each one its own password.',
      records: [
        for (final issue in issues)
          if (_titleById(issue.titleId) != null)
            AssistantRecord(
              title: _titleById(issue.titleId)!,
              note: weak
                  ? '${issue.fieldName}: ${issue.strengthLabel}'
                  : '${issue.fieldName}: reused',
            ),
      ],
    );
  }

  AssistantReply _expiringReply() {
    if (insights.expiringItems.isEmpty) {
      return const AssistantReply(
        'Nothing with an expiry date needs attention in the next '
        '${VaultInsightsService.expiryLookaheadDays} days.',
      );
    }
    return AssistantReply(
      'These need attention:',
      records: [
        for (final item in insights.expiringItems)
          if (_titleById(item.titleId) != null)
            AssistantRecord(
              title: _titleById(item.titleId)!,
              note: '${item.fieldName}: ${item.statusLabel}',
            ),
      ],
    );
  }

  AssistantReply _backupReply() {
    final days = insights.daysSinceBackup;
    final String text;
    if (days == null) {
      text = 'You have not made a backup yet. If this phone is lost, your '
          'records are lost with it.';
    } else if (insights.hasBackupReminder) {
      text = 'Your last backup was $days days ago. Make a new one so recent '
          'changes are included.';
    } else {
      text = days == 0
          ? 'Yes. You backed up today.'
          : 'Yes. Your last backup was ${_plural(days, 'day')} ago.';
    }
    return AssistantReply(text, action: AssistantAction.openBackup);
  }

  AssistantReply _twoFactorReply() {
    if (insights.totpItems.isEmpty) {
      return const AssistantReply(
        'You have no 2FA codes saved. Add a "2FA Secret" field to a record '
        'and its code will appear in CodeLock.',
      );
    }
    return AssistantReply(
      'These records have a 2FA code. Open one to see it.',
      records: [
        for (final item in insights.totpItems)
          if (_titleById(item.titleId) != null)
            AssistantRecord(title: _titleById(item.titleId)!, note: '2FA code'),
      ],
    );
  }

  AssistantReply _foundReply(List<TitleModel> found) {
    final shown = found.take(_maxRecords).toList();
    final String text;
    if (found.length == 1) {
      text = 'Here is ${found.first.titleName?.trim() ?? 'your record'}. '
          'Tap the eye to show a hidden value.';
    } else if (found.length > shown.length) {
      text = 'I found ${found.length} matching records. Here are the closest '
          '${shown.length}. Type more of the name to narrow it down.';
    } else {
      text = 'I found ${found.length} matching records.';
    }
    return AssistantReply(
      text,
      records: [
        for (final title in shown)
          AssistantRecord(
            title: title,
            note: categoryNameFor(title.catId),
            fields: fieldsOf(title.titleId, descriptions),
          ),
      ],
    );
  }

  /// The filled-in values of a record, with secrets marked as sensitive.
  static List<AssistantField> fieldsOf(
      String? titleId, List<DescriptionModel> descriptions) {
    if (titleId == null) return const [];
    final fields = <AssistantField>[];
    for (final item in descriptions) {
      if (item.titleId != titleId) continue;
      final value = (item.value?.text ?? '').trim();
      final type = (item.subFieldType ?? '').trim();
      // Photos and 2FA secrets belong on the record screen.
      if (value.isEmpty || value == 'null' || type == '5' || type == '11') {
        continue;
      }
      final name = (item.subName ?? '').trim();
      final lower = name.toLowerCase();
      if (lower.contains('2fa') || lower.contains('totp')) continue;
      fields.add(AssistantField(
        name: name.isEmpty ? 'Value' : name,
        value: value,
        isSensitive: VaultInsightsService.isPasswordField(item) ||
            (type != '4' &&
                (const ['cvv', 'cvc', 'secret', 'key', 'number', 'otp', 'code',
                      'seed', 'phrase', 'recovery', 'aadhaar', 'aadhar'] //
                        .any(lower.contains) ||
                    RegExp(r'\b(?:no|num|pan)\b').hasMatch(lower))),
      ));
    }
    return fields;
  }

  TitleModel? _titleById(String titleId) {
    for (final title in titles) {
      if (title.titleId == titleId) return title;
    }
    return null;
  }

  /// Records whose whole name appears in the question.
  List<TitleModel> _titlesFullyNamedIn(Set<String> questionWords) {
    return titles.where((title) {
      final nameWords = _words(title.titleName ?? '')
          .where((w) => !_fillerWords.contains(w))
          .toList();
      return nameWords.isNotEmpty && nameWords.every(questionWords.contains);
    }).toList();
  }

  List<TitleModel> _findTitles(List<String> searchWords) {
    if (searchWords.isEmpty) return const [];
    final scored = <MapEntry<TitleModel, double>>[];
    for (final title in titles) {
      final nameWords = _words(title.titleName ?? '');
      final categoryWords = _words(categoryNameFor(title.catId));
      double score = 0;
      for (final word in searchWords) {
        double best = 0;
        for (final name in nameWords) {
          best = math.max(best, _similarity(word, name));
        }
        if (best == 0 && word.length >= 3 && categoryWords.contains(word)) {
          best = 0.5;
        }
        score += best;
      }
      if (score > 0) scored.add(MapEntry(title, score));
    }
    if (scored.isEmpty) return const [];
    scored.sort((a, b) {
      final byScore = b.value.compareTo(a.value);
      if (byScore != 0) return byScore;
      final aOpened = int.tryParse(a.key.openedCount ?? '0') ?? 0;
      final bOpened = int.tryParse(b.key.openedCount ?? '0') ?? 0;
      return bOpened.compareTo(aOpened);
    });
    // Drop much weaker matches once there is a clear one.
    final cutoff = scored.first.value / 2;
    return [
      for (final entry in scored)
        if (entry.value >= cutoff) entry.key,
    ];
  }

  /// 3 for the same word, less for a prefix, part or small typing mistake.
  static double _similarity(String typed, String name) {
    if (typed == name) return 3;
    if (typed.length >= 2 && name.startsWith(typed)) return 2;
    if (typed.length >= 3 && name.contains(typed)) return 1.5;
    if (name.length >= 4 && typed.startsWith(name)) return 1.5;
    final allowed = typed.length >= 7 ? 2 : (typed.length >= 4 ? 1 : 0);
    if (allowed > 0 &&
        name.length >= 4 &&
        (typed.length - name.length).abs() <= allowed &&
        SecretWords.editDistance(typed, name) <= allowed) {
      return 1;
    }
    return 0;
  }

  static String _plural(int count, String noun) =>
      '$count $noun${count == 1 ? '' : 's'}';
}
