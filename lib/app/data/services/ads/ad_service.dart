import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_block_guard.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/ads/app_open_manager.dart';
import 'package:code_lock/app/data/services/ads/interstitial_ad_manager.dart';
import 'package:code_lock/app/data/services/ads/ad_click_guard.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';

/// Guards Banner and Native ad widgets against firing redundant AdMob requests
/// when users rapidly enter/exit the same screen ("back-in-back-in") or when
/// dependency rebuilds re-trigger within a short cooldown window.
class AdRequestGuard {
  AdRequestGuard._();

  static final AdRequestGuard instance = AdRequestGuard._();

  static const Duration defaultCooldown = Duration(seconds: 15);

  Duration cooldownDuration = defaultCooldown;
  DateTime Function()? nowProviderForTesting;

  final Map<String, DateTime> _lastRequestAt = <String, DateTime>{};

  DateTime _now() => (nowProviderForTesting ?? DateTime.now)();

  String _key(String adType, String? screenName) {
    final normalizedScreen = (screenName ?? '').trim().toLowerCase();
    return '${adType.toLowerCase()}:${normalizedScreen.isEmpty ? '_global' : normalizedScreen}';
  }

  /// Returns `true` and records the timestamp if [adType] for [screenName]
  /// is allowed to issue a new AdMob request; returns `false` if still within
  /// [cooldownDuration].
  bool tryConsumeSlot(String adType, String? screenName) {
    final now = _now();
    final key = _key(adType, screenName);
    final last = _lastRequestAt[key];
    if (last != null && now.difference(last) < cooldownDuration) {
      return false;
    }
    _lastRequestAt[key] = now;
    return true;
  }

  /// Remaining whole cooldown seconds (at least 1 when active, 0 when clear).
  int remainingCooldownSeconds(String adType, String? screenName) {
    final now = _now();
    final key = _key(adType, screenName);
    final last = _lastRequestAt[key];
    if (last == null) return 0;
    final remaining = cooldownDuration - now.difference(last);
    if (remaining <= Duration.zero) return 0;
    return (remaining.inMilliseconds / 1000).ceil();
  }

  /// Whether the user can see the screen of [context]. An ad asked for behind
  /// another screen, or while the app is away, is a request nobody sees.
  /// Flutter stops the tickers of a screen that another one covers completely.
  static bool isOnScreen(BuildContext context) {
    final state = WidgetsBinding.instance.lifecycleState;
    return (state == null || state == AppLifecycleState.resumed) &&
        TickerMode.getNotifier(context).value;
  }

  /// How soon to look again whether the user is back.
  static const Duration hiddenPause = Duration(seconds: 5);

  @visibleForTesting
  void resetForTesting() {
    _lastRequestAt.clear();
    cooldownDuration = defaultCooldown;
    nowProviderForTesting = null;
  }
}

class AdService extends GetxService {
  static AdService get to => Get.find();

  final isConfigReady = false.obs;
  final Completer<void> _ready = Completer<void>();

  /// Completes once consent, the SDK and Remote Config are settled.
  Future<void> get whenReady => _ready.future;

  // Active state trackers
  bool isShowingAd = false;
  bool isIntentSuppressed = false; // Set to true during OAuth, Biometrics, Picker
  DateTime? _lastAdDismissedTime;
  DateTime? _nativeCircuitBreakerExpiry;

  void markAdDismissed() {
    _lastAdDismissedTime = DateTime.now();
    SingletonTimer().restartAfterAd();
    SystemChrome.restoreSystemUIOverlays();
    SystemChrome.setSystemUIOverlayStyle(
      CodeLockColor.currentSystemUiOverlayStyle,
    );
    // Delay resetting isShowingAd slightly to allow Flutter lifecycle to settle
    Future.delayed(const Duration(milliseconds: 800), () {
      isShowingAd = false;
    });
  }

  bool get wasAdRecentlyDismissed =>
      _lastAdDismissedTime != null &&
      DateTime.now().difference(_lastAdDismissedTime!).inMilliseconds < 1000;

