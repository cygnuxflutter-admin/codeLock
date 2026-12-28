import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

/// Pure-Dart RFC 6238 / RFC 4226 TOTP (Time-based One-Time Password) helper.
/// Supports raw Base32 secrets as well as `otpauth://totp/...` URIs.
class TotpHelper {
  static const String _base32Alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

  /// Extracts the Base32 secret, digits, and period from either a raw secret
  /// string or an `otpauth://totp/...` URI.
  static TotpParams? parse(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return null;

    if (trimmed.toLowerCase().startsWith('otpauth://')) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null) return null;
      final secret = uri.queryParameters['secret'] ?? '';
      final digits = int.tryParse(uri.queryParameters['digits'] ?? '') ?? 6;
      final period = int.tryParse(uri.queryParameters['period'] ?? '') ?? 30;
      final hash = _hashFor(uri.queryParameters['algorithm']);
      if (hash == null || secret.isEmpty || digits < 4 || digits > 8 || period <= 0) {
        return null;
      }
      final keyBytes = decodeBase32(secret);
      if (keyBytes == null || keyBytes.isEmpty) return null;
      return TotpParams(
        secretBytes: keyBytes,
        digits: digits,
        periodSeconds: period,
        hash: hash,
      );
    }

    final keyBytes = decodeBase32(trimmed);
    if (keyBytes == null || keyBytes.isEmpty) return null;
    return TotpParams(
      secretBytes: keyBytes,
      digits: 6,
      periodSeconds: 30,
    );
  }

  /// Returns true when [input] can be decoded into a non-empty Base32 key.
  static bool isValidSecret(String input) => parse(input) != null;

  /// Generates the current TOTP code for [input] at [now] (defaults to UTC now).
  /// Returns null if [input] is empty or not a valid Base32 secret / URI.
  static String? generateTotp(
    String input, {
    DateTime? now,
    int? digitsOverride,
    int? periodOverride,
  }) {
    final params = parse(input);
    if (params == null) return null;

    final digits = digitsOverride ?? params.digits;
    final period = periodOverride ?? params.periodSeconds;
    final timestampSec = (now ?? DateTime.now()).toUtc().millisecondsSinceEpoch ~/ 1000;
    final counter = timestampSec ~/ period;

    return _generateHotp(params.secretBytes, counter, digits, params.hash);
  }

  /// SHA1 when nothing is said. Null for one this app cannot calculate: no
  /// code is better than a wrong one.
  static Hash? _hashFor(String? algorithm) {
    final name = (algorithm ?? '')
        .toUpperCase()
        .replaceAll(RegExp('[^A-Z0-9]|HMAC'), '');
    switch (name) {
      case '':
      case 'SHA1':
        return sha1;
      case 'SHA256':
        return sha256;
      case 'SHA512':
        return sha512;
      default:
        return null;
    }
  }

  /// Formats a numeric code like `482910` as `482 910` for easy reading.
  static String formatCode(String code) {
    if (code.length == 6) {
      return '${code.substring(0, 3)} ${code.substring(3)}';
    }
    if (code.length == 8) {
      return '${code.substring(0, 4)} ${code.substring(4)}';
    }
    return code;
  }

  /// Seconds remaining in the current TOTP interval.
  static int remainingSeconds({DateTime? now, int periodSeconds = 30}) {
    final sec = (now ?? DateTime.now()).toUtc().millisecondsSinceEpoch ~/ 1000;
    final rem = periodSeconds - (sec % periodSeconds);
    return rem == 0 ? periodSeconds : rem;
  }

  /// Decodes a Base32 string (RFC 4648), ignoring whitespace, hyphens, and padding.
  static Uint8List? decodeBase32(String input) {
    final cleaned = input
        .toUpperCase()
        .replaceAll(RegExp(r'[\s\-=]'), '');
    if (cleaned.isEmpty) return null;

    final List<int> bytes = <int>[];
    int buffer = 0;
    int bitsLeft = 0;

    for (int i = 0; i < cleaned.length; i++) {
      final idx = _base32Alphabet.indexOf(cleaned[i]);
      if (idx == -1) return null;
      buffer = (buffer << 5) | idx;
      bitsLeft += 5;
      if (bitsLeft >= 8) {
        bitsLeft -= 8;
        bytes.add((buffer >> bitsLeft) & 0xFF);
      }
    }
    return Uint8List.fromList(bytes);
  }

  static String _generateHotp(
      Uint8List key, int counter, int digits, Hash hashFunction) {
    final counterBytes = Uint8List(8);
    int value = counter;
    for (int i = 7; i >= 0; i--) {
      counterBytes[i] = value & 0xFF;
      value >>= 8;
    }

    final hash = Hmac(hashFunction, key).convert(counterBytes).bytes;
    final offset = hash[hash.length - 1] & 0x0F;
    final binary = ((hash[offset] & 0x7F) << 24) |
        ((hash[offset + 1] & 0xFF) << 16) |
        ((hash[offset + 2] & 0xFF) << 8) |
        (hash[offset + 3] & 0xFF);

    final mod = math.pow(10, digits).toInt();
    final otp = binary % mod;
    return otp.toString().padLeft(digits, '0');
  }

  /// Encodes UTF-8 bytes as Base32 (useful for tests or key display).
  static String encodeUtf8ToBase32(String text) {
    final bytes = utf8.encode(text);
    final sb = StringBuffer();
    int buffer = 0;
    int bitsLeft = 0;
    for (final b in bytes) {
      buffer = (buffer << 8) | (b & 0xFF);
      bitsLeft += 8;
      while (bitsLeft >= 5) {
        bitsLeft -= 5;
        sb.write(_base32Alphabet[(buffer >> bitsLeft) & 0x1F]);
      }
    }
    if (bitsLeft > 0) {
      sb.write(_base32Alphabet[(buffer << (5 - bitsLeft)) & 0x1F]);
    }
    return sb.toString();
  }
}

class TotpParams {
  final Uint8List secretBytes;
  final int digits;
  final int periodSeconds;
  final Hash hash;

  const TotpParams({
    required this.secretBytes,
    required this.digits,
    required this.periodSeconds,
    this.hash = sha1,
  });
}
