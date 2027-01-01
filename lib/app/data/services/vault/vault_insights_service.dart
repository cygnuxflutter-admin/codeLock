import 'package:code_lock/app/core/utils/field_validation_helper.dart';
import 'package:code_lock/app/core/values/code_lock_image.dart';
import 'package:code_lock/app/core/utils/password_strength_helper.dart';
import 'package:code_lock/app/data/models/get_subcat.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/security/totp_helper.dart';
import 'package:flutter/material.dart';

class PasswordAuditIssue {
  final String titleId;
  final String titleName;
  final String catId;
  final String fieldName;
  final String strengthLabel;
  final bool isWeak;
  final bool isDuplicate;

  const PasswordAuditIssue({
    required this.titleId,
    required this.titleName,
    required this.catId,
    required this.fieldName,
    required this.strengthLabel,
    required this.isWeak,
    required this.isDuplicate,
  });
}

class PasswordAuditReport {
  final int total;
  final int weakCount;
  final int fairCount;
  final int strongCount;
  final int duplicateCount;
  final List<PasswordAuditIssue> issues;

  const PasswordAuditReport({
    required this.total,
    required this.weakCount,
    required this.fairCount,
    required this.strongCount,
    required this.duplicateCount,
    required this.issues,
  });

  bool get hasIssues => weakCount > 0 || duplicateCount > 0;
}

class ExpiringRecordItem {
  final String titleId;
  final String titleName;
  final String catId;
  final String fieldName;
  final String rawValue;
  final DateTime expiryDate;
  final int daysRemaining;

  const ExpiringRecordItem({
    required this.titleId,
    required this.titleName,
    required this.catId,
    required this.fieldName,
    required this.rawValue,
    required this.expiryDate,
    required this.daysRemaining,
  });

  bool get isExpired => daysRemaining < 0;

  String get statusLabel {
    if (daysRemaining < 0) {
      final overdue = -daysRemaining;
      return overdue == 1 ? 'Expired 1d ago' : 'Expired ${overdue}d ago';
    }
    if (daysRemaining == 0) return 'Expires today';
    if (daysRemaining == 1) return 'Expires tomorrow';
    return 'Expires in ${daysRemaining}d';
  }
}

/// The row of Settings where the user can act on [action].
String settingRowFor(VaultChecklistAction action) => const {
      VaultChecklistAction.biometrics: 'biometric_unlock_setting',
      VaultChecklistAction.screenSecurity: 'screen_security_setting',
      VaultChecklistAction.passwordAudit: 'password_audit_setting',
      VaultChecklistAction.backup: 'backup_data_setting',
    }[action]!;

enum VaultChecklistAction {
  biometrics,
  screenSecurity,
  passwordAudit,
  backup,
}

class VaultChecklistItem {
  final String title;
  final String subtitle;
  final bool completed;
  final int points;
  final VaultChecklistAction action;

  const VaultChecklistItem({
    required this.title,
    required this.subtitle,
    required this.completed,
    required this.points,
    required this.action,
  });
}

class LiveTotpItem {
  final String titleId;
  final String titleName;
  final String catId;
  final String fieldName;
  final String secret;

  const LiveTotpItem({
    required this.titleId,
    required this.titleName,
    required this.catId,
    required this.fieldName,
    required this.secret,
  });
}

class VaultInsightsSummary {
  final int healthScore;
  final List<VaultChecklistItem> checklist;
  final PasswordAuditReport auditReport;
  final List<ExpiringRecordItem> expiringItems;
  final bool hasBackupReminder;
  final int? daysSinceBackup;
  final List<TitleModel> frequentlyUsedTitles;
  final List<TitleModel> documentTitles;
  final List<LiveTotpItem> totpItems;

  const VaultInsightsSummary({
    required this.healthScore,
    required this.checklist,
    required this.auditReport,
    required this.expiringItems,
    required this.hasBackupReminder,
    required this.daysSinceBackup,
    required this.frequentlyUsedTitles,
    required this.documentTitles,
    this.totpItems = const [],
  });
}

