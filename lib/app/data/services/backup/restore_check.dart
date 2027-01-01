import 'dart:convert';
import 'dart:io';

import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/core/widgets/code_lock_alertdialogbox.dart';
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';

/// What a restore would do to the vault.
class RestoreChange {
  const RestoreChange({
    this.removedRecords = 0,
    this.changedRecords = 0,
    this.removedCategories = 0,
    this.isSame = false,
  });

  /// In the vault but not in the backup.
  final int removedRecords;

  /// In both, with other values.
  final int changedRecords;
  final int removedCategories;

  /// The vault already holds exactly what the backup holds.
  final bool isSame;

  bool get losesSomething =>
      removedRecords > 0 || changedRecords > 0 || removedCategories > 0;

  String get warning {
    String count(int number, String one, String many) =>
        '$number ${number == 1 ? one : many}';
    return [
      'Your vault is not the same as this backup. If you restore it:\n',
      if (removedRecords > 0)
        '• ${count(removedRecords, 'record', 'records')} not in the backup '
            'will be deleted',
      if (changedRecords > 0)
        '• ${count(changedRecords, 'record', 'records')} will go back to how '
            'the backup has ${changedRecords == 1 ? 'it' : 'them'}',
      if (removedCategories > 0)
        '• ${count(removedCategories, 'category', 'categories')} not in the '
            'backup will be deleted',
      '\nThis cannot be undone. To keep them, cancel and make a new backup '
          'first.',
    ].join('\n');
  }
}

/// Compares the vault with an unpacked backup, without changing either.
Future<RestoreChange> compareWithVault({
  required Database vault,
  required Directory vaultFolder,
  required Database backup,
  required Directory backupFolder,
}) async {
  final mine = await _records(vault), theirs = await _records(backup);
  final myCategories = await _categories(vault);
  final theirCategories = await _categories(backup);
  final removed = mine.keys.where((id) => !theirs.containsKey(id)).length;
  final changed = mine.keys
      .where((id) => theirs.containsKey(id) && theirs[id] != mine[id])
      .length;
  return RestoreChange(
    removedRecords: removed,
    changedRecords: changed,
    removedCategories:
        myCategories.keys.where((id) => !theirCategories.containsKey(id)).length,
    isSame: removed == 0 &&
        changed == 0 &&
        mine.length == theirs.length &&
        jsonEncode(myCategories) == jsonEncode(theirCategories) &&
        await _hasEveryPhoto(vaultFolder, backupFolder),
  );
}

/// Every record by its ID. How often it was opened does not count.
Future<Map<String, String>> _records(Database database) async {
  final values = <String, List<String>>{};
  for (final row in await database.query(Tables.descriptions)) {
    values.putIfAbsent('${row['TITLE_ID']}', () => []).add(jsonEncode([
          for (final column in ['VALUE_ID', 'SUB_ID', 'SUB_NAME', 'SUB_FIELD_TYPE'])
            '${row[column] ?? ''}',
          EncryptionHelper.decryptText(row['VALUE']?.toString()) ?? '',
        ]));
  }
  return {
    for (final row in await database.query(Tables.titles))
      '${row['TITLE_ID']}': jsonEncode([
        '${row['CAT_ID']}',
        '${row['TITLE_NAME']}',
        ...(values['${row['TITLE_ID']}'] ?? [])..sort(),
      ]),
  };
}

/// Every category by its ID, with its fields.
Future<Map<String, List<String>>> _categories(Database database) async {
  final categories = <String, List<String>>{
    for (final row
        in await database.query(Tables.catMain, orderBy: 'CAT_ID, rowid'))
      '${row['CAT_ID']}': ['${row['CAT_NAME']}', '${row['CAT_IMG']}'],
  };
  for (final row
      in await database.query(Tables.subCat, orderBy: 'CAT_ID, SUB_ID, rowid')) {
    categories['${row['CAT_ID']}']?.add(jsonEncode([
      for (final column in ['SUB_ID', 'SUB_FIELD_TYPE', 'SUB_NAME', 'IS_MANDATORY'])
        '${row[column]}',
    ]));
  }
  return categories;
}

/// A photo that the vault lost can still come back from the backup.
Future<bool> _hasEveryPhoto(Directory vault, Directory backup) async {
  await for (final entry in backup.list(recursive: true)) {
    if (entry is! File) continue;
    final name = entry.path.substring(backup.path.length + 1);
    if (name.startsWith('Pocket.sqlite')) continue;
    final mine = File('${vault.path}/$name');
    if (!await mine.exists() || await mine.length() != await entry.length()) {
      return false;
    }
  }
  return true;
}

/// Asks once more when a restore would delete or change records. True to go on.
Future<bool> confirmRestoreLoss(
    BuildContext? context, RestoreChange change) async {
  if (!change.losesSomething) return true;
  // Coming back from another app can lock the vault. The passcode goes first.
  await MasterPassword.waitUntilUnlocked();
  if (context == null || !context.mounted) return false;
  bool confirmed = false;
  await CodeLockAlertDialogbox(
    context,
    titletext: 'Some data will be lost',
    text: change.warning,
    first: 'Cancel',
    second: 'Restore',
    NoOnPressed: () => Navigator.of(context, rootNavigator: true).pop(),
    YesOnPressed: () {
      confirmed = true;
      Navigator.of(context, rootNavigator: true).pop();
    },
  );
  await MasterPassword.waitUntilUnlocked();
  return confirmed;
}