  // Managers
  AppOpenManager get appOpenManager => AppOpenManager.instance;
  InterstitialAdManager get interstitialManager => InterstitialAdManager.instance;

  // Circuit Breaker for Native Ads (8 seconds cooldown on failure)
  bool get isNativeCircuitBreakerActive =>
      _nativeCircuitBreakerExpiry != null &&
      DateTime.now().isBefore(_nativeCircuitBreakerExpiry!);

  void triggerNativeCircuitBreaker() {
    AdLogger.logWarning("NATIVE", "Circuit Breaker activated for 8s cooldown.");
    _nativeCircuitBreakerExpiry = DateTime.now().add(const Duration(seconds: 8));
  }

  // User Tier Calculation
  int get userTier => interstitialManager.userTier;

  // Touch Gating Seconds for Banners based on User Tier
  int get bannerTouchGatingSeconds {
    switch (userTier) {
      case 1:
        return RemoteConfigService.instance.bannerGateTier1;
      case 2:
        return RemoteConfigService.instance.bannerGateTier2;
      case 3:
      default:
        return RemoteConfigService.instance.bannerGateTier3;
    }
  }

  // Feature Flags
  bool get isAdsEnabled => RemoteConfigService.instance.isAdsEnabled;
  bool get isBannerEnabled => RemoteConfigService.instance.isBannerEnabled;
  bool get isNativeEnabled => RemoteConfigService.instance.isNativeEnabled;
  bool get isInterstitialEnabled => RemoteConfigService.instance.isInterstitialEnabled;
  bool get isAppOpenEnabled => RemoteConfigService.instance.isAppOpenEnabled;
  bool get isRewardedEnabled => RemoteConfigService.instance.isRewardedEnabled;

  // Ad Unit IDs
  String get bannerAdUnitId => RemoteConfigService.instance.bannerAdUnitId;
  String get interstitialAdUnitId => RemoteConfigService.instance.interstitialAdUnitId;
  String get appOpenAdUnitId => RemoteConfigService.instance.appOpenAdUnitId;
  String get nativeAdUnitId => RemoteConfigService.instance.nativeAdUnitId;
  String get rewardedAdUnitId => RemoteConfigService.instance.rewardedAdUnitId;

  @override
  void onInit() {
    super.onInit();
    _initServices();
  }