class QuickTemplateField {
  final String name;
  final int fieldType;

  const QuickTemplateField({
    required this.name,
    required this.fieldType,
  });
}

class QuickTemplatePreset {
  final String id;
  final String title;
  final String subtitle;
  final String categoryName;
  final String imgId;
  final List<String> matchKeywords;
  final IconData icon;
  final List<QuickTemplateField> fields;

  const QuickTemplatePreset({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.categoryName,
    required this.imgId,
    required this.matchKeywords,
    required this.icon,
    required this.fields,
  });
}

/// Computes actionable Vault Health insights, expiring record alerts,
/// password reuse/strength issues, frequent records, and quick templates.
class VaultInsightsService {
  static const int expiryLookaheadDays = 45;
  static const int expiredLookbackDays = 90;
  static const int backupStaleDays = 30;

  /// Field holding a day of the month, for dates that repeat every month.
  static const String monthlyDueDayField = 'Monthly Due Day';
  static const int monthlyLookaheadDays = 7;

  static const List<QuickTemplatePreset> quickTemplates = [
    QuickTemplatePreset(
      id: 'bank_upi',
      title: 'Bank / UPI',
      subtitle: 'Account, IFSC, Branch & PIN',
      categoryName: 'Bank Accounts',
      imgId: 'i1',
      matchKeywords: ['bank'],
      icon: Icons.account_balance_rounded,
      fields: [
        QuickTemplateField(name: 'Account Number', fieldType: 0),
        QuickTemplateField(name: 'IFSC Code', fieldType: 1),
        QuickTemplateField(name: 'Branch Number', fieldType: 0),
        QuickTemplateField(name: 'PIN', fieldType: 2),
      ],
    ),
    QuickTemplatePreset(
      id: 'login_2fa',
      title: 'Web Login + 2FA',
      subtitle: 'Username, Password & Live 2FA',
      categoryName: 'Web Logins',
      imgId: 'i6',
      matchKeywords: ['web login', 'login'],
      icon: Icons.key_rounded,
      fields: [
        QuickTemplateField(name: 'User Name', fieldType: 1),
        QuickTemplateField(name: 'Password', fieldType: 2),
        QuickTemplateField(name: 'Website URL', fieldType: 9),
        QuickTemplateField(name: '2FA Secret', fieldType: 11),
      ],
    ),
    QuickTemplatePreset(
      id: 'payment_card',
      title: 'Credit / Debit Card',
      subtitle: 'Card No, Expiry, CVV & PIN',
      categoryName: 'Credit Cards',
      imgId: 'i5',
      matchKeywords: ['credit card', 'card'],
      icon: Icons.credit_card_rounded,
      fields: [
        QuickTemplateField(name: 'Card Number', fieldType: 0),
        QuickTemplateField(name: 'Expiry Date', fieldType: 6),
        QuickTemplateField(name: 'CVV', fieldType: 0),
        QuickTemplateField(name: 'PIN', fieldType: 2),
      ],
    ),
    QuickTemplatePreset(
      id: 'id_document',
      title: 'ID / Document',
      subtitle: 'Number, Expiry & Photo Copy',
      categoryName: 'ID & Documents',
      imgId: 'i8',
      matchKeywords: ['id', 'passport', 'license', 'document'],
      icon: Icons.badge_rounded,
      fields: [
        QuickTemplateField(name: 'Document Number', fieldType: 1),
        QuickTemplateField(name: 'Expiry Date', fieldType: 6),
        QuickTemplateField(name: 'Document Photo', fieldType: 5),
        QuickTemplateField(name: 'Notes', fieldType: 10),
      ],
    ),
    QuickTemplatePreset(
      id: 'wifi_network',
      title: 'Wi-Fi / Router',
      subtitle: 'Network Name, Password & Admin',
      categoryName: 'Wi-Fi Networks',
      imgId: 'i4',
      matchKeywords: ['wi-fi', 'wifi', 'router'],
      icon: Icons.wifi_rounded,
      fields: [
        QuickTemplateField(name: 'Network Name (SSID)', fieldType: 1),
        QuickTemplateField(name: 'Password', fieldType: 2),
        QuickTemplateField(name: 'Router Admin URL', fieldType: 9),
      ],
    ),
  ];

