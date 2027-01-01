import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/core/widgets/assistant_button.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/ads/ad_click_guard.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';

class CodeLockBannerAd extends StatefulWidget {
  final EdgeInsetsGeometry padding;
  final String? screenName;

  const CodeLockBannerAd({
    Key? key,
    this.padding = const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    this.screenName,
  }) : super(key: key);

  @override
  State<CodeLockBannerAd> createState() => _CodeLockBannerAdState();
}

class _CodeLockBannerAdState extends State<CodeLockBannerAd>
    with KeepsAssistantAway {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _isLoading = false;
  bool _hasRequestedOnce = false;
  bool _isTouchGated = true;
  Timer? _touchGateTimer;
  Timer? _retryTimer;
  Stopwatch? _loadStopwatch;
  int _failureCount = 0;

  static const List<Duration> _retryDelays = [
    Duration(seconds: 30),
    Duration(minutes: 2),
  ];

  /// The unit of this placement, or the shared one.
  String get _unitId {
    final own = RemoteConfigService.instance
        .screenAdUnitId(widget.screenName, 'banner');
    return own.isNotEmpty ? own : AdService.to.bannerAdUnitId;
  }

  @override
  void initState() {
    super.initState();
    AdConsentService.instance.canRequestAds.addListener(_onConsentChanged);
    PremiumService.instance.isActive.addListener(_hideOrShow);
    AdClickGuard.instance.addListener(_hideOrShow);
  }

  /// Buying Premium, or too many clicks, takes the ad away at once.
  void _hideOrShow() {
    if (mounted) setState(() {});
  }

  void _onConsentChanged() {
    if (!mounted || !AdConsentService.instance.canRequestAds.value) return;
    if (_bannerAd == null && !_isLoading) _loadAdaptiveBanner(isRetry: true);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_hasRequestedOnce || _isLoading || _bannerAd != null) {
      return;
    }
    _loadAdaptiveBanner();
  }

  void _retryAfter(Duration delay) {
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      if (!mounted || _bannerAd != null || _isLoading) return;
      if (!AdRequestGuard.isOnScreen(context)) {
        _retryAfter(AdRequestGuard.hiddenPause);
        return;
      }
      _loadAdaptiveBanner(isRetry: true);
    });
  }

  void _loadAdaptiveBanner({bool isRetry = false}) async {
    if (_bannerAd != null || _isLoading) return;
    if (!isRetry && _hasRequestedOnce) return;

    if (!Get.isRegistered<AdService>() ||
        !AdService.to.isBannerEnabled ||
        !AdService.to.isScreenAdEnabled(widget.screenName, 'banner') ||
        !AdUnitValidator.isAllowedAdUnitIdForBuild(_unitId)) {
      _hasRequestedOnce = true;
      AdLogger.logWarning("BANNER", "Banner ads are disabled in Remote Config${widget.screenName != null ? ' for ${widget.screenName}' : ''} or Unit ID is empty.");
      return;
    }

    if (!AdRequestGuard.instance.tryConsumeSlot('banner', widget.screenName)) {
      _hasRequestedOnce = true;
      final remainingSec = AdRequestGuard.instance
          .remainingCooldownSeconds('banner', widget.screenName);
      AdLogger.logWarning(
        "BANNER",
        "Cooldown active for ${widget.screenName ?? 'screen'} (${remainingSec}s left). Waiting before the next request.",
      );
      _retryAfter(Duration(seconds: remainingSec));
      return;
    }

    _hasRequestedOnce = true;
    _isLoading = true;

    final width = MediaQuery.of(context).size.width.truncate();
    // The newer "large" size can take a fifth of the screen; keep the slim one.
    final AdSize? adaptiveSize =
        // ignore: deprecated_member_use
        await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(width);

    if (!mounted) {
      _isLoading = false;
      return;
    }

    final unitId = _unitId;
    if (!AdUnitValidator.isAllowedAdUnitIdForBuild(unitId)) {
      _isLoading = false;
      return;
    }

    final adSize = adaptiveSize ?? AdSize.banner;

    _loadStopwatch = AdLogger.startTimer();
    AdLogger.logRequest("BANNER", unitId: unitId, details: "Size: ${adSize.width}x${adSize.height}, Screen Width: $width");

    _bannerAd = BannerAd(
      adUnitId: unitId,
      size: adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          _isLoading = false;
          if (!mounted) return;
          final elapsed = _loadStopwatch?.elapsed ?? Duration.zero;
          int gateSeconds = AdService.to.bannerTouchGatingSeconds;
          final banner = ad as BannerAd;

          AdLogger.logLoaded(
            "BANNER",
            unitId: unitId,
            loadTime: elapsed,
            details: "Size: ${banner.size.width}x${banner.size.height} | Touch Gating: ${gateSeconds}s (Tier ${AdService.to.userTier})",
          );

          setState(() {
            _isLoaded = true;
            _isTouchGated = true;
          });

          // Smart Touch Gating: Keep banner unclickable for 1-2 seconds after render
          _touchGateTimer?.cancel();
          _touchGateTimer = Timer(Duration(seconds: gateSeconds), () {
            if (mounted) {
              AdLogger.logInfo("BANNER Touch Gating released. Banner is now clickable.");
              setState(() {
                _isTouchGated = false;
              });
            }
          });
        },
        onAdFailedToLoad: (ad, error) {
          _isLoading = false;
          // AdMob could not replace the ad on screen. That one stays, and AdMob
          // tries again by itself.
          if (_isLoaded) return;
          final elapsed = _loadStopwatch?.elapsed ?? Duration.zero;
          AdLogger.logFailed(
            "BANNER",
            unitId: unitId,
            loadTime: elapsed,
            error: error,
          );
          AnalyticsService.instance.logAdFailed(
            adType: 'banner',
            unitId: unitId,
            screenName: widget.screenName,
            error: error,
          );
          ad.dispose();
          if (mounted) {
            setState(() {
              _isLoaded = false;
              _bannerAd = null;
            });
            if (_failureCount < _retryDelays.length) {
              _retryAfter(_retryDelays[_failureCount]);
              _failureCount++;
            }
          }
        },
        onAdImpression: (ad) {
          AdLogger.logImpression("BANNER", details: "AdUnit: $unitId");
          AnalyticsService.instance.logAdImpression(
            adType: 'banner',
            unitId: unitId,
            screenName: widget.screenName,
          );
        },
        onAdClicked: (ad) {
          AdLogger.logClick("BANNER", details: "AdUnit: $unitId");
          AdClickGuard.instance.recordClick('banner');
          AnalyticsService.instance.logAdClicked(
            adType: 'banner',
            unitId: unitId,
            screenName: widget.screenName,
          );
        },
        onPaidEvent: AnalyticsService.instance.paidEventLogger(
            adType: 'banner', screenName: widget.screenName),
        onAdOpened: (ad) {
          AdLogger.logShow("BANNER", details: "Opened Full Screen");
        },
        onAdClosed: (ad) {
          AdLogger.logDismissed("BANNER", details: "Closed from Full Screen");
          AnalyticsService.instance.logAdDismissed(
            adType: 'banner',
            unitId: unitId,
            screenName: widget.screenName,
          );
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    AdConsentService.instance.canRequestAds.removeListener(_onConsentChanged);
    PremiumService.instance.isActive.removeListener(_hideOrShow);
    AdClickGuard.instance.removeListener(_hideOrShow);
    _touchGateTimer?.cancel();
    _retryTimer?.cancel();
    final adToDispose = _bannerAd;
    _bannerAd = null;
    if (adToDispose != null) {
      // Delay disposal slightly so Android platform view unmounts cleanly
      Future.delayed(const Duration(milliseconds: 200), () {
        try {
          adToDispose.dispose();
        } catch (_) {}
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // 1. Hide completely when soft keyboard is open
    if (MediaQuery.of(context).viewInsets.bottom > 0) {
      return const SizedBox.shrink();
    }

    // 2. Hide if ads or banners are disabled globally, for this screen, or blocked in release
    if (!Get.isRegistered<AdService>() ||
        !AdService.to.isBannerEnabled ||
        !AdService.to.isScreenAdEnabled(widget.screenName, 'banner') ||
        !AdUnitValidator.isAllowedAdUnitIdForBuild(_unitId)) {
      return const SizedBox.shrink();
    }

    if (_isLoaded && _bannerAd != null) {
      // AdMob replaces a banner about once a minute, also behind another screen,
      // as long as it is attached.
      if (!TickerMode.valuesOf(context).enabled) {
        return Padding(
          padding: widget.padding,
          child: SizedBox(height: _bannerAd!.size.height.toDouble()),
        );
      }
      return Padding(
        padding: widget.padding,
        child: AbsorbPointer(
          absorbing: _isTouchGated, // Smart Touch Gating protection
          child: Container(
            alignment: Alignment.center,
            width: _bannerAd!.size.width.toDouble(),
            height: _bannerAd!.size.height.toDouble(),
            child: AdWidget(ad: _bannerAd!),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
