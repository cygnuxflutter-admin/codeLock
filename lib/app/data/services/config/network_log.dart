import 'dart:convert';

import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:intl/intl.dart';

/// Why CodeLock itself went online. Stored by name, so do not rename.
enum NetworkUse { ads, drive, appSettings, premium, adBlocker }

/// Counts CodeLock's own internet requests for the Privacy proof screen.
///
/// Only a count per day and reason is kept, on this phone. What Google's ad and
/// Firebase software sends by itself cannot be seen or counted here.
class NetworkLog {
  static const int daysKept = 7;

  static String _dayKey(DateTime day) => DateFormat('yyyy-MM-dd').format(day);

  static Map<String, dynamic> _read() {
    try {
      final raw = LocalData.getText(SharedKey.networkLog);
      if (raw.isEmpty) return {};
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return {};
    }
  }

  static bool _isKept(String key, DateTime now) =>
      key.compareTo(
          _dayKey(DateTime(now.year, now.month, now.day - (daysKept - 1)))) >=
      0;

  static void record(NetworkUse use, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final log = _read()..removeWhere((key, _) => !_isKept(key, today));
    final day = Map<String, dynamic>.from(log[_dayKey(today)] as Map? ?? {});
    day[use.name] = ((day[use.name] as int?) ?? 0) + 1;
    log[_dayKey(today)] = day;
    LocalData.setText(SharedKey.networkLog, jsonEncode(log));
  }

  /// Requests in the last [daysKept] days.
  static int count(NetworkUse use, {DateTime? now}) {
    final today = now ?? DateTime.now();
    int total = 0;
    _read().forEach((key, value) {
      if (!_isKept(key, today)) return;
      total += ((value as Map)[use.name] as int?) ?? 0;
    });
    return total;
  }
}
