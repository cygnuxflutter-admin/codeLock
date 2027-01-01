import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Prints the calls to CodeLock's server in a debug build, and nowhere else.
class ApiLog {
  static void request(String method, Uri uri, [Map<String, dynamic>? body]) {
    if (kDebugMode) _print('>>> REQUEST $method $uri', body);
  }

  static void response(String method, Uri uri, http.Response response) {
    if (!kDebugMode) return;
    dynamic body;
    try {
      body = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (_) {
      body = response.body;
    }
    _print('<<< RESPONSE ${response.statusCode} $method $uri', body);
  }

  static void _print(String title, dynamic body) {
    debugPrint('[API] $title');
    if (body == null) return;
    // The receipt proves the purchase, so it stays out of logs.
    final shown = body is Map && body.containsKey('purchase_token')
        ? {...body, 'purchase_token': '(hidden)'}
        : body;
    // Line by line: Android cuts long lines off.
    const JsonEncoder.withIndent('  ')
        .convert(shown)
        .split('\n')
        .forEach((line) => debugPrint('[API] $line'));
  }
}
