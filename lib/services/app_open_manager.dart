import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'ad_service.dart';
import 'ad_logger.dart';
import 'ad_unit_validator.dart';
import 'remote_config_service.dart';
import '../preferences/shared_pref.dart';
import 'analytics_service.dart';

/// Configuration model for foreground App Open Ads parsed dynamically from Remote Config.
class ForegroundAppOpenConfig {
  final bool enabled;
  final String appOpenAdUnitId;
  final int cooldownSeconds;
  final bool suppressOnAdClick;
  final bool suppressOnIntent;

  const ForegroundAppOpenConfig({
    this.enabled = true,
    this.appOpenAdUnitId = '',
    this.cooldownSeconds = 5,
    this.suppressOnAdClick = true,
    this.suppressOnIntent = true,
  });

  factory ForegroundAppOpenConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const ForegroundAppOpenConfig();
    return ForegroundAppOpenConfig(
      enabled: json['enabled'] == true ||
          json['enabled'] == 1 ||
          json['enabled']?.toString().toLowerCase() == 'true',
      appOpenAdUnitId: json['app_open_ad']?.toString().trim() ?? '',
      cooldownSeconds: (json['cooldown_seconds'] is num)
          ? (json['cooldown_seconds'] as num).toInt()
          : int.tryParse(json['cooldown_seconds']?.toString() ?? '') ?? 5,
      suppressOnAdClick: json['suppress_on_ad_click'] != false &&
          json['suppress_on_ad_click'] != 0 &&
          json['suppress_on_ad_click']?.toString().toLowerCase() != 'false',
      suppressOnIntent: json['suppress_on_intent'] != false &&
          json['suppress_on_intent'] != 0 &&
          json['suppress_on_intent']?.toString().toLowerCase() != 'false',
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'app_open_ad': appOpenAdUnitId,
        'cooldown_seconds': cooldownSeconds,
        'suppress_on_ad_click': suppressOnAdClick,
        'suppress_on_intent': suppressOnIntent,
      };
}

/// Production-grade, enterprise-ready App Open Ad Management System.
///
/// Implements high-performance Android lifecycle behavior adhering strictly
/// to Google AdMob policy requirements.
class AppOpenManager with WidgetsBindingObserver {
  AppOpenManager._internal();
  static final AppOpenManager instance = AppOpenManager._internal();

  // Test Ad Unit IDs (AdMob Defaults for development)
  static const String testAndroidAppOpen = 'ca-app-pub-3940256099942544/9257395921';
  static const String testIOSAppOpen = 'ca-app-pub-3940256099942544/5662645252';

  // RAM Cache State
  AppOpenAd? _appOpenAd;
  DateTime? _appOpenLoadTime;
  DateTime? _adShowStartTime;
  Stopwatch? _loadStopwatch;
  bool _isLoading = false;
  bool _isShowingAd = false;

  // Lifecycle & State Tracking
  bool _isAppInForeground = true;
  bool _isOnSplashScreen = false;
  bool _hasCompletedColdStart = false;
  bool _wasAdClicked = false;
  bool _isIntentSuppressed = false;
  DateTime? _lastAdDismissedTime;
  DateTime? _lastInterstitialDismissedTime;

  // Pending listeners for thread-safe concurrent load requests
  final List<VoidCallback> _pendingLoadedCallbacks = [];
  final List<VoidCallback> _pendingFailedCallbacks = [];

  // Getters
  bool get isShowingAd => _isShowingAd;
  bool get isOnSplashScreen => _isOnSplashScreen;
  bool get hasCompletedColdStart => _hasCompletedColdStart;

  /// Checks if an App Open ad is cached in RAM and valid (less than 4 hours old per AdMob policy).
  bool get isAdAvailable =>
      _appOpenAd != null &&
      _appOpenLoadTime != null &&
      DateTime.now().difference(_appOpenLoadTime!).inHours < 4;

  /// Initialize observer and attach to Flutter's WidgetsBinding.
  void initialize() {
    WidgetsBinding.instance.addObserver(this);
    AdLogger.logInfo("AppOpenManager initialized and registered as WidgetsBindingObserver.");
    // Warm up the RAM cache on app startup
    preloadAd();
  }

