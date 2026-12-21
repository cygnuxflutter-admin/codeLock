import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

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
      if (secret.isEmpty || digits < 4 || digits > 8 || period <= 0) {
        return null;
      }
      final keyBytes = decodeBase32(secret);
      if (keyBytes == null || keyBytes.isEmpty) return null;
      return TotpParams(
        secretBytes: keyBytes,
        digits: digits,
        periodSeconds: period,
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

    return _generateHotp(params.secretBytes, counter, digits);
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

  static String _generateHotp(Uint8List key, int counter, int digits) {
    final counterBytes = Uint8List(8);
    int value = counter;
    for (int i = 7; i >= 0; i--) {
      counterBytes[i] = value & 0xFF;
      value >>= 8;
    }

    final hash = _hmacSha1(key, counterBytes);
    final offset = hash[hash.length - 1] & 0x0F;
    final binary = ((hash[offset] & 0x7F) << 24) |
        ((hash[offset + 1] & 0xFF) << 16) |
        ((hash[offset + 2] & 0xFF) << 8) |
        (hash[offset + 3] & 0xFF);

    final mod = math.pow(10, digits).toInt();
    final otp = binary % mod;
    return otp.toString().padLeft(digits, '0');
  }

  static Uint8List _hmacSha1(Uint8List key, Uint8List message) {
    const int blockSize = 64;
    Uint8List paddedKey = Uint8List(blockSize);
    if (key.length > blockSize) {
      final hashed = _sha1(key);
      paddedKey.setRange(0, hashed.length, hashed);
    } else {
      paddedKey.setRange(0, key.length, key);
    }

    final oKeyPad = Uint8List(blockSize);
    final iKeyPad = Uint8List(blockSize);
    for (int i = 0; i < blockSize; i++) {
      oKeyPad[i] = paddedKey[i] ^ 0x5C;
      iKeyPad[i] = paddedKey[i] ^ 0x36;
    }

    final innerInput = Uint8List(blockSize + message.length)
      ..setRange(0, blockSize, iKeyPad)
      ..setRange(blockSize, blockSize + message.length, message);
    final innerHash = _sha1(innerInput);

    final outerInput = Uint8List(blockSize + innerHash.length)
      ..setRange(0, blockSize, oKeyPad)
      ..setRange(blockSize, blockSize + innerHash.length, innerHash);
    return _sha1(outerInput);
  }

  static Uint8List _sha1(Uint8List data) {
    int h0 = 0x67452301;
    int h1 = 0xEFCDAB89;
    int h2 = 0x98BADCFE;
    int h3 = 0x10325476;
    int h4 = 0xC3D2E1F0;

    final int bitLength = data.length * 8;
    final int paddingZeroBytes = (56 - ((data.length + 1) % 64) + 64) % 64;
    final int totalLength = data.length + 1 + paddingZeroBytes + 8;

    final padded = Uint8List(totalLength);
    padded.setRange(0, data.length, data);
    padded[data.length] = 0x80;

    final bd = ByteData.view(padded.buffer);
    bd.setUint32(totalLength - 8, (bitLength >> 32) & 0xFFFFFFFF);
    bd.setUint32(totalLength - 4, bitLength & 0xFFFFFFFF);

    final w = Uint32List(80);
    for (int offset = 0; offset < totalLength; offset += 64) {
      for (int i = 0; i < 16; i++) {
        w[i] = bd.getUint32(offset + (i * 4));
      }
      for (int i = 16; i < 80; i++) {
        w[i] = _rotl32(w[i - 3] ^ w[i - 8] ^ w[i - 14] ^ w[i - 16], 1);
      }

      int a = h0;
      int b = h1;
      int c = h2;
      int d = h3;
      int e = h4;

      for (int i = 0; i < 80; i++) {
        late int f;
        late int k;
        if (i < 20) {
          f = (b & c) | ((~b) & d);
          k = 0x5A827999;
        } else if (i < 40) {
          f = b ^ c ^ d;
          k = 0x6ED9EBA1;
        } else if (i < 60) {
          f = (b & c) | (b & d) | (c & d);
          k = 0x8F1BBCDC;
        } else {
          f = b ^ c ^ d;
          k = 0xCA62C1D6;
        }
        final temp = (_rotl32(a, 5) + f + e + k + w[i]) & 0xFFFFFFFF;
        e = d;
        d = c;
        c = _rotl32(b, 30);
        b = a;
        a = temp;
      }

      h0 = (h0 + a) & 0xFFFFFFFF;
      h1 = (h1 + b) & 0xFFFFFFFF;
      h2 = (h2 + c) & 0xFFFFFFFF;
      h3 = (h3 + d) & 0xFFFFFFFF;
      h4 = (h4 + e) & 0xFFFFFFFF;
    }

    final result = Uint8List(20);
    final out = ByteData.view(result.buffer);
    out.setUint32(0, h0);
    out.setUint32(4, h1);
    out.setUint32(8, h2);
    out.setUint32(12, h3);
    out.setUint32(16, h4);
    return result;
  }

  static int _rotl32(int value, int shift) {
    return ((value << shift) | ((value & 0xFFFFFFFF) >> (32 - shift))) &
        0xFFFFFFFF;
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

  const TotpParams({
    required this.secretBytes,
    required this.digits,
    required this.periodSeconds,
  });
}
