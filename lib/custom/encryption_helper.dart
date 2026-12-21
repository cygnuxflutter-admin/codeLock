import 'package:encrypt/encrypt.dart' as encrypt;

class EncryptionHelper {
  // A static secure 32-byte key (256-bit AES)
  static final _key = encrypt.Key.fromUtf8('c0deL0ckV@ult!S3cur3K3y#2026A3S+'); // 32 chars
  // Fixed deterministic 16-byte IV (128-bit) so encrypted data remains decryptable across app restarts & backups!
  static final _iv = encrypt.IV.fromUtf8('c0deL0ck!V@ult16'); // 16 chars

  static final _encrypter = encrypt.Encrypter(encrypt.AES(_key, mode: encrypt.AESMode.cbc));
  static const String _prefix = 'cdlk_enc:';

  /// Encrypts plain text. If the input is null or empty, returns the original input.
  static String? encryptText(String? plainText) {
    if (plainText == null || plainText.isEmpty) {
      return plainText;
    }
    // Prevent double-encryption
    if (plainText.startsWith(_prefix)) {
      return plainText;
    }
    try {
      final encrypted = _encrypter.encrypt(plainText, iv: _iv);
      return '$_prefix${encrypted.base64}';
    } catch (e) {
      // In case of error, return original text to prevent data loss.
      return plainText;
    }
  }

  /// Decrypts encrypted text. Supports:
  /// 1. Values with 'cdlk_enc:' prefix
  /// 2. Raw base64 values encrypted with _iv
  /// 3. Legacy plain text (returns as-is)
  static String? decryptText(String? encryptedText) {
    if (encryptedText == null || encryptedText.isEmpty) {
      return encryptedText;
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