  static CatMainModel? findMatchingCategory(
    QuickTemplatePreset preset,
    List<CatMainModel> categories,
  ) {
    for (final keyword in preset.matchKeywords) {
      for (final cat in categories) {
        // Whole words, so "id" does not find "Holidays".
        final word = RegExp(
            '(?:^|[^\\p{L}\\p{N}])${RegExp.escape(keyword)}s?(?:\$|[^\\p{L}\\p{N}])',
            unicode: true);
        if (word.hasMatch((cat.catName ?? '').trim().toLowerCase())) {
          return cat;
        }
      }
    }
    return null;
  }

  /// The fields a template promises that a category does not have yet.
  static List<QuickTemplateField> missingFields(
    QuickTemplatePreset preset,
    List<SubCat> existing,
  ) =>
      preset.fields
          .where((wanted) => !existing.any((field) => _isSameField(
              wanted, field.subName ?? '', field.subFieldType ?? '')))
          .toList();

  static bool _isSameField(
      QuickTemplateField wanted, String name, String type) {
    String plain(String text) =>
        text.toLowerCase().replaceAll(RegExp(r'[^\p{L}\p{N}]', unicode: true), '');
    if (plain(wanted.name) == plain(name)) return true;
    for (final isKind in [
      FieldValidationHelper.isCardNumberField,
      FieldValidationHelper.isBankAccountField,
      FieldValidationHelper.isCvvField,
      FieldValidationHelper.isPinField,
      FieldValidationHelper.isBranchNumberField,
      FieldValidationHelper.isIfscField,
      FieldValidationHelper.isDocumentNumberField,
    ]) {
      if (isKind(wanted.name)) return isKind(name);
    }
    switch (wanted.fieldType) {
      case 6: // the only date a template asks for is the expiry date
        return type == '6' && RegExp('expir|valid').hasMatch(name.toLowerCase());
      case 2:
        return type == '2' && !FieldValidationHelper.isPinField(name);
      case 5:
      case 9:
      case 11:
        return type == '${wanted.fieldType}';
      default:
        return false;
    }
  }

  /// Resolves the category image asset path for a given [imgId].
  static String categoryAsset(String? imgId) {
    switch (imgId) {
      case 'i1':
        return CodeLockImages.bank;
      case 'i2':
        return CodeLockImages.car;
      case 'i3':
        return CodeLockImages.insurance;
      case 'i4':
        return CodeLockImages.computer;
      case 'i5':
        return CodeLockImages.credit_cards;
      case 'i6':
      case 'i7':
        return CodeLockImages.logins;
      case 'i8':
        return CodeLockImages.license;
      default:
        return CodeLockImages.bank;
    }
  }

  static final RegExp _expiryName =
      RegExp(r'expir|\bvalid(ity)?\b|\brenew(al|s)?\b|\bdue\b');
  static final RegExp _endDateName = RegExp(
      r'\bexp\b|\bends?\b|\b(un)?till?\b|\bup ?to\b|\bnext\b|\bmaturity\b'
      r'|\bdeadline\b|\bwarranty\b|\buse by\b|\bbest before\b');
  static final RegExp _pastDateName =
      RegExp(r'\b(last|previous|valid from|start(s|ed)?)\b');

