import 'dart:convert';

import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/vault/lost_phone_plan.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';

/// A record that has the old number in one or more fields.
class NumberHit {
  final TitleModel title;
  final List<DescriptionModel> fields;

  /// The fields CodeLock may change. A UPI ID, or an account or card number
  /// that happens to be the same digits, is listed but left alone.
  final List<DescriptionModel> replaceable;

  const NumberHit(this.title, this.fields, this.replaceable);

  String get id => title.titleId ?? '';
  String get fieldNames =>
      fields.map((f) => (f.subName ?? 'Saved number').trim()).join(', ');
}

/// Finds a phone number in the vault and swaps it for a new one.
class NumberChange {
  NumberChange(
      {required this.oldNumber, required this.newNumber, Set<String>? done})
      : done = done ?? {};

  final String oldNumber;
  final String newNumber;

  /// Records whose account the user has already updated.
  final Set<String> done;

  /// The number without a leading 0 or India's 91, as people save it both ways.
  static String localDigits(String number) {
    final digits = number.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      return digits.substring(2);
    }
    if (digits.length == 11 && digits.startsWith('0')) {
      return digits.substring(1);
    }
    return digits;
  }

  static bool isUsable(String number) {
    final length = localDigits(number).length;
    return length >= 7 && length <= 15;
  }

  /// The old number with any spacing and an optional country code, but not as
  /// part of a longer number.
  RegExp get _pattern {
    final digits = localDigits(oldNumber).split('').join(r'[\s\-().]*');
    return RegExp(r'(?<!\d)((?:\+|00)\d{1,3}[\s\-]*|0[\s\-]*|91[\s\-]*)?'
        '$digits'
        r'(?!\d)');
  }

  static bool _isSearched(DescriptionModel field) {
    final type = (field.subFieldType ?? '').trim();
    return type != '5' &&
        type != '6' &&
        type != '7' &&
        type != '11' &&
        !VaultInsightsService.isPasswordField(field);
  }

  bool _isReplaceable(DescriptionModel field) {
    final name = (field.subName ?? '').toLowerCase();
    if (name.contains('account') || name.contains('card')) return false;
    if ((field.valueId ?? '').isEmpty) return false;
    final value = field.value?.text ?? '';
    return _pattern
        .allMatches(value)
        .any((m) => !value.substring(m.end).startsWith('@'));
  }

  List<NumberHit> find(
      List<TitleModel> titles, List<DescriptionModel> descriptions) {
    final pattern = _pattern;
    final hits = <NumberHit>[];
    for (final title in titles) {
      final fields = descriptions
          .where((d) =>
              d.titleId == title.titleId &&
              _isSearched(d) &&
              pattern.hasMatch(d.value?.text ?? ''))
          .toList();
      if (fields.isEmpty) continue;
      hits.add(NumberHit(title, fields, fields.where(_isReplaceable).toList()));
    }
    return hits;
  }

  /// Bank, card and UPI records with no phone number at all.
  static List<TitleModel> withoutNumber(
    List<TitleModel> titles,
    List<DescriptionModel> descriptions,
    String Function(String? catId) categoryNameFor,
  ) {
    return titles.where((title) {
      final kind = LostPhonePlan.kindOf(
        category: categoryNameFor(title.catId),
        name: title.titleName ?? '',
        hasPassword: false,
      );
      if (kind == null || kind == AccountKind.email) return false;
      return !descriptions.any((d) {
        final name = (d.subName ?? '').toLowerCase();
        return d.titleId == title.titleId &&
            (d.value?.text ?? '').trim().isNotEmpty &&
            (d.subFieldType == '4' ||
                name.contains('phone') ||
                name.contains('mobile'));
      });
    }).toList();
  }

  /// [value] with the new number, keeping the country code that was there.
  String replaceIn(String value) {
    final entered = newNumber.trim();
    final local = localDigits(entered);
    final hasOwnCode = entered.startsWith('+') &&
        local.length == entered.replaceAll(RegExp(r'\D'), '').length;
    return value.replaceAllMapped(_pattern, (match) {
      if (value.substring(match.end).startsWith('@')) return match[0]!;
      return hasOwnCode ? entered : '${match[1] ?? ''}$local';
    });
  }

  /// Writes the new number to the vault. Returns how many records changed.
  Future<int> apply(List<NumberHit> hits, AppDataBase database) async {
    int records = 0;
    for (final hit in hits) {
      if (hit.replaceable.isEmpty) continue;
      for (final field in hit.replaceable) {
        final value = replaceIn(field.value!.text);
        await database.updateDescription(
          {'VALUE': EncryptionHelper.encryptText(value)},
          Tables.descriptions,
          field.valueId!,
        );
      }
      records++;
    }
    return records;
  }

  /// The unfinished change, so the list survives closing the app.
  static NumberChange? load() {
    try {
      final data = jsonDecode(EncryptionHelper.decryptText(
          LocalData.getText(SharedKey.numberChange))!) as Map;
      return NumberChange(
        oldNumber: data['old'] as String,
        newNumber: data['new'] as String,
        done: Set<String>.from(data['done'] as List),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> save() => LocalData.setText(
        SharedKey.numberChange,
        EncryptionHelper.encryptText(jsonEncode({
          'old': oldNumber,
          'new': newNumber,
          'done': done.toList(),
        }))!,
      );

  static Future<void> clear() => LocalData.setText(SharedKey.numberChange, '');
}
