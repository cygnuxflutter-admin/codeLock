import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Calls into MainActivity.kt that only Android answers.
class NativeSecurity {
  NativeSecurity._();

  static const _channel = MethodChannel('com.neev.codelock/security');

  @visibleForTesting
  static bool isAvailable = !kIsWeb && Platform.isAndroid;

  /// Null when it is not there or failed.
  static Future<T?> call<T>(String method,
      [Map<String, Object>? arguments]) async {
    if (!isAvailable) return null;
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } catch (_) {
      return null;
    }
  }
}
