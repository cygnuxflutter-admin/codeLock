import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../preferences/shared_pref.dart';
import 'ad_service.dart';
import 'ad_logger.dart';
import 'ad_unit_validator.dart';
import 'remote_config_service.dart';
import '../custom/colors/code_lock_color.dart';
import 'analytics_service.dart';

class InterstitialAdManager {
  InterstitialAdManager._internal();
  static final InterstitialAdManager instance = InterstitialAdManager._internal();

  InterstitialAd? _cachedInterstitial;
  bool _isLoading = false;
  DateTime? _lastInterstitialDismissed;
  DateTime? _lastClickTime;
  DateTime? _adShowStartTime;
  Stopwatch? _loadStopwatch;
  int _clickCount = 0;

  int get clickCount => _clickCount;
  bool get isCached => _cachedInterstitial != null;
  DateTime? get lastInterstitialDismissed => _lastInterstitialDismissed;

  /// User Tier Segmentation Calculation:
  /// Tier 1: 1st time user (launch count <= 1)
  /// Tier 2: 2nd time user (launch count == 2)
  /// Tier 3: 3rd time & regular user (launch count >= 3)
  int get userTier {
    int launches = LocalData.getAppLaunchCount;
    if (launches <= 1) return 1;
    if (launches == 2) return 2;
    return 3;
  }

  /// Target clicks based on user tier
  int get targetClicks {
    switch (userTier) {
      case 1:
        return RemoteConfigService.instance.interstitialTargetTier1;
      case 2:
        return RemoteConfigService.instance.interstitialTargetTier2;
      case 3:
      default:
        return RemoteConfigService.instance.interstitialTargetTier3;
    }
  }

