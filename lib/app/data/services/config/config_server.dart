import 'dart:convert';

import 'package:code_lock/app/core/values/app_urls.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/config/api_log.dart';
import 'package:code_lock/app/data/services/config/network_log.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Fetches the settings that are published in the CodeLock admin panel.
///
/// Nothing about the user or their records is sent.
class ConfigServer {
  static const Duration _timeout = Duration(seconds: 5);

  @visibleForTesting
  static http.Client? clientForTesting;

  /// The address of [path] on the server [address], or null if it may not be used.
  @visibleForTesting
  static Uri? configUri(String address,
      {bool isDebug = kDebugMode, String path = AppUrls.config}) {
    final uri = Uri.tryParse(address.trim());
    if (uri == null || uri.host.isEmpty) return null;
    // Ad units and the update link must not be changeable on the way.
    if (uri.scheme != 'https' && !(isDebug && uri.scheme == 'http')) return null;
    return uri.replace(
        path: '${uri.path.replaceFirst(RegExp(r'/+$'), '')}$path');
  }

  /// Null when this build has no server.
  static Uri? addressOf(String path) => configUri(AppUrls.baseUrl, path: path);

  /// The settings that were fetched last, for when the server cannot be reached.
  static Map<String, dynamic> get saved {
    if (addressOf(AppUrls.config) == null) return {};
    try {
      return _configIn(LocalData.getText(SharedKey.serverConfig)) ?? {};
    } catch (_) {
      return {};
    }
  }

  /// The settings that are live now, or null if the server gave none.
  static Future<Map<String, dynamic>?> fetch() async {
    final uri = addressOf(AppUrls.config);
    if (uri == null) return null;
    final client = clientForTesting ?? http.Client();
    try {
      NetworkLog.record(NetworkUse.appSettings);
      ApiLog.request('GET', uri);
      final response = await client.get(uri).timeout(_timeout);
      ApiLog.response('GET', uri, response);
      if (response.statusCode != 200) {
        debugPrint('[ConfigServer] Answered ${response.statusCode}');
        return null;
      }
      final body = utf8.decode(response.bodyBytes);
      final config = _configIn(body);
      if (config != null) LocalData.setText(SharedKey.serverConfig, body);
      return config;
    } catch (e) {
      debugPrint('[ConfigServer] Not reached: $e');
      return null;
    } finally {
      if (clientForTesting == null) client.close();
    }
  }

  static Map<String, dynamic>? _configIn(String body) {
    if (body.isEmpty) return null;
    final decoded = jsonDecode(body);
    final config = decoded is Map ? decoded['config'] : null;
    // Another page, such as a Wi-Fi login, must not count as settings.
    if (config is! Map<String, dynamic> ||
        !config.containsKey('is_ads_enabled_android')) {
      return null;
    }
    return config;
  }
}
