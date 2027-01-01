import 'package:flutter/foundation.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';

/// Enforces strict AdMob Ad Unit ID validation so release/Play Store builds
/// can never display Google test ads or fall back to test IDs.
class AdUnitValidator {
  AdUnitValidator._();

  /// Official Google AdMob test publisher ID used across all sample ad units.
  static const String googleTestPublisherId = '3940256099942544';

  /// Explicit set of Google's documented sample/test ad unit IDs.
  static const Set<String> knownTestAdUnitIds = {
    'ca-app-pub-3940256099942544/6300978111', // Android Banner
    'ca-app-pub-3940256099942544/2934735716', // iOS Banner
    'ca-app-pub-3940256099942544/1033173712', // Android Interstitial
    'ca-app-pub-3940256099942544/4411468910', // iOS Interstitial
    'ca-app-pub-3940256099942544/9257395921', // Android App Open
    'ca-app-pub-3940256099942544/5662645252', // iOS App Open
    'ca-app-pub-3940256099942544/2247696110', // Android Native
    'ca-app-pub-3940256099942544/3986624511', // iOS Native
    'ca-app-pub-3940256099942544/5224354917', // Android Rewarded
    'ca-app-pub-3940256099942544/1712485313', // iOS Rewarded
    'ca-app-pub-3940256099942544/5354046379', // Android Rewarded Interstitial
    'ca-app-pub-3940256099942544/6978759866', // iOS Rewarded Interstitial
    'ca-app-pub-3940256099942544/3419835294', // Legacy Android App Open
    'ca-app-pub-3940256099942544/5575463023', // Legacy iOS App Open
  };

  /// Valid live AdMob Ad Unit ID pattern: `ca-app-pub-<publisher>/<slot>`
  /// (rejects App IDs containing `~`, placeholder strings, and all-zero IDs).
  static final RegExp _liveAdUnitIdPattern = RegExp(
    r'^ca-app-pub-(?!0+/)\d{10,20}/(?!0+$)\d{8,15}$',
  );

  static bool? _releaseModeOverrideForTesting;
  static final Set<String> _loggedBlockKeys = <String>{};

  @visibleForTesting
  static set releaseModeOverrideForTesting(bool? value) =>
      _releaseModeOverrideForTesting = value;

  @visibleForTesting
  static void resetLoggedWarningsForTesting() {
    _loggedBlockKeys.clear();
  }

  /// True for non-debug builds (Release APK/AAB & Profile builds).
  static bool get isReleaseBuild => _releaseModeOverrideForTesting ?? !kDebugMode;

  /// Returns true when [adUnitId] is a Google test/sample AdMob ID.
  static bool isTestAdUnitId(String? adUnitId) {
    if (adUnitId == null) return false;
    final normalized = adUnitId.trim().toLowerCase();
    if (normalized.isEmpty) return false;
    if (knownTestAdUnitIds.contains(normalized)) return true;
    const testPrefix = 'ca-app-pub-$googleTestPublisherId';
    return normalized == testPrefix ||
        normalized.startsWith('$testPrefix/') ||
        normalized.startsWith('$testPrefix~');
  }

  /// Returns true only if [adUnitId] is a well-formed non-test live AdMob Ad Unit ID.
  static bool isValidLiveAdUnitId(String? adUnitId) {
    if (adUnitId == null) return false;
    final trimmed = adUnitId.trim();
    if (trimmed.isEmpty || isTestAdUnitId(trimmed)) {
      return false;
    }
    return _liveAdUnitIdPattern.hasMatch(trimmed);
  }

  /// Returns true when [adUnitId] is permitted to load in the current build mode.
  /// In release builds, only validated live AdMob Ad Unit IDs are permitted.
  static bool isAllowedAdUnitIdForBuild(String? adUnitId) {
    if (adUnitId == null) return false;
    final trimmed = adUnitId.trim();
    if (trimmed.isEmpty) return false;
    if (isReleaseBuild) {
      return isValidLiveAdUnitId(trimmed);
    }
    return true;
  }

  /// Validates [candidate] as a live AdMob Ad Unit ID, returning the trimmed ID
  /// or `''` if empty, a test ID, or malformed.
  static String resolveLiveAdUnitId(
    String? candidate, {
    required String adFormat,
    String? configKey,
    bool logWarningOnce = true,
  }) {
    final trimmed = candidate?.trim() ?? '';
    if (trimmed.isEmpty) {
      return '';
    }

    if (isTestAdUnitId(trimmed)) {
      if (logWarningOnce) {
        _logBlockedOnce(
          '$adFormat:${configKey ?? ''}:test:$trimmed',
          adFormat,
          "Blocked test Ad Unit ID '$trimmed'${configKey != null ? ' ($configKey)' : ''} in release build. Test ads are disabled in release.",
        );
      }
      return '';
    }

    if (!isValidLiveAdUnitId(trimmed)) {
      if (logWarningOnce) {
        _logBlockedOnce(
          '$adFormat:${configKey ?? ''}:invalid:$trimmed',
          adFormat,
          "Blocked invalid/non-live Ad Unit ID '$trimmed'${configKey != null ? ' ($configKey)' : ''} in release build.",
        );
      }
      return '';
    }

    return trimmed;
  }

  static void _logBlockedOnce(String dedupKey, String format, String message) {
    if (_loggedBlockKeys.add(dedupKey)) {
      AdLogger.logWarning(format, message);
    }
  }
}
