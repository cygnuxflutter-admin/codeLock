import 'package:code_lock/app/data/services/config/network_log.dart';
import 'package:logger/logger.dart';

/// Centralized Logger for Google Mobile Ads
/// Tracks load times, performance metrics, lifecycle callbacks, and errors.
class AdLogger {
  static final Logger _logger = Logger(
    printer: PrettyPrinter(
      methodCount: 0,
      errorMethodCount: 3,
      lineLength: 85,
      colors: true,
      printEmojis: true,
      dateTimeFormat: DateTimeFormat.onlyTimeAndSinceStart,
    ),
  );

  /// Start a stopwatch to track ad load duration
  static Stopwatch startTimer() {
    return Stopwatch()..start();
  }

  /// Format duration into human-readable string (e.g. "482 ms" or "2.35 s")
  static String formatDuration(Duration duration) {
    if (duration.inMilliseconds < 1000) {
      return "${duration.inMilliseconds} ms";
    }
    return "${(duration.inMilliseconds / 1000).toStringAsFixed(2)} s";
  }

  /// Log when an ad request is initiated
  static void logRequest(
    String format, {
    required String unitId,
    String? details,
  }) {
    NetworkLog.record(NetworkUse.ads);
    final detailStr = details != null ? " | $details" : "";
    _logger.d(
      "🚀 [ADS] [$format] [REQUEST STARTED]\n"
      "   • Unit ID: $unitId$detailStr\n"
      "   • Timestamp: ${DateTime.now().toIso8601String()}",
    );
  }

  /// Log when an ad loads successfully with measured load time
  static void logLoaded(
    String format, {
    required String unitId,
    required Duration loadTime,
    String? details,
  }) {
    final detailStr = details != null ? "\n   • Details: $details" : "";
    _logger.i(
      "✅ [ADS] [$format] [LOADED SUCCESSFULLY]\n"
      "   • Load Time: ${formatDuration(loadTime)} (${loadTime.inMilliseconds} ms)\n"
      "   • Unit ID: $unitId$detailStr",
    );
  }

  /// Log when an ad fails to load
  static void logFailed(
    String format, {
    required String unitId,
    required Duration loadTime,
    required dynamic error,
    String? details,
  }) {
    final detailStr = details != null ? "\n   • Details: $details" : "";
    _logger.e(
      "❌ [ADS] [$format] [FAILED TO LOAD]\n"
      "   • Elapsed Time: ${formatDuration(loadTime)} (${loadTime.inMilliseconds} ms)\n"
      "   • Error: $error\n"
      "   • Unit ID: $unitId$detailStr",
    );
  }

  /// Log when an ad is displayed / shown on screen
  static void logShow(
    String format, {
    String? details,
  }) {
    final detailStr = details != null ? " ($details)" : "";
    _logger.i("📱 [ADS] [$format] [DISPLAYED ON SCREEN]$detailStr");
  }

  /// Log when an ad impression is recorded by Google AdMob
  static void logImpression(
    String format, {
    String? details,
  }) {
    final detailStr = details != null ? " ($details)" : "";
    _logger.i("👁️ [ADS] [$format] [IMPRESSION RECORDED]$detailStr");
  }

  /// Log when a user clicks on an ad
  static void logClick(
    String format, {
    String? details,
  }) {
    final detailStr = details != null ? " ($details)" : "";
    _logger.w("👆 [ADS] [$format] [USER CLICKED]$detailStr");
  }

  /// Log when an ad is dismissed / closed by user
  static void logDismissed(
    String format, {
    Duration? viewDuration,
    String? details,
  }) {
    final viewStr = viewDuration != null
        ? " | Viewed for: ${formatDuration(viewDuration)}"
        : "";
    final detailStr = details != null ? " | $details" : "";
    _logger.i("🚪 [ADS] [$format] [DISMISSED / CLOSED]$viewStr$detailStr");
  }

  /// Log ad cooldown, frequency capping, or throttling warnings
  static void logWarning(
    String format,
    String message,
  ) {
    _logger.w("⚠️ [ADS] [$format] $message");
  }

  /// General ad debug info
  static void logInfo(String message) {
    _logger.i("ℹ️ [ADS] $message");
  }
}
