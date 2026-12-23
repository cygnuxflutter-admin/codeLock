import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../preferences/shared_pref.dart';
import 'ad_service.dart';
import 'ad_logger.dart';
import 'ad_unit_validator.dart';
import 'analytics_service.dart';
import 'app_open_manager.dart';
import 'remote_config_service.dart';

/// Shows an interstitial when the user leaves a non-sensitive screen, and only
/// when one is already loaded. Navigation never waits for an ad.
class InterstitialAdManager {
  InterstitialAdManager._internal();
  static final InterstitialAdManager instance = InterstitialAdManager._internal();

  /// Google expires a loaded interstitial after one hour.
  static const Duration maxCacheAge = Duration(minutes: 55);

  InterstitialAd? _cachedInterstitial;
  DateTime? _loadedAt;
  bool _isLoading = false;
  DateTime? _lastInterstitialDismissed;
  int _breakCount = 0;

  @visibleForTesting
  DateTime Function() nowProvider = DateTime.now;

  int get breakCount => _breakCount;
  DateTime? get lastInterstitialDismissed => _lastInterstitialDismissed;

  bool get isCached {
    final loadedAt = _loadedAt;
    if (_cachedInterstitial == null || loadedAt == null) return false;
    if (nowProvider().difference(loadedAt) < maxCacheAge) return true;
    _disposeCached();
    return false;
  }

  /// Tier 1: first launch. Tier 2: second launch. Tier 3: everyone else.
  int get userTier {
    final launches = LocalData.getAppLaunchCount;
    if (launches <= 1) return 1;
    if (launches == 2) return 2;
    return 3;
  }

  /// Natural breaks needed before an interstitial is considered.
  int get targetClicks {
    switch (userTier) {
      case 1:
        return RemoteConfigService.instance.interstitialTargetTier1;
      case 2:
        return RemoteConfigService.instance.interstitialTargetTier2;
      default:
        return RemoteConfigService.instance.interstitialTargetTier3;
    }
  }

  bool _isPlacementAvailable(String screenName) =>
      RemoteConfigService.instance.isScreenAdEnabled(screenName, 'interstitial') &&
      AdUnitValidator.isAllowedAdUnitIdForBuild(
          RemoteConfigService.instance.interstitialAdUnitId);

  /// False during the first launch, inside the minimum gap after any
  /// full-screen ad, and once the daily limit is used up.
  bool get isWithinFrequencyLimits {
    if (userTier == 1) return false;
    final now = nowProvider();
    final gap = Duration(
        seconds: RemoteConfigService.instance.interstitialMinIntervalSeconds);
    for (final last in [
      _lastInterstitialDismissed,
      AppOpenManager.instance.lastAdDismissed,
    ]) {
      if (last != null && now.difference(last) < gap) return false;
    }
    return LocalData.getInterstitialCountFor(now) <
        RemoteConfigService.instance.interstitialDailyCap;
  }

  /// Call when the user leaves [screenName]. [onProceed] runs exactly once:
  /// straight away, or after the ad closes.
  void onNaturalBreak({
    required String screenName,
    required VoidCallback onProceed,
  }) {
    if (!_isPlacementAvailable(screenName)) {
      onProceed();
      return;
    }

    _breakCount++;
    final target = targetClicks;

    if (_breakCount >= target && isWithinFrequencyLimits && isCached) {
      _breakCount = 0;
      _show(screenName: screenName, onProceed: onProceed);
      return;
    }

    // Load one break ahead, and only if the ad could actually be shown.
    if (_breakCount >= target - 1 && isWithinFrequencyLimits) {
      preload();
    }
    onProceed();
  }

  void preload() {
    if (_isLoading || isCached) return;
    final adUnitId = RemoteConfigService.instance.interstitialAdUnitId;
    if (!RemoteConfigService.instance.isInterstitialEnabled ||
        !AdUnitValidator.isAllowedAdUnitIdForBuild(adUnitId)) {
      return;
    }

    _isLoading = true;
    final stopwatch = AdLogger.startTimer();
    AdLogger.logRequest('INTERSTITIAL', unitId: adUnitId);

    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          AdLogger.logLoaded('INTERSTITIAL',
              unitId: adUnitId, loadTime: stopwatch.elapsed);
          _cachedInterstitial = ad;
          _loadedAt = nowProvider();
          _isLoading = false;
        },
        onAdFailedToLoad: (error) {
          AdLogger.logFailed('INTERSTITIAL',
              unitId: adUnitId, loadTime: stopwatch.elapsed, error: error);
          _isLoading = false;
        },
      ),
    );
  }

  void _disposeCached() {
    _cachedInterstitial?.dispose();
    _cachedInterstitial = null;
    _loadedAt = null;
  }

  void _show({required String screenName, required VoidCallback onProceed}) {
    final ad = _cachedInterstitial!;
    _cachedInterstitial = null;
    _loadedAt = null;

    final unitId = ad.adUnitId;
    DateTime? shownAt;
    bool wasClicked = false;
    bool hasProceeded = false;
    void proceedOnce() {
      if (hasProceeded) return;
      hasProceeded = true;
      onProceed();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        shownAt = DateTime.now();
        if (Get.isRegistered<AdService>()) AdService.to.isShowingAd = true;
        LocalData.markAdShowing(
            adType: 'interstitial', screenName: screenName, unitId: unitId);
        LocalData.recordInterstitialShown(nowProvider());
        AdLogger.logShow('INTERSTITIAL', details: 'Screen: $screenName');
      },
      onAdImpression: (_) {
        AdLogger.logImpression('INTERSTITIAL');
        AnalyticsService.instance.logAdImpression(
            adType: 'interstitial', unitId: unitId, screenName: screenName);
      },
      onAdClicked: (_) {
        wasClicked = true;
        AdLogger.logClick('INTERSTITIAL');
        AnalyticsService.instance.logAdClicked(
            adType: 'interstitial', unitId: unitId, screenName: screenName);
      },
      onAdDismissedFullScreenContent: (ad) {
        _lastInterstitialDismissed = nowProvider();
        if (Get.isRegistered<AdService>()) AdService.to.markAdDismissed();
        LocalData.markAdDismissed();
        final viewDuration =
            shownAt == null ? null : DateTime.now().difference(shownAt!);
        AdLogger.logDismissed('INTERSTITIAL', viewDuration: viewDuration);
        AnalyticsService.instance.logAdDismissed(
          adType: 'interstitial',
          unitId: unitId,
          screenName: screenName,
          viewDuration: viewDuration,
          wasClicked: wasClicked,
        );
        ad.dispose();
        proceedOnce();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        AdLogger.logFailed('INTERSTITIAL',
            unitId: unitId,
            loadTime: Duration.zero,
            error: error,
            details: 'Failed to show');
        if (Get.isRegistered<AdService>()) AdService.to.markAdDismissed();
        LocalData.markAdDismissed();
        AnalyticsService.instance.logAdFailed(
            adType: 'interstitial',
            unitId: unitId,
            screenName: screenName,
            error: error);
        ad.dispose();
        proceedOnce();
      },
    );

    ad.show();
  }

  @visibleForTesting
  void resetForTesting() {
    _cachedInterstitial = null;
    _loadedAt = null;
    _isLoading = false;
    _lastInterstitialDismissed = null;
    _breakCount = 0;
    nowProvider = DateTime.now;
  }
}
