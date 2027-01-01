import 'package:code_lock/app/data/services/security/native_security.dart';

/// Time that nobody can move in the phone's settings: milliseconds since the
/// phone started. Without it (not on Android) the normal clock is used.
class SteadyClock {
  SteadyClock._();

  static final Stopwatch _since = Stopwatch();
  static int? _base;

  /// Counts the starts of the phone, because [now] begins again with each.
  static int bootCount = 0;

  static int get now => _base == null
      ? DateTime.now().millisecondsSinceEpoch
      : _base! + _since.elapsedMilliseconds;

  /// Dart's own watch stops while the phone sleeps, so this runs again when
  /// the user comes back.
  static Future<void> sync() async {
    final values = await NativeSecurity.call<List<dynamic>>('steadyClock');
    if (values == null || values.length != 2) return;
    _base = values[0] as int;
    bootCount = values[1] as int;
    _since
      ..reset()
      ..start();
  }
}
