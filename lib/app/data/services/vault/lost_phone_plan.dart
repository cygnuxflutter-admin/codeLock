import 'dart:convert';

import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';

/// In the order to secure them after a phone is lost.
enum AccountKind { email, bank, upi, card, login }

class LostPlanItem {
  final String titleId;
  final String name;
  final AccountKind kind;

  /// A helpline found in the record, never any other value.
  final String helpline;

  const LostPlanItem({
    required this.titleId,
    required this.name,
    required this.kind,
    this.helpline = '',
  });

  bool get isUrgent => kind == AccountKind.email || kind == AccountKind.bank;

  bool get wantsHelpline =>
      kind == AccountKind.bank || kind == AccountKind.card;

  String get reason {
    switch (kind) {
      case AccountKind.email:
        return 'Can reset most other passwords';
      case AccountKind.bank:
        return 'Bank account';
      case AccountKind.upi:
        return 'Linked to your SIM';
      case AccountKind.card:
        return 'Ask the bank to block it';
      case AccountKind.login:
        return 'Online account';
    }
  }
}

class LostPlanStep {
  final String title;
  final String detail;

  const LostPlanStep(this.title, this.detail);
}

/// Works out which accounts to secure first, and the plan to keep elsewhere.
/// The plan has names, order and helplines, never passwords or numbers.
class LostPhonePlan {
  LostPhonePlan(
      {Set<String>? skipped,
      Set<String>? added,
      Map<String, String>? helplines})
      : skipped = skipped ?? {},
        added = added ?? {},
        helplines = helplines ?? {};

  /// Accounts the user took out, and online accounts they put in.
  final Set<String> skipped;
  final Set<String> added;

  /// Helplines typed into the plan, by record.
  final Map<String, String> helplines;

  factory LostPhonePlan.load() {
    try {
      final data =
          jsonDecode(LocalData.getText(SharedKey.lostPhonePlan)) as Map;
      return LostPhonePlan(
        skipped: Set<String>.from(data['skipped'] as List),
        added: Set<String>.from(data['added'] as List),
        helplines: Map<String, String>.from(data['helplines'] as Map),
      );
    } catch (_) {
      return LostPhonePlan();
    }
  }

  Future<void> save() => LocalData.setText(
        SharedKey.lostPhonePlan,
        jsonEncode({
          'skipped': skipped.toList(),
          'added': added.toList(),
          'helplines': helplines,
        }),
      );

  bool includes(LostPlanItem item) => item.kind == AccountKind.login
      ? added.contains(item.titleId)
      : !skipped.contains(item.titleId);

  void toggle(LostPlanItem item) {
    final set = item.kind == AccountKind.login ? added : skipped;
    if (!set.remove(item.titleId)) set.add(item.titleId);
  }

  String helplineFor(LostPlanItem item) =>
      helplines[item.titleId] ?? item.helpline;

  static final RegExp _emailWords =
      RegExp(r'\b(e-?mail|gmail|outlook|hotmail|yahoo|proton ?mail|icloud)\b');
  static final RegExp _upiWords =
      RegExp(r'\b(upi|gpay|google pay|phone ?pe|paytm|bhim)\b');
  static final RegExp _cardWords = RegExp(r'\b(credit|debit|atm) cards?\b');
  static final RegExp _bankWords = RegExp(r'\b(bank|banks|banking)\b');
  static final RegExp _helplineWords =
      RegExp(r'help ?line|customer care|support (number|phone)|toll ?free');

  /// Null for a record that is not an account, such as a passport.
  static AccountKind? kindOf({
    required String category,
    required String name,
    required bool hasPassword,
  }) {
    final group = category.toLowerCase();
    final title = name.toLowerCase();
    if (_emailWords.hasMatch(title)) return AccountKind.email;
    if (_upiWords.hasMatch(title)) return AccountKind.upi;
    if (_cardWords.hasMatch(title) || _cardWords.hasMatch(group)) {
      return AccountKind.card;
    }
    if (_emailWords.hasMatch(group)) return AccountKind.email;
    if (_bankWords.hasMatch(title) || _bankWords.hasMatch(group)) {
      return AccountKind.bank;
    }
    return hasPassword ? AccountKind.login : null;
  }

  static List<LostPlanItem> itemsFrom({
    required List<TitleModel> titles,
    required List<DescriptionModel> descriptions,
    required String Function(String? catId) categoryNameFor,
  }) {
    final items = <LostPlanItem>[];
    for (final title in titles) {
      final id = title.titleId;
      final name = (title.titleName ?? '').trim();
      if (id == null || name.isEmpty) continue;
      final fields = descriptions.where((d) => d.titleId == id).toList();
      final kind = kindOf(
        category: categoryNameFor(title.catId),
        name: name,
        hasPassword: fields.any((d) =>
            VaultInsightsService.isPasswordField(d) &&
            (d.value?.text ?? '').isNotEmpty),
      );
      if (kind == null) continue;
      String helpline = '';
      for (final field in fields) {
        if (_helplineWords.hasMatch((field.subName ?? '').toLowerCase())) {
          helpline = (field.value?.text ?? '').trim();
          if (helpline.isNotEmpty) break;
        }
      }
      items.add(LostPlanItem(
          titleId: id, name: name, kind: kind, helpline: helpline));
    }
    items.sort((a, b) {
      final byKind = a.kind.index.compareTo(b.kind.index);
      return byKind != 0
          ? byKind
          : a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return items;
  }

  LostPlanStep _stepFor(LostPlanItem item) {
    final number = helplineFor(item);
    String call(String fallback) => number.isEmpty ? fallback : 'Call $number';

    switch (item.kind) {
      case AccountKind.email:
        return LostPlanStep('${item.name}: sign out the lost phone',
            'Then change the password');
      case AccountKind.bank:
        return LostPlanStep('${item.name}: block UPI and net banking',
            call('Call the bank helpline'));
      case AccountKind.upi:
        return LostPlanStep(
            '${item.name}: block it', 'Ask the app\'s support, or your bank');
      case AccountKind.card:
        return LostPlanStep('${item.name}: block the card',
            call('Call the number on your statement'));
      case AccountKind.login:
        return LostPlanStep(
            '${item.name}: change the password', 'Sign out other devices');
    }
  }

  List<LostPlanStep> steps(List<LostPlanItem> items) => [
        const LostPlanStep('Block the SIM', 'Call your mobile company'),
        for (final item in items.where(includes)) _stepFor(item),
        const LostPlanStep('File a police report',
            'Keep a copy, you need it for the next step'),
        const LostPlanStep('Block the handset',
            'In India: sancharsaathi.gov.in, with a new SIM'),
      ];

  String shareText(List<LostPlanItem> items) {
    final list = steps(items);
    return [
      'My lost phone plan',
      'Use any other phone. The SIM comes first, because OTPs go to it.',
      '',
      for (int i = 0; i < list.length; i++)
        '${i + 1}. ${list[i].title}. ${list[i].detail}.',
      '',
      'Money already gone? In India, call 1930 straight away.',
    ].join('\n');
  }
}
