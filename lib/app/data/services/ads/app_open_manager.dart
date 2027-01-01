import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/ads/ad_click_guard.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/ads/interstitial_ad_manager.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';

/// App open ads, shown over the splash screen on a cold start and nowhere else.
///
/// There is deliberately no ad on resume: returning to the app leads straight
/// to the lock screen, and authentication is always ad free.
class AppOpenManager {
  AppOpenManager._internal();
  static final AppOpenManager instance = AppOpenManager._internal();

  static const String testAndroidAppOpen = 'ca-app-pub-3940256099942544/9257395921';
  static const String testIOSAppOpen = 'ca-app-pub-3940256099942544/5662645252';

  /// Google expires a loaded app open ad after four hours.
  static const Duration maxCacheAge = Duration(hours: 4);

  AppOpenAd? _appOpenAd;
  DateTime? _loadedAt;
  bool _isLoading = false;
  bool _isSplashOver = false;

  final List<VoidCallback> _pendingLoaded = [];
  final List<VoidCallback> _pendingFailed = [];

  bool get isAdAvailable =>
      _appOpenAd != null &&
      _loadedAt != null &&
      DateTime.now().difference(_loadedAt!) < maxCacheAge;

  /// In release builds only validated live AdMob IDs are returned, otherwise ''.
  String get effectiveAdUnitId {
    if (!AdUnitValidator.isReleaseBuild) {
      return Platform.isIOS ? testIOSAppOpen : testAndroidAppOpen;
    }
    final fromJson = AdUnitValidator.resolveLiveAdUnitId(
      _unitIdFromForegroundConfig(),
      adFormat: 'APP_OPEN',
      configKey: RemoteConfigService.keyForegroundAppOpen,
    );
    if (fromJson.isNotEmpty) return fromJson;
    return RemoteConfigService.instance.appOpenAdUnitId;
  }

  String _unitIdFromForegroundConfig() {
    try {
      final raw = RemoteConfigService.instance.getForegroundAppOpenConfigRaw();
      if (raw.isEmpty) return '';
      final decoded = jsonDecode(raw);
      if (decoded is Map) return decoded['app_open_ad']?.toString().trim() ?? '';
    } catch (e) {
      debugPrint('[AppOpenManager] Bad foreground_app_open config: $e');
    }
    return '';
  }