  /// Whether a field name speaks of a day on which something runs out. Some
  /// words count only for a [isDate] field.
  static bool namesExpiry(String fieldName, {required bool isDate}) {
    final name = fieldName.trim().toLowerCase();
    if (_pastDateName.hasMatch(name)) return false;
    if (_expiryName.hasMatch(name)) return true;
    if (!isDate) return false;
    // These words are English. A date named in another script still counts,
    // because a missed expiry is worse than a needless one.
    return _endDateName.hasMatch(name) || !RegExp('[a-z]').hasMatch(name);
  }

  /// Checks whether a description item holds a password/PIN (and excludes 2FA secrets).
  static bool isPasswordField(DescriptionModel item) {
    final type = (item.subFieldType ?? '').trim().toLowerCase();
    final name = (item.subName ?? '').trim().toLowerCase();
    if (type == '11' ||
        name.contains('2fa') ||
        name.contains('totp') ||
        name.contains('authenticator')) {
      return false;
    }
    return type == '2' ||
        type == 'password' ||
        name.contains('password') ||
        name.contains('passcode') ||
        FieldValidationHelper.namesPin(name);
  }

  /// Performs a full audit across all stored encrypted description entries,
  /// returning counts as well as per-record actionable issues.
  static PasswordAuditReport auditPasswords({
    required List<DescriptionModel> descriptions,
    required List<TitleModel> titles,
  }) {
    final titleLookup = <String, TitleModel>{
      for (final t in titles)
        if (t.titleId != null) t.titleId!: t,
    };

    final List<_AuditEntry> entries = [];
    final Map<String, int> frequency = <String, int>{};

    for (final item in descriptions) {
      if (!isPasswordField(item)) continue;
      // A bank sets how long a PIN is, so password rules do not fit it.
      if (FieldValidationHelper.isPinField(item.subName)) continue;
      final value = item.value?.text ?? '';
      if (value.trim().isEmpty) continue;
      frequency[value] = (frequency[value] ?? 0) + 1;
      entries.add(
        _AuditEntry(
          item: item,
          value: value,
          strength: PasswordStrengthHelper.checkStrength(value),
        ),
      );
    }

    int weak = 0;
    int fair = 0;
    int strong = 0;
    final List<PasswordAuditIssue> issues = [];

    for (final entry in entries) {
      final isWeak = entry.strength.score <= 1;
      if (isWeak) {
        weak++;
      } else if (entry.strength.score == 2) {
        fair++;
      } else {
        strong++;
      }

      final isDuplicate = (frequency[entry.value] ?? 0) > 1;
      if (isWeak || isDuplicate) {
        final titleModel = titleLookup[entry.item.titleId ?? ''];
        final resolvedTitle =
            (entry.item.titleName?.trim().isNotEmpty == true)
                ? entry.item.titleName!.trim()
                : (titleModel?.titleName?.trim().isNotEmpty == true
                    ? titleModel!.titleName!.trim()
                    : 'Untitled Record');
        issues.add(
          PasswordAuditIssue(
            titleId: entry.item.titleId ?? '',
            titleName: resolvedTitle,
            catId: entry.item.catId ?? titleModel?.catId ?? '',
            fieldName: entry.item.subName ?? 'Password',
            strengthLabel: entry.strength.label,
            isWeak: isWeak,
            isDuplicate: isDuplicate,
          ),
        );
      }
    }

    int duplicateCount = 0;
    frequency.forEach((_, count) {
      if (count > 1) {
        duplicateCount += count - 1;
      }
    });

    return PasswordAuditReport(
      total: entries.length,
      weakCount: weak,
      fairCount: fair,
      strongCount: strong,
      duplicateCount: duplicateCount,
      issues: issues,
    );
  }

  /// Parses dates saved via `DatePicker` (`dd-MMM-yyyy`) and common formats
  /// (`yyyy-MM-dd`, `dd/MM/yyyy`, `MM/yy`, `MM/yyyy`).
  static DateTime? parseFlexibleDate(String raw) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    // 1. dd-MMM-yyyy (e.g. 25-Nov-2026)
    final mmmMatch = RegExp(r'^(\d{1,2})[-/\s]([A-Za-z]{3})[-/\s](\d{4})$')
        .firstMatch(text);
    if (mmmMatch != null) {
      final day = int.tryParse(mmmMatch.group(1)!);
      final month = _monthIndex(mmmMatch.group(2)!);
      final year = int.tryParse(mmmMatch.group(3)!);
      if (day != null && month != null && year != null) {
        return _safeDate(year, month, day);
      }
    }