  /// Dispose observer and clear cache.
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _appOpenAd?.dispose();
    _appOpenAd = null;
  }

  /// Inform manager of Splash Screen active status.
  void setSplashScreenActive(bool active) {
    _isOnSplashScreen = active;
    if (!active) {
      _hasCompletedColdStart = true;
    }
  }

  /// External Intent Suppression:
  /// Call before launching Camera, Gallery picker, Biometric prompt, or external browser.
  void suppressNextAppOpen() {
    _isIntentSuppressed = true;
    AdLogger.logInfo("AppOpenManager: Suppressing next App Open ad due to external intent.");
  }

  /// Explicitly reset intent suppression flag.
  void clearIntentSuppression() {
    _isIntentSuppressed = false;
  }

  /// Record Interstitial ad dismissal to enforce the Interstitial Conflict Guard.
  void markInterstitialDismissed() {
    _lastInterstitialDismissedTime = DateTime.now();
  }

  /// Checks if an Interstitial ad was dismissed recently within the given seconds.
  bool wasInterstitialDismissedRecently({int withinSeconds = 5}) {
    DateTime? dismissedAt = _lastInterstitialDismissedTime;
    if (dismissedAt == null && Get.isRegistered<AdService>()) {
      dismissedAt = AdService.to.interstitialManager.lastInterstitialDismissed;
    }
    if (dismissedAt != null) {
      final elapsed = DateTime.now().difference(dismissedAt).inSeconds;
      return elapsed < withinSeconds;
    }
    return false;
  }

  /// Parses Dynamic Firebase Remote Config for foreground App Open settings.
  ForegroundAppOpenConfig get foregroundConfig {
    try {
      final raw = RemoteConfigService.instance.getForegroundAppOpenConfigRaw();
      if (raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          return ForegroundAppOpenConfig.fromJson(decoded);
        }
      }
    } catch (e) {
      debugPrint('[AppOpenManager] Error reading foreground_app_open config: $e');
    }

    // Default fallback
    return ForegroundAppOpenConfig(
      enabled: RemoteConfigService.instance.isAppOpenEnabled,
      appOpenAdUnitId: RemoteConfigService.instance.appOpenAdUnitId,
      cooldownSeconds: 5,
      suppressOnAdClick: true,
      suppressOnIntent: true,
    );
  }

  /// Resolved Ad Unit ID based on platform, build mode, and Remote Config.
  /// In release builds, only validated live AdMob IDs are returned; otherwise `''`.
  String get effectiveAdUnitId {
    if (!AdUnitValidator.isReleaseBuild) {
      return Platform.isIOS ? testIOSAppOpen : testAndroidAppOpen;
    }

    final remoteId = AdUnitValidator.resolveLiveAdUnitId(
      foregroundConfig.appOpenAdUnitId,
      adFormat: 'APP_OPEN',
      configKey: RemoteConfigService.keyForegroundAppOpen,
    );
    if (remoteId.isNotEmpty) return remoteId;

    final fallbackId = AdUnitValidator.resolveLiveAdUnitId(
      RemoteConfigService.instance.appOpenAdUnitId,
      adFormat: 'APP_OPEN',
      configKey: Platform.isIOS
          ? RemoteConfigService.keyIOSAppOpenId
          : RemoteConfigService.keyAndroidAppOpenId,
    );
    if (fallbackId.isNotEmpty) return fallbackId;

    return '';
  }

  // ===========================================================================
  // 1. Preload & RAM Cache Management
  // ===========================================================================

  /// Preload App Open Ad in background (keeps RAM cache ready for 0ms latency).
  void preloadAd({VoidCallback? onLoaded, VoidCallback? onFailed}) {
    loadAd(onLoaded: onLoaded, onFailed: onFailed);
  }

  /// Core Ad Loading with deduplication and 4-hour validity checks.
  void loadAd({VoidCallback? onLoaded, VoidCallback? onFailed}) {
    // 1. If a valid ad is already in RAM, invoke loaded immediately
    if (isAdAvailable) {
      onLoaded?.call();
      return;
    }

    // 2. If a request is actively in progress, queue listeners without firing duplicate network calls
    if (_isLoading) {
      if (onLoaded != null) _pendingLoadedCallbacks.add(onLoaded);
      if (onFailed != null) _pendingFailedCallbacks.add(onFailed);
      AdLogger.logInfo("APP_OPEN load already in progress. Attached listener.");
      return;
    }

    if (onLoaded != null) _pendingLoadedCallbacks.add(onLoaded);
    if (onFailed != null) _pendingFailedCallbacks.add(onFailed);

    final adUnitId = effectiveAdUnitId;
    if (!RemoteConfigService.instance.isAppOpenEnabled ||
        !AdUnitValidator.isAllowedAdUnitIdForBuild(adUnitId)) {
      AdLogger.logWarning(
        "APP_OPEN",
        "App Open Ad disabled or blocked by release live-ad validation.",
      );
      _flushCallbacks(success: false);
      return;
    }

    _isLoading = true;
    _loadStopwatch = AdLogger.startTimer();
    AdLogger.logRequest("APP_OPEN", unitId: adUnitId);

    AppOpenAd.load(
      adUnitId: adUnitId,
      orientation: AppOpenAd.orientationPortrait,
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          final elapsed = _loadStopwatch?.elapsed ?? Duration.zero;
          AdLogger.logLoaded(
            "APP_OPEN",
            unitId: adUnitId,
            loadTime: elapsed,
            details: "Cached in RAM (Valid for 4 hours)",
          );
          _appOpenAd = ad;
          _isLoading = false;
          _appOpenLoadTime = DateTime.now();
          _flushCallbacks(success: true);
        },
        onAdFailedToLoad: (error) {
          final elapsed = _loadStopwatch?.elapsed ?? Duration.zero;
          AdLogger.logFailed(
            "APP_OPEN",
            unitId: adUnitId,
            loadTime: elapsed,
            error: error,
          );
          _isLoading = false;
          _appOpenAd = null;
          _flushCallbacks(success: false);
        },
      ),
    );
  }

  void _flushCallbacks({required bool success}) {
    final callbacks = success
        ? List<VoidCallback>.from(_pendingLoadedCallbacks)
        : List<VoidCallback>.from(_pendingFailedCallbacks);
    _pendingLoadedCallbacks.clear();
    _pendingFailedCallbacks.clear();
    for (final cb in callbacks) {
      cb();
    }
  }

  // ===========================================================================
  // 2. Lifecycle Handling (Background Preload & Foreground Display)
  // ===========================================================================

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _isAppInForeground = false;
        _onAppBackgrounded();
        break;
      case AppLifecycleState.resumed:
        _isAppInForeground = true;
        _onAppForegrounded();
        break;
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  /// Background Preload Strategy:
  /// When app moves to background (paused or hidden), check if AppOpenAd is cached in RAM (< 4 hours old).
  /// If not available and not actively loading, trigger a preload request immediately.
  void _onAppBackgrounded() {
    AdLogger.logInfo("App backgrounded (paused/hidden). Evaluating App Open RAM cache.");
    if (!isAdAvailable && !_isLoading) {
      AdLogger.logInfo("No valid App Open ad in RAM. Initiating background preload for 0ms return.");
      preloadAd();
    }
  }

  /// Foreground Ad Display & Anti-Glitch Controls:
  /// Evaluates safety rules, timing buffers, and suppression flags before displaying ad.
  void _onAppForegrounded() async {
    // 1. Cold Start vs Foreground Guard: Do NOT show foreground ad if user is currently on Splash Screen
    if (_isOnSplashScreen || !_hasCompletedColdStart) {
      AdLogger.logInfo("Splash Screen is currently active or cold start in progress. Skipping foreground ad.");
      return;
    }

    // 2. Check if an ad is already displaying or intent is suppressed
    if (_isShowingAd || (Get.isRegistered<AdService>() && AdService.to.isShowingAd)) {
      AdLogger.logInfo("Ad currently showing. Skipping foreground ad.");
      return;
    }

    final config = foregroundConfig;

    // 3. Remote Config Enabled & Live-ID Check
    if (!RemoteConfigService.instance.isAppOpenEnabled ||
        !config.enabled ||
        !AdUnitValidator.isAllowedAdUnitIdForBuild(effectiveAdUnitId)) {
      AdLogger.logInfo("Foreground App Open ads disabled or no valid live AdUnitId for current build.");
      return;
    }

    // 4. Safe Delay of 400ms:
    // Prevents rendering glitches, race conditions, and window focus conflicts on Android 13/14/15 and Samsung One UI
    await Future.delayed(const Duration(milliseconds: 400));

    // Verify app did not transition back to background during the 400ms buffer
    if (!_isAppInForeground || _isShowingAd) {
      return;
    }

    // 5. Suppression on Ad Click:
    // Suppress App Open ad if user is returning from clicking an ad
    if (config.suppressOnAdClick && _wasAdClicked) {
      AdLogger.logWarning("APP_OPEN", "Suppressing App Open ad: User returned from clicking an ad.");
      _wasAdClicked = false;
      return;
    }

    // 6. Suppression on External Intent:
    // Suppress App Open ad when returning from Camera, Gallery picker, biometric prompt, or external browser
    if (config.suppressOnIntent &&
        (_isIntentSuppressed || (Get.isRegistered<AdService>() && AdService.to.isIntentSuppressed))) {
      AdLogger.logWarning("APP_OPEN", "Suppressing App Open ad: User returned from external intent/picker.");
      _isIntentSuppressed = false;
      if (Get.isRegistered<AdService>()) {
        AdService.to.isIntentSuppressed = false;
      }
      return;
    }

    // 7. Check Cooldown Timer (Configurable, default 5 seconds) to prevent back-to-back ad popups
    if (_lastAdDismissedTime != null) {
      final elapsedSec = DateTime.now().difference(_lastAdDismissedTime!).inSeconds;
      if (elapsedSec < config.cooldownSeconds) {
        AdLogger.logWarning("APP_OPEN", "Cooldown active ($elapsedSec/${config.cooldownSeconds}s). Skipping foreground ad.");
        return;
      }
    }

    // 8. Interstitial Conflict Guard: Do not show App Open Ad if an Interstitial ad was dismissed recently
    if (wasInterstitialDismissedRecently(withinSeconds: config.cooldownSeconds)) {
      AdLogger.logWarning("APP_OPEN", "Interstitial ad was dismissed recently. Skipping App Open ad.");
      return;
    }

    // 9. Display Cached Ad Immediately (0ms Latency)
    if (isAdAvailable) {
      AdLogger.logInfo("APP_OPEN available in RAM! Displaying on Foreground Resume.");
      _showAdInternal(
        screenName: 'foreground_resume',
        onDismissed: () {
          // Immediately preload next ad in background so it's always ready
          preloadAd();
        },
      );
    } else {
      AdLogger.logWarning("APP_OPEN", "No ad cached in RAM on resume. Requesting background preload for next session.");
      preloadAd();
    }
  }

  // ===========================================================================
  // 3. Cold Start / Splash Screen Flow
  // ===========================================================================

  /// Cold Start / Splash Screen Flow with Smart Timeout Buffer and Interstitial Fallback.
  void showSplashAdWithTimeout({
    required Duration timeout,
    required VoidCallback onProceed,
    VoidCallback? onFallbackInterstitial,
  }) {
    _isOnSplashScreen = true;
    bool hasProceeded = false;

    void proceedOnce() {
      if (!hasProceeded) {
        hasProceeded = true;
        _isOnSplashScreen = false;
        _hasCompletedColdStart = true;
        onProceed();
      }
    }

    // 1. Check if Splash Screen ads management is enabled (splash_screen_ads_manage == 1)
    if (RemoteConfigService.instance.splashScreenAdsManage != 1) {
      AdLogger.logInfo("Splash Screen ads disabled in Remote Config (splash_screen_ads_manage != 1). Proceeding.");
      proceedOnce();
      return;
    }

    // 2. Check if App Open ad is enabled and has a valid unit ID for this build
    if (!RemoteConfigService.instance.isAppOpenEnabled ||
        !RemoteConfigService.instance.isScreenAdEnabled('splash_screen', 'app_open') ||
        !AdUnitValidator.isAllowedAdUnitIdForBuild(effectiveAdUnitId)) {
      AdLogger.logInfo("Splash App Open ad disabled or blocked in release build. Checking fallback...");
      _handleSplashFallbackOrProceed(
        proceedOnce: proceedOnce,
        onFallbackInterstitial: onFallbackInterstitial,
      );
      return;
    }

    // 2. Setup Smart Timeout Timer
    Timer timer = Timer(timeout, () {
      if (!hasProceeded) {
        AdLogger.logWarning("APP_OPEN", "Splash timeout reached (${timeout.inSeconds}s). Evaluating fallback...");
        _handleSplashFallbackOrProceed(proceedOnce: proceedOnce, onFallbackInterstitial: onFallbackInterstitial);
      }
    });

    void triggerShow() {
      if (hasProceeded) return;
      timer.cancel();
      AdLogger.logInfo("Displaying Splash App Open Ad.");
      _showAdInternal(
        screenName: 'splash_screen',
        onDismissed: () {
          proceedOnce();
          // Proactively preload in background for future foreground resumes
          preloadAd();
        },
        onFailedToShow: () {
          AdLogger.logWarning("APP_OPEN", "Failed to show Splash App Open ad. Checking fallback...");
          _handleSplashFallbackOrProceed(proceedOnce: proceedOnce, onFallbackInterstitial: onFallbackInterstitial);
        },
      );
    }

    // 3. If ad is already in RAM, show immediately (0ms latency!)
    if (isAdAvailable) {
      AdLogger.logInfo("Splash: RAM cache hit! Showing ad immediately (0ms).");
      triggerShow();
    } else {
      // 4. If loading or not available, wait up to timeout
      AdLogger.logInfo("Splash: Ad not in RAM. Waiting up to ${timeout.inSeconds}s for load.");
      loadAd(
        onLoaded: () {
          triggerShow();
        },
        onFailed: () {
          if (!hasProceeded) {
            timer.cancel();
            AdLogger.logWarning("APP_OPEN", "Splash ad load failed. Checking fallback...");
            _handleSplashFallbackOrProceed(proceedOnce: proceedOnce, onFallbackInterstitial: onFallbackInterstitial);
          }
        },
      );
    }
  }

  void _handleSplashFallbackOrProceed({
    required VoidCallback proceedOnce,
    VoidCallback? onFallbackInterstitial,
  }) {
    // Check if fallback to Interstitial is enabled (app_open_fallback_interstitial == 1)
    final fallbackEnabled = RemoteConfigService.instance.appOpenFallbackInterstitial == 1;

    if (fallbackEnabled) {
      if (onFallbackInterstitial != null) {
        AdLogger.logInfo("Invoking custom Interstitial fallback for Splash.");
        onFallbackInterstitial();
        return;
      } else if (Get.isRegistered<AdService>() && AdService.to.interstitialManager.isCached) {
        AdLogger.logInfo("Showing pre-cached Interstitial ad as Splash fallback.");
        AdService.to.interstitialManager.showDirectInterstitial(
          screenName: 'splash_screen',
          onProceed: proceedOnce,
        );
        return;
      }
    }

    // No fallback or fallback disabled: Navigate immediately without blocking user
    AdLogger.logInfo("No fallback ad available or fallback disabled. Proceeding immediately to main screen.");
    proceedOnce();
  }

  // ===========================================================================
  // 4. Internal Ad Display Engine
  // ===========================================================================

  void _showAdInternal({
    required String screenName,
    VoidCallback? onDismissed,
    VoidCallback? onFailedToShow,
  }) {
    final unitId = effectiveAdUnitId;
    if (_appOpenAd == null || !AdUnitValidator.isAllowedAdUnitIdForBuild(unitId)) {
      _appOpenAd?.dispose();
      _appOpenAd = null;
      onFailedToShow?.call();
      return;
    }

    final adToDisplay = _appOpenAd!;
    bool wasClicked = false;

    adToDisplay.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        _isShowingAd = true;
        if (Get.isRegistered<AdService>()) {
          AdService.to.isShowingAd = true;
        }
        _adShowStartTime = DateTime.now();
        LocalData.markAdShowing(adType: 'app_open', screenName: screenName, unitId: unitId);
        AdLogger.logShow("APP_OPEN", details: "AdUnit: $unitId | Screen: $screenName");
        AnalyticsService.instance.logAdImpression(
          adType: 'app_open',
          unitId: unitId,
          screenName: screenName,
        );
      },
      onAdImpression: (ad) {
        AdLogger.logImpression("APP_OPEN");
      },
      onAdClicked: (ad) {
        wasClicked = true;
        _wasAdClicked = true;
        AdLogger.logClick("APP_OPEN");
        AnalyticsService.instance.logAdClicked(
          adType: 'app_open',
          unitId: unitId,
          screenName: screenName,
        );
      },
      onAdDismissedFullScreenContent: (ad) {
        _lastAdDismissedTime = DateTime.now();
        if (Get.isRegistered<AdService>()) {
          AdService.to.markAdDismissed();
        } else {
          Future.delayed(const Duration(milliseconds: 800), () {
            _isShowingAd = false;
          });
        }
        LocalData.markAdDismissed();

        final viewDuration = _adShowStartTime != null
            ? DateTime.now().difference(_adShowStartTime!)
            : null;
        AdLogger.logDismissed("APP_OPEN", viewDuration: viewDuration);
        AnalyticsService.instance.logAdDismissed(
          adType: 'app_open',
          unitId: unitId,
          screenName: screenName,
          viewDuration: viewDuration,
          wasClicked: wasClicked,
        );

        ad.dispose();
        _appOpenAd = null;
        onDismissed?.call();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        AdLogger.logFailed(
          "APP_OPEN",
          unitId: unitId,
          loadTime: Duration.zero,
          error: error,
          details: "Failed to show full screen App Open content",
        );
        _lastAdDismissedTime = DateTime.now();
        if (Get.isRegistered<AdService>()) {
          AdService.to.markAdDismissed();
        } else {
          _isShowingAd = false;
        }
        LocalData.markAdDismissed();
        AnalyticsService.instance.logAdFailed(
          adType: 'app_open',
          unitId: unitId,
          screenName: screenName,
          error: error,
        );

        ad.dispose();
        _appOpenAd = null;
        onFailedToShow?.call();
      },
    );

    adToDisplay.show();
  }
}
