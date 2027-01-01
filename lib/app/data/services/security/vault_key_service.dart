import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';

/// Gives each phone its own vault key and moves older data to it.
///
/// Older versions used one key for every phone. Values saved with it stay
/// readable, and backups still use it so they open on another phone.
class VaultKeyService {
  static const MethodChannel _channel =
      MethodChannel('com.neev.codelock/security');

  /// This phone could not make a key of its own, so the vault still uses the one
  /// that all phones share. Home and Settings tell the user.
  static bool usesSharedKey = false;

  /// Loads the key and moves old data. Returns false when this phone has a
  /// vault key that cannot be opened: nothing may be read or saved then.
  static Future<bool> start() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return true;
    final bool hadKey;
    try {
      hadKey = await _channel.invokeMethod<bool>('hasVaultKey') ?? false;
    } catch (_) {
      usesSharedKey = true;
      return true;
    }
    if (!hadKey && await _hasLockedData()) return false;
    try {
      final key = await _channel.invokeMethod<Uint8List>('loadVaultKey');
      if (key == null || key.length != 32) {
        usesSharedKey = true;
        return !hadKey;
      }
      EncryptionHelper.useVaultKey(key);
    } catch (e) {
      debugPrint('[VaultKey] Not available: ${e.runtimeType}');
      usesSharedKey = true;
      // Without a key of its own the app keeps working as before.
      return !hadKey;
    }
    try {
      await LocalData.protectPassword();
      await upgradeVault(await DataBaseHelper().dataBase);
    } catch (e) {
      // Old values stay readable, so the next start tries again.
      debugPrint('[VaultKey] Old data was not moved: ${e.runtimeType}');
    }
    return true;
  }

  static Future<bool> _hasLockedData() async {
    if (LocalData.isPasswordLockedToPhone) return true;
    try {
      final rows = await (await DataBaseHelper().dataBase).query(
        Tables.descriptions,
        columns: ['VALUE_ID'],
        where: 'VALUE LIKE ?',
        whereArgs: ['${EncryptionHelper.phonePrefix}%'],
        limit: 1,
      );
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Saves every older value again with this phone's key, all or nothing.
  static Future<int> upgradeVault(Database database) =>
      _rewrite(database, upgradedValue);

  /// Turns a copy of the vault into one that opens on another phone.
  static Future<int> makePortable(Database copy) =>
      _rewrite(copy, portableValue);

  static Future<int> _rewrite(
      Database database, String? Function(String stored) convert) {
    return database.transaction((txn) async {
      int changed = 0;
      final rows = await txn
          .rawQuery('SELECT rowid AS ID, VALUE FROM ${Tables.descriptions}');
      for (final row in rows) {
        final stored = row['VALUE']?.toString() ?? '';
        final value = convert(stored);
        if (value == null || value == stored) continue;
        await txn.update(Tables.descriptions, {'VALUE': value},
            where: 'rowid = ?', whereArgs: [row['ID']]);
        changed++;
      }
      return changed;
    });
  }

  /// [stored] locked with this phone's key, or null to leave it alone.
  static String? upgradedValue(String stored) {
    if (stored.isEmpty || EncryptionHelper.isPhoneLocked(stored)) return null;
    if (EncryptionHelper.isDamaged(stored)) return null;
    final text = EncryptionHelper.decryptText(stored);
    final value = EncryptionHelper.encryptText(text);
    if (value == null || !EncryptionHelper.isPhoneLocked(value)) return null;
    // Never replace a value that would not read back the same.
    return EncryptionHelper.decryptText(value) == text ? value : null;
  }

  static String? portableValue(String stored) {
    if (!EncryptionHelper.isPhoneLocked(stored)) return null;
    if (EncryptionHelper.isDamaged(stored)) return null;
    return EncryptionHelper.encryptPortable(
        EncryptionHelper.decryptText(stored));
  }
}
