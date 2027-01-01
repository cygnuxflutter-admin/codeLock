import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/core/utils/field_validation_helper.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/services/security/clipboard_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_message.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class ShareFieldEntry {
  final String label;
  final String value;
  final String? subFieldType;

  const ShareFieldEntry({
    required this.label,
    required this.value,
    this.subFieldType,
  });
}

class RecordSummaryResult {
  final String formattedText;
  final int includedFieldCount;
  final int omittedSensitiveCount;

  const RecordSummaryResult({
    required this.formattedText,
    required this.includedFieldCount,
    required this.omittedSensitiveCount,
  });

  bool get isEmpty => includedFieldCount == 0;
}

typedef ShareTextCallback = Future<void> Function(String text, {String? subject});

/// Builds clean, formatted summaries for 1-tap copying and sharing of Bank
/// Details, Quick IDs, and Vault records while protecting passwords/PINs/CVVs.
class VaultShareHelper {
  static ShareTextCallback? shareOverrideForTesting;

  static bool isSensitiveField(String? fieldName, String? subFieldType) {
    if (subFieldType == '2' || subFieldType == '11') {
      return true;
    }
    if (FieldValidationHelper.isCvvField(fieldName) ||
        FieldValidationHelper.isPinField(fieldName)) {
      return true;
    }
    final n = (fieldName ?? '').trim().toLowerCase();
    if (n.isEmpty) return false;
    return n.contains('password') ||
        n.contains('passcode') ||
        n.contains('passphrase') ||
        n.contains('secret') ||
        n.contains('totp') ||
        n.contains('2fa') ||
        n.contains('authenticator') ||
        n.contains('private key') ||
        n.contains('recovery') ||
        n.contains('mnemonic') ||
        n.contains('seed');
  }

  /// Converts raw [DescriptionModel] rows (such as from HomeScreenController)
  /// into decrypted [ShareFieldEntry] items.
  static List<ShareFieldEntry> entriesFromRawDescriptions(
    List<DescriptionModel> rows, {
    bool alreadyDecrypted = false,
  }) {
    final entries = <ShareFieldEntry>[];
    for (final row in rows) {
      final label = (row.subName ?? '').trim();
      final raw = row.value?.text ?? '';
      final value = (alreadyDecrypted ? raw : (EncryptionHelper.decryptText(raw) ?? raw)).trim();
      if (label.isEmpty || value.isEmpty) continue;
      entries.add(
        ShareFieldEntry(
          label: label,
          value: value,
          subFieldType: row.subFieldType,
        ),
      );
    }
    return entries;
  }

  static RecordSummaryResult formatSummary({
    required String title,
    String? categoryName,
    required List<ShareFieldEntry> entries,
    bool includeSensitive = false,
  }) {
    final cleanTitle = title.trim();
    final cleanCategory = (categoryName ?? '').trim();
    final lines = <String>[];

    if (cleanCategory.isNotEmpty && cleanTitle.isNotEmpty) {
      lines.add('$cleanCategory — $cleanTitle');
    } else if (cleanTitle.isNotEmpty) {
      lines.add(cleanTitle);
    } else if (cleanCategory.isNotEmpty) {
      lines.add(cleanCategory);
    }

    int included = 0;
    int omitted = 0;

    for (final entry in entries) {
      // Skip stored image filename references (type '5')
      if (entry.subFieldType == '5') continue;
      final value = entry.value.trim();
      if (value.isEmpty) continue;

      if (!includeSensitive &&
          isSensitiveField(entry.label, entry.subFieldType)) {
        omitted++;
        continue;
      }
      lines.add('${entry.label}: $value');
      included++;
    }

    return RecordSummaryResult(
      formattedText: included == 0 ? cleanTitle : lines.join('\n'),
      includedFieldCount: included,
      omittedSensitiveCount: omitted,
    );
  }

  static Future<bool> copySummary(
    BuildContext context, {
    required String title,
    String? categoryName,
    required List<ShareFieldEntry> entries,
    bool includeSensitive = false,
  }) async {
    final result = formatSummary(
      title: title,
      categoryName: categoryName,
      entries: entries,
      includeSensitive: includeSensitive,
    );
    if (result.formattedText.trim().isEmpty ||
        (result.isEmpty && result.omittedSensitiveCount > 0)) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        snackBar(
          context: context,
          msg: 'Only secret fields found — tap individual fields to copy safely',
        ),
      );
      return false;
    }

    final label = result.omittedSensitiveCount > 0
        ? '${title.isNotEmpty ? title : 'Details'} (Passwords excluded)'
        : (title.isNotEmpty ? title : 'Details');

    await ClipboardService.instance.copyWithAutoClear(
      context,
      text: result.formattedText,
      label: label,
    );
    return true;
  }

  static Future<bool> shareSummary(
    BuildContext context, {
    required String title,
    String? categoryName,
    required List<ShareFieldEntry> entries,
  }) async {
    final result = formatSummary(
      title: title,
      categoryName: categoryName,
      entries: entries,
      includeSensitive: false,
    );
    if (result.formattedText.trim().isEmpty ||
        (result.isEmpty && result.omittedSensitiveCount > 0)) {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        snackBar(
          context: context,
          msg: 'No non-secret details available to share safely',
        ),
      );
      return false;
    }

    final handler = shareOverrideForTesting;
    if (handler != null) {
      await handler(
        result.formattedText,
        subject: title.trim().isNotEmpty ? title.trim() : categoryName,
      );
    } else {
      await Share.share(
        result.formattedText,
        subject: title.trim().isNotEmpty ? title.trim() : categoryName,
      );
    }
    return true;
  }
}