  /// Whether this cold start may show an ad at all: not on the first launch,
  /// not again within the minimum gap, not right after an interstitial, and for
  /// a new user only a few times a day.
  bool get isEligibleForColdStart {
    if (RemoteConfigService.instance.splashScreenAdsManage != 1) return false;
    if (!RemoteConfigService.instance.isScreenAdEnabled('splash_screen', 'app_open')) {
      return false;
    }
    if (!AdUnitValidator.isAllowedAdUnitIdForBuild(effectiveAdUnitId)) return false;
    if (LocalData.getAppLaunchCount <= 1) return false;
    final interstitials = InterstitialAdManager.instance;
    if (!interstitials.isGapOver) return false;
    if (interstitials.userTier == 1 &&
        LocalData.getAppOpenCountFor(DateTime.now()) >=
            RemoteConfigService.instance.appOpenCapNew) {
      return false;
    }
    final last = LocalData.getLastAppOpenAdTimestamp;
    if (last <= 0) return true;
    final elapsed =
        DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(last));
    return elapsed.isNegative ||
        elapsed.inMinutes >= RemoteConfigService.instance.appOpenMinIntervalMinutes;
  }

  void preload() {
    if (isEligibleForColdStart) _load();
  }

  void _load({VoidCallback? onLoaded, VoidCallback? onFailed}) {
    if (isAdAvailable) {
      onLoaded?.call();
      return;
    }
    if (onLoaded != null) _pendingLoaded.add(onLoaded);
    if (onFailed != null) _pendingFailed.add(onFailed);
    if (_isLoading) return;

    final adUnitId = effectiveAdUnitId;
    _isLoading = true;
    final stopwatch = AdLogger.startTimer();
    AdLogger.logRequest('APP_OPEN', unitId: adUnitId);

    AppOpenAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          AdLogger.logLoaded('APP_OPEN',
              unitId: adUnitId, loadTime: stopwatch.elapsed);
          _appOpenAd = ad;
          _loadedAt = DateTime.now();
          _isLoading = false;
          if (_isSplashOver) {
            _appOpenAd = null;
            ad.dispose();
            return;
          }
          _flush(_pendingLoaded);
        },
        onAdFailedToLoad: (error) {
          AdLogger.logFailed('APP_OPEN',
              unitId: adUnitId, loadTime: stopwatch.elapsed, error: error);
          _isLoading = false;
          _flush(_pendingFailed);
        },
      ),
    );
  }

  void _flush(List<VoidCallback> callbacks) {
    final toRun = List<VoidCallback>.from(callbacks);
    _pendingLoaded.clear();
    _pendingFailed.clear();
    for (final callback in toRun) {
      callback();
    }
  }

  /// Shows the cold-start ad if it is ready within [timeout]. [onProceed] runs
  /// exactly once. An ad that arrives too late is dropped rather than shown
  /// over the lock screen.
  void showSplashAdWithTimeout({
    required Duration timeout,
    required VoidCallback onProceed,
  }) {
    _isSplashOver = false;
    if (!isEligibleForColdStart) {
      _isSplashOver = true;
      onProceed();
      return;
    }

    bool isSettled = false;
    void settle(VoidCallback action) {
      if (isSettled) return;
      isSettled = true;
      _isSplashOver = true;
      action();
    }

    final timer = Timer(timeout, () {
      AdLogger.logWarning('APP_OPEN', 'No ad within ${timeout.inSeconds}s. Proceeding.');
      settle(onProceed);
    });

    _load(
      onLoaded: () {
        timer.cancel();
        settle(() => _show(onProceed));
      },
      onFailed: () {
        timer.cancel();
        settle(onProceed);
      },
    );
  }

  void _show(VoidCallback onProceed) {
    final ad = _appOpenAd!;
    _appOpenAd = null;
    _loadedAt = null;

    const screenName = 'splash_screen';
    final unitId = ad.adUnitId;
    DateTime? shownAt;
    bool wasClicked = false;

    ad.onPaidEvent = AnalyticsService.instance
        .paidEventLogger(adType: 'app_open', screenName: screenName);
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        shownAt = DateTime.now();
        if (Get.isRegistered<AdService>()) AdService.to.isShowingAd = true;
        LocalData.markAdShowing(
            adType: 'app_open', screenName: screenName, unitId: unitId);
        LocalData.recordAppOpenShown(shownAt!);
        AdLogger.logShow('APP_OPEN', details: 'Screen: $screenName');
      },
      onAdImpression: (_) {
        AdLogger.logImpression('APP_OPEN');
        AnalyticsService.instance.logAdImpression(
            adType: 'app_open', unitId: unitId, screenName: screenName);
      },
      onAdClicked: (_) {
        wasClicked = true;
        AdLogger.logClick('APP_OPEN');
        AdClickGuard.instance.recordClick('app_open');
        AnalyticsService.instance.logAdClicked(
            adType: 'app_open', unitId: unitId, screenName: screenName);
      },
      onAdDismissedFullScreenContent: (ad) {
        LocalData.setLastFullScreenAdTimestamp(
            DateTime.now().millisecondsSinceEpoch);
        if (Get.isRegistered<AdService>()) AdService.to.markAdDismissed();
        LocalData.markAdDismissed();
        final viewDuration =
            shownAt == null ? null : DateTime.now().difference(shownAt!);
        AdLogger.logDismissed('APP_OPEN', viewDuration: viewDuration);
        AnalyticsService.instance.logAdDismissed(
          adType: 'app_open',
          unitId: unitId,
          screenName: screenName,
          viewDuration: viewDuration,
          wasClicked: wasClicked,
        );
        ad.dispose();
        onProceed();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        AdLogger.logFailed('APP_OPEN',
            unitId: unitId,
            loadTime: Duration.zero,
            error: error,
            details: 'Failed to show');
        if (Get.isRegistered<AdService>()) AdService.to.markAdDismissed();
        LocalData.markAdDismissed();
        AnalyticsService.instance.logAdFailed(
            adType: 'app_open',
            unitId: unitId,
            screenName: screenName,
            error: error);
        ad.dispose();
        onProceed();
      },
    );

    ad.show();
  }
}