  Future<void> _initServices() async {
    await LocalData.incrementAppLaunchCount();
    // Analytics sets this too, but the ad rules must not depend on Firebase.
    if (LocalData.getFirstLaunchTimestamp <= 0) {
      await LocalData.setFirstLaunchTimestamp(
          DateTime.now().millisecondsSinceEpoch);
    }
    try {
      // 1. Settle consent and Remote Config together; no ad is requested before both
      await Future.wait([
        AdConsentService.instance.gather(),
        RemoteConfigService.instance.init(),
      ]);
      unawaited(AdBlockGuard.instance.check());
      // 2. Enforce empty testDeviceIds in release builds before initializing SDK
      if (AdUnitValidator.isReleaseBuild) {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(testDeviceIds: const <String>[]),
        );
      }
      await MobileAds.instance.initialize();
      isConfigReady.value = true;

      AdLogger.logInfo(
        "AdMob SDK initialized | App Launch Count: ${LocalData.getAppLaunchCount} | Tier: $userTier\n"
        "   • AdsEnabled: $isAdsEnabled (AppOpen: $isAppOpenEnabled, Interstitial: $isInterstitialEnabled, Banner: $isBannerEnabled, Native: $isNativeEnabled, Rewarded: $isRewardedEnabled)\n"
        "   • Target Clicks (Tier $userTier): ${interstitialManager.targetClicks} breaks | Banner Gate: ${bannerTouchGatingSeconds}s",
      );

      // 3. Only the cold-start ad is loaded up front. Interstitials load one
      // natural break before they can be shown.
      appOpenManager.preload();
    } catch (e) {
      debugPrint('[ADS_LOG] [INIT] Init error: $e');
      isConfigReady.value = true;
    }
    if (!_ready.isCompleted) _ready.complete();
  }

  /// Screen-Level Helpers
  bool isScreenAdEnabled(String? screenName, String adType) =>
      RemoteConfigService.instance.isScreenAdEnabled(screenName, adType);

  /// Safe check used by UI screens to determine whether a rewarded ad gate
  /// should be shown for [screenName] (and optional [placement]).
  static bool isRewardedAdActiveFor(String screenName, {String? placement}) {
    if (Get.isRegistered<AdService>()) {
      if (!AdService.to.isScreenAdEnabled(screenName, 'rewarded')) {
        return false;
      }
      if (placement != null &&
          placement.isNotEmpty &&
          !RemoteConfigService.instance
              .isRewardedPlacementEnabled(screenName, placement: placement)) {
        return false;
      }
      return true;
    }
    return RemoteConfigService.instance
        .isRewardedPlacementEnabled(screenName, placement: placement);
  }

  int getScreenNativeInterval(String? screenName, {int fallback = 2}) =>
      RemoteConfigService.instance.getScreenNativeInterval(screenName, fallback: fallback);

  /// Leaving a non-sensitive screen: may show a preloaded interstitial, then
  /// runs [onProceed].
  static void onNaturalBreak({
    required String screenName,
    required VoidCallback onProceed,
  }) {
    if (!Get.isRegistered<AdService>()) {
      onProceed();
      return;
    }
    InterstitialAdManager.instance
        .onNaturalBreak(screenName: screenName, onProceed: onProceed);
  }

  static void onPaywallClosed({required VoidCallback onProceed}) =>
      Get.isRegistered<AdService>()
          ? InterstitialAdManager.instance.onPaywallClosed(onProceed: onProceed)
          : onProceed();

  /// 100% On-Demand Rewarded Video Ad (0% preload, 8s safety timeout)
  void showRewardedAd({
    String? screenName,
    required BuildContext context,
    required VoidCallback onRewardEarned,
    VoidCallback? onFailed,
    String? loadingMessage,
  }) {
    if (!isAdsEnabled ||
        !isRewardedEnabled ||
        (screenName != null && !isScreenAdEnabled(screenName, 'rewarded'))) {
      debugPrint('[ADS_LOG] [REWARDED] Rewarded ads disabled in RemoteConfig${screenName != null ? ' for $screenName' : ''}. Granting reward directly.');
      onRewardEarned();
      return;
    }

    final adUnitId = rewardedAdUnitId;
    if (!AdUnitValidator.isAllowedAdUnitIdForBuild(adUnitId)) {
      AdLogger.logWarning(
        "REWARDED",
        "Rewarded AdUnitId empty or blocked by release live-ad validation. Granting reward directly.",
      );
      onRewardEarned();
      return;
    }
    InterstitialAdManager.instance.count();

    final targetScreen = screenName ?? AnalyticsService.instance.currentScreen;
    final loadStopwatch = AdLogger.startTimer();
    AdLogger.logRequest("REWARDED", unitId: adUnitId);

    bool isFinished = false;
    bool hasEarnedReward = false;
    bool wasClicked = false;
    DateTime? adShowStartTime;

    // Own the route so closing the loader can never pop a different screen.
    final navigator = Navigator.of(context, rootNavigator: true);
    final loaderRoute = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => PopScope(
        canPop: false,
        child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          decoration: BoxDecoration(
            color: CodeLockColor.isDark ? const Color(0xFF131B2E) : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
                      ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                strokeWidth: 3,
                color: CodeLockColor.accentVibrant,
              ),
              const SizedBox(height: 18),
              Text(
                loadingMessage ?? "Loading your video...",
                style: TextStyle(
                  color: CodeLockColor.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        ),
      ),
    );
    navigator.push(loaderRoute);

    void closeDialogSafely() {
      if (loaderRoute.isActive) navigator.removeRoute(loaderRoute);
    }

    // 8-second Safety Timeout
    Timer timeoutTimer = Timer(const Duration(seconds: 8), () {
      if (!isFinished) {
        AdLogger.logWarning("REWARDED", "8s Safety timeout reached without ad.");
        isFinished = true;
        closeDialogSafely();
        onFailed?.call();
      }
    });

    RewardedAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          if (isFinished) {
            ad.dispose();
            return;
          }
          timeoutTimer.cancel();
          closeDialogSafely();
          final elapsed = loadStopwatch.elapsed;
          AdLogger.logLoaded("REWARDED", unitId: adUnitId, loadTime: elapsed);

          ad.onPaidEvent = AnalyticsService.instance
              .paidEventLogger(adType: 'rewarded', screenName: targetScreen);
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              isShowingAd = true;
              adShowStartTime = DateTime.now();
              LocalData.markAdShowing(adType: 'rewarded', screenName: targetScreen, unitId: adUnitId);
              AdLogger.logShow("REWARDED", details: "AdUnit: $adUnitId | Screen: $targetScreen");
            },
            onAdImpression: (ad) {
              AdLogger.logImpression("REWARDED");
              AnalyticsService.instance.logAdImpression(
                adType: 'rewarded',
                unitId: adUnitId,
                screenName: targetScreen,
              );
            },
            onAdClicked: (ad) {
              wasClicked = true;
              AdLogger.logClick("REWARDED");
              AdClickGuard.instance.recordClick('rewarded');
              AnalyticsService.instance.logAdClicked(
                adType: 'rewarded',
                unitId: adUnitId,
                screenName: targetScreen,
              );
            },
            onAdDismissedFullScreenContent: (ad) {
              markAdDismissed();
              LocalData.markAdDismissed();
              LocalData.setLastFullScreenAdTimestamp(
                  DateTime.now().millisecondsSinceEpoch);
              final viewDuration = adShowStartTime != null
                  ? DateTime.now().difference(adShowStartTime!)
                  : null;
              AdLogger.logDismissed("REWARDED", viewDuration: viewDuration);
              AnalyticsService.instance.logAdDismissed(
                adType: 'rewarded',
                unitId: adUnitId,
                screenName: targetScreen,
                viewDuration: viewDuration,
                wasClicked: wasClicked,
              );
              ad.dispose();
              // Apply the reward once the user is back in the app.
              if (hasEarnedReward && !isFinished) {
                isFinished = true;
                onRewardEarned();
              }
            },
            onAdFailedToShowFullScreenContent: (ad, err) {
              markAdDismissed();
              LocalData.markAdDismissed();
              AdLogger.logFailed("REWARDED", unitId: adUnitId, loadTime: Duration.zero, error: err, details: "Failed to show");
              AnalyticsService.instance.logAdFailed(
                adType: 'rewarded',
                unitId: adUnitId,
                screenName: targetScreen,
                error: err,
              );
              ad.dispose();
              if (!isFinished) {
                isFinished = true;
                onFailed?.call();
              }
            },
          );

          ad.show(onUserEarnedReward: (ad, reward) {
            AdLogger.logInfo("REWARDED User earned reward: ${reward.amount} ${reward.type}");
            AnalyticsService.instance.logRewardEarned(
              rewardType: reward.type,
              amount: reward.amount.toInt(),
              screenName: targetScreen,
            );
            hasEarnedReward = true;
          });
        },
        onAdFailedToLoad: (err) {
          debugPrint('[ADS_LOG] [REWARDED] Ad failed to load: $err');
          AnalyticsService.instance.logAdFailed(
            adType: 'rewarded',
            unitId: adUnitId,
            screenName: targetScreen,
            error: err,
          );
          if (!isFinished) {
            isFinished = true;
            timeoutTimer.cancel();
            closeDialogSafely();
            onFailed?.call();
          }
        },
      ),
    );
  }
}