    // 2. yyyy-MM-dd or yyyy/MM/dd
    final isoMatch = RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})$').firstMatch(text);
    if (isoMatch != null) {
      final year = int.tryParse(isoMatch.group(1)!);
      final month = int.tryParse(isoMatch.group(2)!);
      final day = int.tryParse(isoMatch.group(3)!);
      if (year != null && month != null && day != null) {
        return _safeDate(year, month, day);
      }
    }

    // 3. dd/MM/yyyy or dd-MM-yyyy
    final dmyMatch = RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})$').firstMatch(text);
    if (dmyMatch != null) {
      final day = int.tryParse(dmyMatch.group(1)!);
      final month = int.tryParse(dmyMatch.group(2)!);
      final year = int.tryParse(dmyMatch.group(3)!);
      if (day != null && month != null && year != null) {
        return _safeDate(year, month, day);
      }
    }

    // 4. Card expiry MM/yy or MM/yyyy (last day of that month)
    final mmYyMatch = RegExp(r'^(\d{1,2})[-/](\d{2}|\d{4})$').firstMatch(text);
    if (mmYyMatch != null) {
      final month = int.tryParse(mmYyMatch.group(1)!);
      var year = int.tryParse(mmYyMatch.group(2)!);
      if (month != null && year != null && month >= 1 && month <= 12) {
        if (year < 100) year += 2000;
        return DateTime(year, month + 1, 0);
      }
    }

    return null;
  }

  /// The next time day [raw] of a month comes, counting [today]. A day the
  /// month does not have becomes its last day.
  static DateTime? nextMonthlyDate(String raw, DateTime today) {
    final day = int.tryParse(raw.trim());
    if (day == null || day < 1 || day > 31) return null;
    DateTime inMonth(int offset) {
      final lastDay = DateTime(today.year, today.month + offset + 1, 0).day;
      return DateTime(
          today.year, today.month + offset, day > lastDay ? lastDay : day);
    }

    final current = DateTime(today.year, today.month, today.day);
    final thisMonth = inMonth(0);
    return thisMonth.isBefore(current) ? inMonth(1) : thisMonth;
  }

  static int? _monthIndex(String abbr) {
    const months = <String, int>{
      'jan': 1,
      'feb': 2,
      'mar': 3,
      'apr': 4,
      'may': 5,
      'jun': 6,
      'jul': 7,
      'aug': 8,
      'sep': 9,
      'oct': 10,
      'nov': 11,
      'dec': 12,
    };
    return months[abbr.toLowerCase()];
  }

  static DateTime? _safeDate(int year, int month, int day) {
    if (month < 1 || month > 12 || day < 1 || day > 31) return null;
    final dt = DateTime(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) return null;
    return dt;
  }

  /// Finds records with expiry/renewal date fields expiring soon or recently expired.
  static List<ExpiringRecordItem> findExpiringItems({
    required List<DescriptionModel> descriptions,
    required List<TitleModel> titles,
    DateTime? now,
  }) {
    final today = DateTime(
      (now ?? DateTime.now()).year,
      (now ?? DateTime.now()).month,
      (now ?? DateTime.now()).day,
    );
    final titleLookup = <String, TitleModel>{
      for (final t in titles)
        if (t.titleId != null) t.titleId!: t,
    };

    final List<ExpiringRecordItem> results = [];
    for (final item in descriptions) {
      final name = (item.subName ?? '').trim().toLowerCase();
      final type = (item.subFieldType ?? '').trim();
      final isMonthly = name == monthlyDueDayField.toLowerCase();
      if (!isMonthly && !namesExpiry(name, isDate: type == '6')) continue;

      final raw = item.value?.text.trim() ?? '';
      if (raw.isEmpty) continue;

      final parsed =
          isMonthly ? nextMonthlyDate(raw, today) : parseFlexibleDate(raw);
      if (parsed == null) continue;

      final diffDays = parsed.difference(today).inDays;
      if (isMonthly && diffDays > monthlyLookaheadDays) continue;
      if (diffDays < -expiredLookbackDays || diffDays > expiryLookaheadDays) {
        continue;
      }

      final titleModel = titleLookup[item.titleId ?? ''];
      final resolvedTitle = (item.titleName?.trim().isNotEmpty == true)
          ? item.titleName!.trim()
          : (titleModel?.titleName?.trim().isNotEmpty == true
              ? titleModel!.titleName!.trim()
              : 'Untitled Record');

      results.add(
        ExpiringRecordItem(
          titleId: item.titleId ?? '',
          titleName: resolvedTitle,
          catId: item.catId ?? titleModel?.catId ?? '',
          fieldName: item.subName ?? 'Expiry Date',
          rawValue: raw,
          expiryDate: parsed,
          daysRemaining: diffDays,
        ),
      );
    }

    results.sort((a, b) => a.daysRemaining.compareTo(b.daysRemaining));
    return results;
  }

  /// Builds the full [VaultInsightsSummary] used by HomeScreen & Settings.
  static VaultInsightsSummary buildSummary({
    required List<TitleModel> titles,
    required List<DescriptionModel> descriptions,
    bool? isBiometricEnabled,
    bool? isScreenSecurityEnabled,
    int? lastBackupTimestamp,
    DateTime? now,
  }) {
    final referenceNow = now ?? DateTime.now();
    final biometricOn = isBiometricEnabled ?? LocalData.getIsBiometric;
    final screenSecOn = isScreenSecurityEnabled ?? LocalData.getIsScreenSecurity;
    final backupTs = lastBackupTimestamp ?? LocalData.getLastBackupTimestamp;

    final audit = auditPasswords(descriptions: descriptions, titles: titles);
    final expiring = findExpiringItems(
      descriptions: descriptions,
      titles: titles,
      now: referenceNow,
    );

    int? daysSinceBackup;
    bool backupFresh = false;
    if (backupTs > 0) {
      final backupDate = DateTime.fromMillisecondsSinceEpoch(backupTs);
      daysSinceBackup = referenceNow.difference(backupDate).inDays.clamp(0, 99999);
      backupFresh = daysSinceBackup < backupStaleDays;
    }

    final passwordsHealthy = !audit.hasIssues;

    final checklist = <VaultChecklistItem>[
      VaultChecklistItem(
        title: 'Biometric Unlock',
        subtitle: biometricOn
            ? 'Fingerprint or face unlock is on'
            : 'Unlock in 1 tap',
        completed: biometricOn,
        points: 25,
        action: VaultChecklistAction.biometrics,
      ),
      VaultChecklistItem(
        title: 'Screen Security',
        subtitle: screenSecOn
            ? 'Screenshots & app switcher previews blocked'
            : 'Block screenshots and hide vault preview in recents',
        completed: screenSecOn,
        points: 20,
        action: VaultChecklistAction.screenSecurity,
      ),
      VaultChecklistItem(
        title: 'Strong & Unique Passwords',
        subtitle: audit.total == 0
            ? 'Save a password to check password health'
            : (passwordsHealthy
                ? 'All ${audit.total} saved passwords are strong & unique'
                : '${audit.weakCount} weak, ${audit.duplicateCount} reused password(s)'),
        completed: audit.total > 0 && passwordsHealthy,
        points: 30,
        action: VaultChecklistAction.passwordAudit,
      ),
      VaultChecklistItem(
        title: 'Vault Backup',
        subtitle: backupFresh
            ? 'Backed up ${daysSinceBackup == 0 ? 'today' : '${daysSinceBackup}d ago'}'
            : (daysSinceBackup == null
                ? 'No backup saved yet — back up to Drive or local file'
                : 'Last backup was ${daysSinceBackup}d ago — refresh backup'),
        completed: backupFresh,
        points: 25,
        action: VaultChecklistAction.backup,
      ),
    ];

    int score = 0;
    for (final c in checklist) {
      if (c.completed) score += c.points;
    }

    // Frequently used records based on openedCount
    final List<TitleModel> frequent = titles
        .where((t) => (int.tryParse(t.openedCount ?? '0') ?? 0) > 0)
        .toList()
      ..sort((a, b) {
        final ca = int.tryParse(a.openedCount ?? '0') ?? 0;
        final cb = int.tryParse(b.openedCount ?? '0') ?? 0;
        return cb.compareTo(ca);
      });

    // Document / ID records (records that have an attached ImagePicker file)
    final Set<String> docTitleIds = <String>{};
    for (final d in descriptions) {
      if ((d.subFieldType ?? '') == '5' &&
          (d.value?.text.trim().isNotEmpty ?? false) &&
          d.value!.text.trim() != 'null' &&
          d.titleId != null) {
        docTitleIds.add(d.titleId!);
      }
    }
    final documentTitles =
        titles.where((t) => t.titleId != null && docTitleIds.contains(t.titleId)).toList();

    final hasBackupReminder = titles.isNotEmpty && !backupFresh;
    final totpItems = extractTotpItems(
      titles: titles,
      descriptions: descriptions,
    );

    return VaultInsightsSummary(
      healthScore: score,
      checklist: checklist,
      auditReport: audit,
      expiringItems: expiring,
      hasBackupReminder: hasBackupReminder,
      daysSinceBackup: daysSinceBackup,
      frequentlyUsedTitles: frequent.take(5).toList(),
      documentTitles: documentTitles,
      totpItems: totpItems,
    );
  }

  /// Extracts all valid 2FA / TOTP secrets across stored vault records.
  static List<LiveTotpItem> extractTotpItems({
    required List<TitleModel> titles,
    required List<DescriptionModel> descriptions,
  }) {
    final titleLookup = <String, TitleModel>{
      for (final t in titles)
        if (t.titleId != null) t.titleId!: t,
    };

    final items = <LiveTotpItem>[];
    for (final d in descriptions) {
      final raw = (d.value?.text ?? '').trim();
      if (raw.isEmpty) continue;
      final subType = (d.subFieldType ?? '').trim();
      final subNameLower = (d.subName ?? '').trim().toLowerCase();
      final looksLikeTotp = subType == '11' ||
          subNameLower.contains('2fa') ||
          subNameLower.contains('totp') ||
          subNameLower.contains('authenticator') ||
          raw.toLowerCase().startsWith('otpauth://');
      if (!looksLikeTotp || !TotpHelper.isValidSecret(raw)) continue;

      final titleModel = titleLookup[d.titleId ?? ''];
      final resolvedTitle = (d.titleName?.trim().isNotEmpty == true)
          ? d.titleName!.trim()
          : (titleModel?.titleName?.trim().isNotEmpty == true
              ? titleModel!.titleName!.trim()
              : 'Authenticator');
      items.add(
        LiveTotpItem(
          titleId: d.titleId ?? '',
          titleName: resolvedTitle,
          catId: d.catId ?? titleModel?.catId ?? '',
          fieldName: d.subName?.trim().isNotEmpty == true
              ? d.subName!.trim()
              : '2FA Code',
          secret: raw,
        ),
      );
    }
    return items;
  }
}

class _AuditEntry {
  final DescriptionModel item;
  final String value;
  final PasswordStrengthResult strength;

  const _AuditEntry({
    required this.item,
    required this.value,
    required this.strength,
  });
}