  /// Preload Interstitial Ad (Silent Background JIT)
  void preloadJit({VoidCallback? onLoaded, VoidCallback? onFailed}) {
    if (_cachedInterstitial != null || _isLoading) {
      if (_cachedInterstitial != null) onLoaded?.call();
      return;
    }

    if (!RemoteConfigService.instance.isInterstitialEnabled) {
      AdLogger.logWarning("INTERSTITIAL", "Interstitial ads disabled in RemoteConfig.");
      onFailed?.call();
      return;
    }

    final adUnitId = RemoteConfigService.instance.interstitialAdUnitId;
    if (!AdUnitValidator.isAllowedAdUnitIdForBuild(adUnitId)) {
      AdLogger.logWarning(
        "INTERSTITIAL",
        "Interstitial AdUnitId empty or blocked by release live-ad validation.",
      );
      onFailed?.call();
      return;
    }

    _isLoading = true;
    _loadStopwatch = AdLogger.startTimer();
    AdLogger.logRequest(
      "INTERSTITIAL",
      unitId: adUnitId,
      details: "Tier: $userTier | App Launches: ${LocalData.getAppLaunchCount}",
    );

    InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          final elapsed = _loadStopwatch?.elapsed ?? Duration.zero;
          AdLogger.logLoaded(
            "INTERSTITIAL",
            unitId: adUnitId,
            loadTime: elapsed,
            details: "Cached in RAM ready for instant display",
          );
          _cachedInterstitial = ad;
          _isLoading = false;
          onLoaded?.call();
        },
        onAdFailedToLoad: (error) {
          final elapsed = _loadStopwatch?.elapsed ?? Duration.zero;
          AdLogger.logFailed(
            "INTERSTITIAL",
            unitId: adUnitId,
            loadTime: elapsed,
            error: error,
          );
          _cachedInterstitial = null;
          _isLoading = false;
          onFailed?.call();
        },
      ),
    );
  }

  /// Handle User Action Click with N-1 Preload & Tier Capping (or Screen-Specific JSON config)
  void onActionClick({String? screenName, required VoidCallback onProceed}) {
    // If ads are disabled, screen has interstitial disabled, or unit ID is invalid/empty, proceed immediately
    if (!RemoteConfigService.instance.isInterstitialEnabled ||
        (screenName != null && !RemoteConfigService.instance.isScreenAdEnabled(screenName, 'interstitial')) ||
        !AdUnitValidator.isAllowedAdUnitIdForBuild(RemoteConfigService.instance.interstitialAdUnitId)) {
      onProceed();
      return;
    }

    // Rapid click protection (within 800ms)
    final now = DateTime.now();
    if (_lastClickTime != null && now.difference(_lastClickTime!).inMilliseconds < 800) {
      AdLogger.logWarning("INTERSTITIAL", "Rapid tap ignored (<800ms).");
      onProceed();
      return;
    }
    _lastClickTime = now;

    _clickCount++;
    // Global user tier-based target clicks (1st time, 2nd time, 3rd time user)
    int target = targetClicks;
    int remaining = (target - _clickCount) > 0 ? (target - _clickCount) : 0;

    // Distinct Visual Terminal Log for easy monitoring
    print("╔════════════════════════════════════════════════════════════════");
    print("║ 🎯 [INTERSTITIAL ADS CLICK COUNT]");
    print("║   • Screen: ${screenName ?? 'Unknown Screen'}");
    print("║   • Click Count: $_clickCount / $target (Remaining: $remaining)");
    print("║   • User Tier: Tier $userTier | Total App Launches: ${LocalData.getAppLaunchCount}");
    if (_clickCount >= target) {
      print("║ 🚀 TARGET REACHED! Showing Interstitial Ad with Loader...");
    } else if (_clickCount == (target - 1)) {
      print("║ ⚡ TARGET - 1 REACHED! Silent background preload initiated...");
    }
    print("╚════════════════════════════════════════════════════════════════");

    AdLogger.logInfo("INTERSTITIAL Action Click${screenName != null ? ' [$screenName]' : ''}: $_clickCount / Target: $target (Tier $userTier, Remaining: $remaining)");

    // N - 1 Smart JIT Rule: Preload on target - 1
    if (_clickCount == (target - 1)) {
      AdLogger.logInfo("INTERSTITIAL Target - 1 reached! Silent background preload initiated.");
      preloadJit();
    }

    // Target Reached! Show ad with loader
    if (_clickCount >= target) {
      AdLogger.logInfo("INTERSTITIAL Target $target reached! Showing ad with loader.");
      _clickCount = 0;
      _showInterstitialWithFallback(screenName: screenName, onProceed: onProceed);
    } else {
      onProceed();
    }
  }

  /// Show cached interstitial directly with Loader (e.g. for Account Creation or Splash Fallback)
  void showDirectInterstitial({String? screenName, required VoidCallback onProceed}) {
    if (!RemoteConfigService.instance.isInterstitialEnabled ||
        (screenName != null && !RemoteConfigService.instance.isScreenAdEnabled(screenName, 'interstitial')) ||
        !AdUnitValidator.isAllowedAdUnitIdForBuild(RemoteConfigService.instance.interstitialAdUnitId)) {
      onProceed();
      return;
    }

    print("════════════════════════════════════════════════════════════");
    print("👉 [DIRECT INTERSTITIAL] Screen: ${screenName ?? 'Unknown'}");
    print("   • Showing Loader before displaying ad...");
    print("════════════════════════════════════════════════════════════");
    AdLogger.logInfo("Direct Interstitial requested with loader. Cached: ${_cachedInterstitial != null}");

    _showLoaderDialog();

    bool isCompleted = false;
    void finish(VoidCallback action) {
      if (!isCompleted) {
        isCompleted = true;
        if (Get.isDialogOpen ?? false) {
          Get.back();
        }
        action();
      }
    }

    if (_cachedInterstitial != null) {
      Future.delayed(const Duration(milliseconds: 700), () {
        finish(() {
          _showInternal(
            screenName: screenName,
            onProceed: () {
              onProceed();
              preloadJit();
            },
          );
        });
      });
    } else {
      Timer fallbackTimer = Timer(const Duration(seconds: 4), () {
        finish(() {
          onProceed();
          preloadJit();
        });
      });
      preloadJit(
        onLoaded: () {
          fallbackTimer.cancel();
          finish(() {
            _showInternal(
              screenName: screenName,
              onProceed: () {
                onProceed();
                preloadJit();
              },
            );
          });
        },
        onFailed: () {
          fallbackTimer.cancel();
          finish(() {
            onProceed();
          });
        },
      );
    }
  }

  /// Show interstitial with Loading Dialog before display
  void _showInterstitialWithFallback({String? screenName, required VoidCallback onProceed}) {
    // Anti-Spam Check: Minimum 25 seconds cooldown between interstitial ads
    if (_lastInterstitialDismissed != null &&
        DateTime.now().difference(_lastInterstitialDismissed!).inSeconds < 25) {
      final elapsed = DateTime.now().difference(_lastInterstitialDismissed!).inSeconds;
      AdLogger.logWarning("INTERSTITIAL", "Anti-spam 25s cooldown active (${elapsed}s elapsed, 25s min). Skipping ad.");
      print("⏱️ [INTERSTITIAL] Anti-spam cooldown active (${elapsed}s / 25s). Proceeding flow.");
      onProceed();
      return;
    }

    // Display sleek loading dialog before showing ad as requested
    _showLoaderDialog();

    bool isCompleted = false;
    void finish(VoidCallback action) {
      if (!isCompleted) {
        isCompleted = true;
        if (Get.isDialogOpen ?? false) {
          Get.back(); // Dismiss loader dialog
        }
        action();
      }
    }

    // If ad is cached, display loader for a smooth transition (700ms) then show ad!
    if (_cachedInterstitial != null) {
      AdLogger.logInfo("INTERSTITIAL Cached in RAM! Showing loader briefly then displaying ad...");
      print("⏳ [INTERSTITIAL] Showing Loader dialog before displaying cached ad...");
      Future.delayed(const Duration(milliseconds: 700), () {
        finish(() {
          _showInternal(
            screenName: screenName,
            onProceed: () {
              onProceed();
              preloadJit(); // Preload next cycle
            },
          );
        });
      });
      return;
    }

    // Cache Miss: Show loader while preloading with 4s safety timeout
    AdLogger.logWarning("INTERSTITIAL", "Cache miss. Showing loader dialog while fetching ad (4s timeout)...");
    print("⏳ [INTERSTITIAL] Cache miss. Loader visible while downloading ad...");

    // 4s Safety Timer
    Timer fallbackTimer = Timer(const Duration(seconds: 4), () {
      AdLogger.logWarning("INTERSTITIAL", "4s Fallback timeout reached without ad. Proceeding user flow.");
      print("⚠️ [INTERSTITIAL] 4s Timeout reached. Closing loader and proceeding.");
      finish(() {
        onProceed();
        preloadJit();
      });
    });

    // Trigger load attempt
    preloadJit(
      onLoaded: () {
        fallbackTimer.cancel();
        finish(() {
          _showInternal(
            screenName: screenName,
            onProceed: () {
              onProceed();
              preloadJit();
            },
          );
        });
      },
      onFailed: () {
        fallbackTimer.cancel();
        print("❌ [INTERSTITIAL] Ad failed to load. Closing loader and proceeding.");
        finish(() {
          onProceed();
        });
      },
    );
  }

  void _showInternal({String? screenName, required VoidCallback onProceed}) {
    final unitId = RemoteConfigService.instance.interstitialAdUnitId;
    if (_cachedInterstitial == null ||
        !AdUnitValidator.isAllowedAdUnitIdForBuild(unitId)) {
      _cachedInterstitial?.dispose();
      _cachedInterstitial = null;
      onProceed();
      return;
    }

    final targetScreen = screenName ?? AnalyticsService.instance.currentScreen;
    bool wasClicked = false;

    _cachedInterstitial!.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (ad) {
        AdService.to.isShowingAd = true;
        _adShowStartTime = DateTime.now();
        LocalData.markAdShowing(adType: 'interstitial', screenName: targetScreen, unitId: unitId);
        AdLogger.logShow("INTERSTITIAL", details: "AdUnit: $unitId | Screen: $targetScreen");
        AnalyticsService.instance.logAdImpression(
          adType: 'interstitial',
          unitId: unitId,
          screenName: targetScreen,
        );
      },
      onAdImpression: (ad) {
        AdLogger.logImpression("INTERSTITIAL");
      },
      onAdClicked: (ad) {
        wasClicked = true;
        AdLogger.logClick("INTERSTITIAL");
        AnalyticsService.instance.logAdClicked(
          adType: 'interstitial',
          unitId: unitId,
          screenName: targetScreen,
        );
      },
      onAdDismissedFullScreenContent: (ad) {
        AdService.to.markAdDismissed();
        LocalData.markAdDismissed();
        _lastInterstitialDismissed = DateTime.now();
        final viewDuration = _adShowStartTime != null
            ? DateTime.now().difference(_adShowStartTime!)
            : null;
        AdLogger.logDismissed("INTERSTITIAL", viewDuration: viewDuration);
        AnalyticsService.instance.logAdDismissed(
          adType: 'interstitial',
          unitId: unitId,
          screenName: targetScreen,
          viewDuration: viewDuration,
          wasClicked: wasClicked,
        );
        ad.dispose();
        _cachedInterstitial = null;
        onProceed();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        AdLogger.logFailed(
          "INTERSTITIAL",
          unitId: unitId,
          loadTime: Duration.zero,
          error: error,
          details: "Failed to show full screen content",
        );
        AdService.to.markAdDismissed();
        LocalData.markAdDismissed();
        AnalyticsService.instance.logAdFailed(
          adType: 'interstitial',
          unitId: unitId,
          screenName: targetScreen,
          error: error,
        );
        ad.dispose();
        _cachedInterstitial = null;
        onProceed();
      },
    );

    if (Get.isDialogOpen ?? false) {
      Get.back();
    }

    _cachedInterstitial!.show();
  }

  void _showLoaderDialog({String message = "Loading Ad..."}) {
    if (Get.isDialogOpen ?? false) return;
    Get.dialog(
      Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: BoxDecoration(
            color: CodeLockColor.isDark ? const Color(0xFF131B2E) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: CodeLockColor.glassBorder, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.22),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: CodeLockColor.accentVibrant,
                ),
              ),
              const SizedBox(width: 18),
              Flexible(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      message,
                      style: TextStyle(
                        color: CodeLockColor.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      "Please wait...",
                      style: TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }
}
