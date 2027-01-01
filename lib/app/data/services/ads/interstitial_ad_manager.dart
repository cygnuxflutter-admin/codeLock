import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_placement_policy.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/ads/ad_click_guard.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';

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
  int _breakCount = 0;

  /// AdMob advises against asking again right after a failure.
  static const Duration failurePause = Duration(minutes: 1);
  DateTime? _failedAt;

  bool get _hasJustFailed {
    final failedAt = _failedAt;
    if (failedAt == null) return false;
    final age = nowProvider().difference(failedAt);
    return !age.isNegative && age < failurePause;
  }

  @visibleForTesting
  DateTime Function() nowProvider = DateTime.now;

  int get breakCount => _breakCount;

  bool get isCached {
    final loadedAt = _loadedAt;
    if (_cachedInterstitial == null || loadedAt == null) return false;
    if (nowProvider().difference(loadedAt) < maxCacheAge) return true;
    _disposeCached();
    return false;
  }

  /// By days since the first launch, not by launches: somebody can open the app
  /// three times in the first hour. Tier 1: new. Tier 2: learning the app.
  /// Tier 3: everyone else.
  int get userTier {
    final day = LocalData.daysSinceFirstLaunch(nowProvider());
    if (day < RemoteConfigService.instance.newUserDays) return 1;
    if (day < RemoteConfigService.instance.learningUserDays) return 2;
    return 3;
  }

  /// Natural breaks needed before an interstitial is considered.
  int get targetClicks => RemoteConfigService.instance.interstitialBreaks;

  /// Most interstitials today. New users get none unless Remote Config says so.
  int get dailyCap {
    switch (userTier) {
      case 1:
        return RemoteConfigService.instance.interstitialCapNew;
      case 2:
        return RemoteConfigService.instance.interstitialCapLearning;
      default:
        return RemoteConfigService.instance.interstitialCapRegular;
    }
  }

  /// Whether the minimum gap since the last full-screen ad of any kind is over.
  bool get isGapOver {
    final last = LocalData.getLastFullScreenAdTimestamp;
    if (last <= 0) return true;
    final elapsed =
        nowProvider().difference(DateTime.fromMillisecondsSinceEpoch(last));
    return elapsed.isNegative ||
        elapsed.inSeconds >=
            RemoteConfigService.instance.interstitialMinIntervalSeconds;
  }

  bool _isPlacementAvailable(String screenName) =>
      RemoteConfigService.instance.isScreenAdEnabled(screenName, 'interstitial') &&
      AdUnitValidator.isAllowedAdUnitIdForBuild(
          RemoteConfigService.instance.interstitialAdUnitId);

  /// False for a new user, inside the minimum gap after any full-screen ad, and
  /// once the daily limit is used up.
  bool get isWithinFrequencyLimits =>
      isGapOver && LocalData.getInterstitialCountFor(nowProvider()) < dailyCap;

  /// Call when the user leaves [screenName]. [onProceed] runs exactly once:
  /// straight away, or after the ad closes.
  void onNaturalBreak({
    required String screenName,
    required VoidCallback onProceed,
  }) {
    count();
    if (_breakCount >= targetClicks &&
        _isPlacementAvailable(screenName) &&
        isWithinFrequencyLimits &&
        isCached) {
      _breakCount = 0;
      _show(screenName: screenName, onProceed: onProceed);
      return;
    }
    onProceed();
  }

  /// One step towards the next interstitial, on a button where none may
  /// follow: Google Play does not allow a full-screen ad right after a tap that
  /// opens something else.
  void count() {
    // The Premium screen at the start loads its own.
    if (!AdPlacementPolicy.interstitialScreens.any((screen) =>
        screen != 'premium_screen' && _isPlacementAvailable(screen))) {
      return;
    }
    _breakCount++;
    // Load one break ahead, and only if the ad could actually be shown.
    if (_breakCount >= targetClicks - 1 && isWithinFrequencyLimits) preload();
  }

  /// Closing the Premium screen that came after unlocking. AdMob allows no
  /// interstitial at the first opening of the app.
  bool get _mayFollowPaywall =>
      LocalData.getAppLaunchCount > 1 &&
      _isPlacementAvailable('premium_screen') &&
      isWithinFrequencyLimits;

  void preloadForPaywall() {
    if (_mayFollowPaywall) preload();
  }

  void onPaywallClosed({required VoidCallback onProceed}) {
    _mayFollowPaywall && isCached
        ? _show(screenName: 'premium_screen', onProceed: onProceed)
        : onProceed();
  }

  void preload() {
    if (_isLoading || isCached || _hasJustFailed) return;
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
          _failedAt = nowProvider();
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

    ad.onPaidEvent = AnalyticsService.instance
        .paidEventLogger(adType: 'interstitial', screenName: screenName);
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
        AdClickGuard.instance.recordClick('interstitial');
        AnalyticsService.instance.logAdClicked(
            adType: 'interstitial', unitId: unitId, screenName: screenName);
      },
      onAdDismissedFullScreenContent: (ad) {
        LocalData.setLastFullScreenAdTimestamp(
            nowProvider().millisecondsSinceEpoch);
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
    _failedAt = null;
    _breakCount = 0;
    nowProvider = DateTime.now;
  }
}
