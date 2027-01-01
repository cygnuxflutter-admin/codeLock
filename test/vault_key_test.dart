import 'dart:typed_data';

import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/core/utils/lifecycle.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/security/vault_key_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final key = Uint8List.fromList(List.filled(32, 7));

  tearDown(() => EncryptionHelper.useVaultKey(null));

  test('opens a value locked by standard AES-256-GCM', () {
    EncryptionHelper.useVaultKey(key);
    expect(
        EncryptionHelper.decryptText(
            'cdlk_v2:CQkJCQkJCQkJCQkJZOTiVxfQI+MZQvoK1d5K1Wq9XJ13YqxEKUm5Tjm+'),
        'Café ₹ 1234');
  });

  test('the same text never looks the same twice', () {
    EncryptionHelper.useVaultKey(key);
    final first = EncryptionHelper.encryptText('sample')!;
    final second = EncryptionHelper.encryptText('sample')!;
    expect(first, isNot(second));
    expect(EncryptionHelper.decryptText(first), 'sample');
    expect(EncryptionHelper.decryptText(second), 'sample');
    expect(EncryptionHelper.encryptText(first), first);
  });

  test('another key, or a changed value, does not open', () {
    EncryptionHelper.useVaultKey(key);
    final value = EncryptionHelper.encryptText('sample')!;
    EncryptionHelper.useVaultKey(Uint8List.fromList(List.filled(32, 8)));
    expect(EncryptionHelper.isDamaged(value), isTrue);
    expect(EncryptionHelper.decryptText(value), value,
        reason: 'the value is kept, not lost');
  });

  test('older values move to the phone key and back for a backup', () {
    final shared = EncryptionHelper.encryptText('Old ₹ value')!;
    expect(shared, startsWith('cdlk_enc:'));
    EncryptionHelper.useVaultKey(key);
    for (final old in [shared, 'plain text']) {
      final text = EncryptionHelper.decryptText(old);
      final moved = VaultKeyService.upgradedValue(old)!;
      expect(moved, startsWith('cdlk_v2:'));
      expect(EncryptionHelper.decryptText(moved), text);
      final portable = VaultKeyService.portableValue(moved)!;
      EncryptionHelper.useVaultKey(null);
      expect(EncryptionHelper.decryptText(portable), text,
          reason: 'opens on a phone without this key');
      EncryptionHelper.useVaultKey(key);
    }
  });

  test('empty, damaged and already moved values are left alone', () {
    EncryptionHelper.useVaultKey(key);
    expect(VaultKeyService.upgradedValue(''), isNull);
    expect(VaultKeyService.upgradedValue('cdlk_enc:not-real'), isNull);
    final moved = EncryptionHelper.encryptText('sample')!;
    expect(VaultKeyService.upgradedValue(moved), isNull);
    expect(VaultKeyService.portableValue('cdlk_v2:AAAA'), isNull);
  });

  test('a plain passcode from an older version is encrypted once', () async {
    SharedPreferences.setMockInitialValues({SharedKey.password: '2468'});
    await LocalData.init();
    expect(LocalData.getPasswordData, '2468');
    EncryptionHelper.useVaultKey(key);
    await LocalData.protectPassword();
    final prefs = await SharedPreferences.getInstance();
    final stored = prefs.getString(SharedKey.password)!;
    expect(stored, startsWith('cdlk_v2:'));
    expect(LocalData.getPasswordData, '2468');
    await LocalData.protectPassword();
    expect(prefs.getString(SharedKey.password), stored);
    await LocalData.setPasswordData('1357');
    expect(prefs.getString(SharedKey.password), isNot(contains('1357')));
    expect(LocalData.getPasswordData, '1357');
  });

  group('Starting on a phone', () {
    const channel = MethodChannel('com.neev.codelock/security');
    void answer(Object? Function(String method) reply) =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
                channel, (call) async => reply(call.method));

    setUp(() async {
      SharedPreferences.setMockInitialValues({SharedKey.password: '2468'});
      await LocalData.init();
    });
    tearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null));

    test('a key that exists but does not open stops the app', () async {
      answer((method) => method == 'hasVaultKey'
          ? true
          : throw PlatformException(code: 'KEY_UNAVAILABLE'));
      expect(await VaultKeyService.start(), isFalse);
      expect(LocalData.getPasswordData, '2468');
    });

    test('a phone that cannot make a key keeps working as before', () async {
      answer((method) => method == 'hasVaultKey'
          ? false
          : throw PlatformException(code: 'KEY_UNAVAILABLE'));
      expect(await VaultKeyService.start(), isTrue);
      expect(LocalData.getPasswordData, '2468');
    });

    test('data locked to a lost key is never opened with a new one', () async {
      EncryptionHelper.useVaultKey(key);
      await LocalData.protectPassword();
      EncryptionHelper.useVaultKey(null);
      answer((method) => method == 'hasVaultKey' ? false : key);
      expect(await VaultKeyService.start(), isFalse);
    });
  });

  test('leaving during an ad or a long prompt locks the app', () {
    bool locks(Duration? away, bool isPrompt) =>
        AppLifecycleObserver.mustLockAfter(away, isPrompt: isPrompt);
    expect(locks(null, false), isFalse);
    expect(locks(Duration.zero, false), isFalse);
    expect(locks(const Duration(seconds: 5), false), isTrue);
    expect(locks(const Duration(seconds: 30), true), isFalse);
    expect(locks(const Duration(minutes: 3), true), isTrue);
  });
}
