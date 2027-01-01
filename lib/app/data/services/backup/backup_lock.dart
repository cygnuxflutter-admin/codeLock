import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' show Hmac, sha256;
import 'package:flutter/foundation.dart';
import 'package:pointycastle/export.dart'
    show
        AESEngine,
        CTRStreamCipher,
        HMac,
        KeyParameter,
        PBKDF2KeyDerivator,
        ParametersWithIV,
        Pbkdf2Parameters,
        SHA256Digest;

/// Locks a whole backup, records and photos, with the user's backup password.
///
/// Layout: [_mark], rounds (4 bytes), salt (16), start value (16), the backup
/// in AES-256-CTR, and an HMAC-SHA256 of everything before it. The keys come
/// from the password with PBKDF2-HMAC-SHA256.
class BackupLock {
  BackupLock._();

  static final Uint8List _mark = ascii.encode('CDLKBAK1');
  static const int _saltLength = 16;
  static const int _macLength = 32;
  static const int _headerLength = 8 + 4 + _saltLength + 16;
  static const int _maxRounds = 5000000;

  /// How often the password is hashed. Every backup stores its own number, so
  /// this can grow later.
  @visibleForTesting
  static int rounds = 200000;

  /// False for the older backups, which are plain zip files.
  static bool isLocked(List<int> bytes) =>
      bytes.length >= _mark.length &&
      listEquals(bytes.sublist(0, _mark.length), _mark);

  static Future<Uint8List> lock(List<int> backup, String password) =>
      compute(_lock, [backup, password, rounds]);

  /// The backup, or null when the password is wrong or the file is damaged.
  static Future<Uint8List?> unlock(List<int> bytes, String password) =>
      compute(_unlock, [bytes, password]);

  static Uint8List _lock(List<Object> input) {
    final backup = input[0] as List<int>;
    final random = Random.secure();
    final header = Uint8List(_headerLength)..setAll(0, _mark);
    ByteData.sublistView(header).setUint32(8, input[2] as int);
    for (var i = 12; i < _headerLength; i++) {
      header[i] = random.nextInt(256);
    }
    final keys = _keysFor(input[1] as String, header);
    final end = _headerLength + backup.length;
    final out = Uint8List(end + _macLength)
      ..setAll(0, header)
      ..setAll(_headerLength, _crypt(keys, header, Uint8List.fromList(backup)));
    out.setAll(end, _macOf(keys, Uint8List.sublistView(out, 0, end)));
    return out;
  }

  static Uint8List? _unlock(List<Object> input) {
    final bytes = Uint8List.fromList(input[0] as List<int>);
    final end = bytes.length - _macLength;
    if (!isLocked(bytes) || end < _headerLength) return null;
    final header = Uint8List.sublistView(bytes, 0, _headerLength);
    final rounds = ByteData.sublistView(header).getUint32(8);
    if (rounds < 1 || rounds > _maxRounds) return null;
    final keys = _keysFor(input[1] as String, header);
    final expected = _macOf(keys, Uint8List.sublistView(bytes, 0, end));
    var difference = 0;
    for (var i = 0; i < _macLength; i++) {
      difference |= expected[i] ^ bytes[end + i];
    }
    if (difference != 0) return null;
    return _crypt(
        keys, header, Uint8List.sublistView(bytes, _headerLength, end));
  }

  /// One key for the text and one for the check.
  static List<Uint8List> _keysFor(String password, Uint8List header) {
    final rounds = ByteData.sublistView(header).getUint32(8);
    final salt = Uint8List.fromList(header.sublist(12, 12 + _saltLength));
    final derivator = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, rounds, 32));
    final main = Hmac(
        sha256, derivator.process(Uint8List.fromList(utf8.encode(password))));
    return [
      for (final use in ['encrypt', 'check'])
        Uint8List.fromList(main.convert(ascii.encode(use)).bytes),
    ];
  }

  static List<int> _macOf(List<Uint8List> keys, Uint8List data) =>
      Hmac(sha256, keys[1]).convert(data).bytes;

  static Uint8List _crypt(
      List<Uint8List> keys, Uint8List header, Uint8List data) {
    final iv = Uint8List.fromList(header.sublist(12 + _saltLength));
    final cipher = CTRStreamCipher(AESEngine())
      ..init(true, ParametersWithIV(KeyParameter(keys[0]), iv));
    return cipher.process(data);
  }
}
