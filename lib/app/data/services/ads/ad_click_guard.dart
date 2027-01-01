import 'dart:convert';

import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:flutter/foundation.dart';

/// Stops ads on this phone for a while after too many clicks: AdMob can take
/// them for invalid traffic and limit the account. The panel sets the numbers.
///
/// Clicks and stops are kept on the phone, so a restart does not clear them.
/// Listeners hear when ads stop, so that one on screen goes away at once.
class AdClickGuard extends ChangeNotifier {
  AdClickGuard._();
  static final AdClickGuard instance = AdClickGuard._();

  static const String _all = 'all';
  static const Duration _hour = Duration(hours: 1);
  static const Duration _day = Duration(days: 1);

  /// Used until the panel or Firebase has sent its own.
  static const Map<String, List<int>> _defaults = {
    // Clicks in an hour, clicks in a day.
    'app_open': [2, 4],
    'interstitial': [3, 6],
    'native': [7, 14],
    'banner': [2, 4],
    'rewarded': [5, 10],
  };

  @visibleForTesting
  DateTime Function() now = DateTime.now;

  String? _rulesText;
  Map _rules = const {};

  /// Read again only when the text changed: screens ask at every build.
  Map get _config {
    final text = RemoteConfigService.instance.adClickProtectionRaw;
    if (text == _rulesText) return _rules;
    _rulesText = text;
    _rules = _decode(text);
    return _rules;
  }

  String? _savedText;
  Map _saved = const {};

  /// `clicks`: times by ad type. `stopped`: since when, by ad type or [_all].
  Map get _state {
    final text = LocalData.getText(SharedKey.adClicks);
    if (text == _savedText) return _saved;
    _savedText = text;
    _saved = _decode(text);
    return _saved;
  }

  static Map _decode(String text) {
    try {
      final decoded = jsonDecode(text);
      return decoded is Map ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }

  static int _number(Object? value, int orElse) {
    final number = int.tryParse('$value') ?? 0;
    return number > 0 ? number : orElse;
  }

  static bool _isOn(Object? value, bool orElse) =>
      value == null ? orElse : '$value'.toLowerCase() == 'true';

  /// Whether [time] is less than [length] ago. A clock that was set back does
  /// not bring ads back early, unless it was set back by more than [length].
  bool _isWithin(Object? time, Duration length) =>
      time is int &&
      (now().millisecondsSinceEpoch - time).abs() < length.inMilliseconds;

  /// Whether ads of [format] are stopped now. Without one: all ads.
  bool isStopped([String format = _all]) {
    final stopped = _state['stopped'];
    if (stopped is! Map || stopped.isEmpty) return false;
    if (!_isOn(_config['enabled'], true)) return false;
    final length =
        Duration(hours: _number(_config['block_duration_hours'], 24));
    return _isWithin(stopped[_all], length) ||
        _isWithin(stopped[format], length);
  }

  /// Call once for each click on an ad.
  Future<void> recordClick(String format) async {
    final config = _config;
    if (!_isOn(config['enabled'], true)) return;

    final old = _state['clicks'];
    final clicks = <String, List<int>>{
      if (old is Map)
        for (final entry in old.entries)
          if (entry.value is List)
            '${entry.key}': [
              for (final time in entry.value)
                if (_isWithin(time, _day)) time as int
            ],
    };
    final time = now().millisecondsSinceEpoch;
    (clicks[format] ??= []).add(time);

    String? reached(Iterable<int> times, int inHour, int inDay) =>
        times.where((t) => _isWithin(t, _hour)).length >= inHour
            ? 'hour'
            : times.length >= inDay
                ? 'day'
                : null;

    final formats = config['formats'];
    final own = formats is Map && formats[format] is Map
        ? formats[format] as Map
        : const {};
    final defaults = _defaults[format]!;
    final ownLimit = _isOn(own['enabled'], format != 'rewarded')
        ? reached(
            clicks[format]!,
            _number(own['max_clicks_per_hour'], defaults[0]),
            _number(own['max_clicks_per_day'], defaults[1]))
        : null;
    final totalLimit = reached(
        clicks.values.expand((times) => times),
        _number(config['global_max_clicks_per_hour'], 5),
        _number(config['global_max_clicks_per_day'], 10));
    final stopsAll = totalLimit != null ||
        (ownLimit != null &&
            _isOn(config['block_all_ads_on_any_limit'], false));
    final limit = totalLimit ?? ownLimit;

    final stopped = _state['stopped'];
    final text = jsonEncode({
      'clicks': clicks,
      'stopped': {
        if (stopped is Map) ...stopped,
        if (limit != null) stopsAll ? _all : format: time,
      },
    });
    await LocalData.setText(SharedKey.adClicks, text);
    if (limit == null) return;

    final hours = _number(config['block_duration_hours'], 24);
    AdLogger.logWarning(format.toUpperCase(),
        'Too many clicks in one $limit. ${stopsAll ? 'All ads' : 'These ads'} are off for $hours hours.');
    AnalyticsService.instance.logCustomEvent(
      name: 'ad_click_limit_reached',
      parameters: {
        'ad_format': format,
        'limit': limit,
        'stopped': stopsAll ? _all : format,
      },
    );
    notifyListeners();
  }

  @visibleForTesting
  void resetForTesting() {
    now = DateTime.now;
    _rulesText = _savedText = null;
  }
}
