import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as encrypt;

class EncryptionHelper {
  // The key every phone shared in older versions. Backups still use it, so
  // that they open on another phone. It is not a secret.
  static final _key = encrypt.Key.fromUtf8('c0deL0ckV@ult!S3cur3K3y#2026A3S+'); // 32 chars
  // Fixed deterministic 16-byte IV (128-bit) so encrypted data remains decryptable across app restarts & backups!
  static final _iv = encrypt.IV.fromUtf8('c0deL0ck!V@ult16'); // 16 chars

  static final _encrypter = encrypt.Encrypter(encrypt.AES(_key, mode: encrypt.AESMode.cbc));
  static const String _prefix = 'cdlk_enc:';

  /// Marks a value locked with this phone's own key: AES-256-GCM, stored as
  /// base64 of a random 12-byte nonce, the text and a 16-byte check.
  /// Must match CodeLockCrypto.kt, which Autofill uses.
  static const String phonePrefix = 'cdlk_v2:';
  static const int _nonceLength = 12;
  static encrypt.Encrypter? _phoneEncrypter;

  static void useVaultKey(Uint8List? key) {
    _phoneEncrypter = key == null
        ? null
        : encrypt.Encrypter(
            encrypt.AES(encrypt.Key(key), mode: encrypt.AESMode.gcm));
  }

  static bool get hasVaultKey => _phoneEncrypter != null;

  static bool isPhoneLocked(String? text) =>
      text != null && text.startsWith(phonePrefix);

  /// Whether [stored] is encrypted but cannot be read.
  static bool isDamaged(String stored) {
    try {
      if (isPhoneLocked(stored)) {
        _openPhoneLocked(stored);
      } else if (stored.startsWith(_prefix)) {
        _encrypter.decrypt64(stored.substring(_prefix.length), iv: _iv);
      }
      return false;
    } catch (_) {
      return true;
    }
  }

  static String _openPhoneLocked(String stored) {
    final bytes = base64Decode(stored.substring(phonePrefix.length));
    return utf8.decode(_phoneEncrypter!.decryptBytes(
      encrypt.Encrypted(Uint8List.sublistView(bytes, _nonceLength)),
      iv: encrypt.IV(Uint8List.sublistView(bytes, 0, _nonceLength)),
    ));
  }

  /// Encrypts plain text. If the input is null or empty, returns the original input.
  static String? encryptText(String? plainText) {
    if (plainText == null || plainText.isEmpty) {
      return plainText;
    }
    if (isPhoneLocked(plainText)) return plainText;
    final phoneEncrypter = _phoneEncrypter;
    if (phoneEncrypter != null && !plainText.startsWith(_prefix)) {
      final nonce = encrypt.IV.fromSecureRandom(_nonceLength);
      final locked =
          phoneEncrypter.encryptBytes(utf8.encode(plainText), iv: nonce);
      return '$phonePrefix${base64Encode([...nonce.bytes, ...locked.bytes])}';
    }
    return encryptPortable(plainText);
  }

  /// Encrypts with the shared key, for backups that open on another phone.
  static String? encryptPortable(String? plainText) {
    if (plainText == null || plainText.isEmpty) {
      return plainText;
    }
    // Prevent double-encryption
    if (plainText.startsWith(_prefix)) {
      return plainText;
    }
    // An error here must stop the save. Plain text is never stored instead.
    return '$_prefix${_encrypter.encrypt(plainText, iv: _iv).base64}';
  }

  /// Decrypts encrypted text. Supports:
  /// 1. Values with 'cdlk_enc:' prefix
  /// 2. Raw base64 values encrypted with _iv
  /// 3. Legacy plain text (returns as-is)
  static String? decryptText(String? encryptedText) {
    if (encryptedText == null || encryptedText.isEmpty) {
      return encryptedText;
    }
    if (isPhoneLocked(encryptedText)) {
      try {
        return _openPhoneLocked(encryptedText);
      } catch (_) {
        // Kept as it is, so that saving the record cannot lose the value.
        return encryptedText;
      }
    }
    if (encryptedText.startsWith(_prefix)) {
      final raw = encryptedText.substring(_prefix.length);
      try {
        return _encrypter.decrypt64(raw, iv: _iv);
      } catch (e) {
        return raw;
      }
    }
    try {
      final decrypted = _encrypter.decrypt64(encryptedText, iv: _iv);
      return decrypted;
    } catch (e) {
      // If it throws an exception (like Invalid base64 or wrong padding),
      // it means the text was likely saved before encryption was introduced.
      // So we return the original unencrypted text.
      return encryptedText;
    }
  }
}
