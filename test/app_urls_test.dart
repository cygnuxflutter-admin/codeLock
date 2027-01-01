import 'dart:io';

import 'package:code_lock/app/core/values/app_urls.dart';
import 'package:code_lock/app/data/services/config/config_server.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every API is on the base URL', () {
    for (final base in [
      'https://api.example.com',
      'https://new.example.com/app/'
    ]) {
      final start = base.replaceFirst(RegExp(r'/$'), '');
      for (final path in [AppUrls.config, AppUrls.verifyPurchase]) {
        expect('${ConfigServer.configUri(base, isDebug: false, path: path)}',
            '$start$path');
      }
    }
  });

  test('the live server is empty or may be used by a released app', () {
    if (AppUrls.liveServer.isEmpty) return;
    expect(
        ConfigServer.configUri(AppUrls.liveServer, isDebug: false), isNotNull);
  });

  test('the Play Store links open the right page', () {
    expect(AppUrls.playStoreOf('com.neev.codelock'), AppUrls.playStore);
    expect(AppUrls.manageSubscription('codelock_premium_yearly'),
        'https://play.google.com/store/account/subscriptions?sku=codelock_premium_yearly&package=com.neev.codelock');
  });

  test('no address is written outside app_urls.dart', () {
    final address = RegExp(r'''['"](https?://[\w$]|/v\d/)''');
    final found = <String>[];
    for (final file in Directory('lib').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      if (file.path.endsWith('app_urls.dart')) continue;
      for (final line in file.readAsLinesSync()) {
        if (address.hasMatch(line)) found.add('${file.path}: ${line.trim()}');
      }
    }
    expect(found, isEmpty);
  });
}
