import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../custom/colors/code_lock_color.dart';
import '../preferences/shared_pref.dart';
import 'app_open_manager.dart';
import 'interstitial_ad_manager.dart';
import 'ad_logger.dart';
import 'ad_unit_validator.dart';
import 'remote_config_service.dart';
import 'analytics_service.dart';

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

  @visibleForTesting
  void resetForTesting() {
    _lastRequestAt.clear();
    cooldownDuration = defaultCooldown;
    nowProviderForTesting = null;
  }
}

class AdService extends GetxService with WidgetsBindingObserver {
  static AdService get to => Get.find();

  final isConfigReady = false.obs;

  // Active state trackers
  bool isShowingAd = false;
  bool isIntentSuppressed = false; // Set to true during OAuth, Biometrics, Picker
  DateTime? _lastAdDismissedTime;
  DateTime? _nativeCircuitBreakerExpiry;

  void markAdDismissed() {
    _lastAdDismissedTime = DateTime.now();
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
    WidgetsBinding.instance.addObserver(this);
    _initServices();
  }

  Future<void> _initServices() async {
    try {
      // 1. Enforce empty testDeviceIds in release builds before initializing SDK
      if (AdUnitValidator.isReleaseBuild) {
        await MobileAds.instance.updateRequestConfiguration(
          RequestConfiguration(testDeviceIds: const <String>[]),
        );
      }
      // 2. Initialize Google Mobile Ads SDK
      await MobileAds.instance.initialize();
      // 3. Increment App Launch Count for Tier Segmentation
      await LocalData.incrementAppLaunchCount();
      // 4. Initialize Remote Config
      await RemoteConfigService.instance.init();
      isConfigReady.value = true;

      AdLogger.logInfo(
        "AdMob SDK initialized | App Launch Count: ${LocalData.getAppLaunchCount} | Tier: $userTier\n"
        "   • AdsEnabled: $isAdsEnabled (AppOpen: $isAppOpenEnabled, Interstitial: $isInterstitialEnabled, Banner: $isBannerEnabled, Native: $isNativeEnabled, Rewarded: $isRewardedEnabled)\n"
        "   • Target Clicks (Tier $userTier): ${interstitialManager.targetClicks} clicks | Banner Gate: ${bannerTouchGatingSeconds}s",
      );

      // 5. Preload App Open and JIT Interstitial if ads enabled and unit IDs are valid for build
      if (isAdsEnabled) {
        if (isAppOpenEnabled &&
            AdUnitValidator.isAllowedAdUnitIdForBuild(
                appOpenManager.effectiveAdUnitId)) {
          appOpenManager.initialize();
        }
        if (isInterstitialEnabled &&
            AdUnitValidator.isAllowedAdUnitIdForBuild(interstitialAdUnitId)) {
          interstitialManager.preloadJit();
        }
      }
    } catch (e) {
      debugPrint('[ADS_LOG] [INIT] Init error: $e');
      isConfigReady.value = true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Handled via AppLifecycleObserver coordinated with MasterPassword lock screen
  }

  /// App Open Ads only show once on initial app launch / Splash Screen per requirement.
  void showResumeAppOpenAd({VoidCallback? onProceed}) {
    onProceed?.call();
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

  int getScreenAdClickCount(String? screenName, {int fallback = 3}) =>
      RemoteConfigService.instance.getScreenAdClickCount(screenName, fallback: fallback);

  int getScreenNativeInterval(String? screenName, {int fallback = 2}) =>
      RemoteConfigService.instance.getScreenNativeInterval(screenName, fallback: fallback);

  /// Trigger action click (counts clicks, preloads on N-1, displays on target)
  void onActionClick({String? screenName, required VoidCallback onProceed}) {
    interstitialManager.onActionClick(screenName: screenName, onProceed: onProceed);
  }

  /// Show cached Interstitial immediately without counting (e.g. account created)
  void showDirectInterstitial({String? screenName, required VoidCallback onProceed}) {
    interstitialManager.showDirectInterstitial(screenName: screenName, onProceed: onProceed);
  }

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

    final targetScreen = screenName ?? AnalyticsService.instance.currentScreen;
    final loadStopwatch = AdLogger.startTimer();
    AdLogger.logRequest("REWARDED", unitId: adUnitId);

    bool isFinished = false;
    bool wasClicked = false;
    DateTime? adShowStartTime;

    // Show Loading Dialog
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 22),
          decoration: BoxDecoration(
            color: CodeLockColor.isDark ? const Color(0xFF131B2E) : Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.35),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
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
                loadingMessage ?? "Loading secure ad to unlock cloud backup...",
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
    );

    void closeDialogSafely() {
      if (Navigator.of(context, rootNavigator: true).canPop()) {
        Navigator.of(context, rootNavigator: true).pop();
      }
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

          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdShowedFullScreenContent: (ad) {
              isShowingAd = true;
              adShowStartTime = DateTime.now();
              LocalData.markAdShowing(adType: 'rewarded', screenName: targetScreen, unitId: adUnitId);
              AdLogger.logShow("REWARDED", details: "AdUnit: $adUnitId | Screen: $targetScreen");
              AnalyticsService.instance.logAdImpression(
                adType: 'rewarded',
                unitId: adUnitId,
                screenName: targetScreen,
              );
            },
            onAdImpression: (ad) {
              AdLogger.logImpression("REWARDED");
            },
            onAdClicked: (ad) {
              wasClicked = true;
              AdLogger.logClick("REWARDED");
              AnalyticsService.instance.logAdClicked(
                adType: 'rewarded',
                unitId: adUnitId,
                screenName: targetScreen,
              );
            },
            onAdDismissedFullScreenContent: (ad) {
              markAdDismissed();
              LocalData.markAdDismissed();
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
            if (!isFinished) {
              isFinished = true;
              onRewardEarned();
            }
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

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }
}
