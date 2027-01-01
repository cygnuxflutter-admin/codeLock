import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/core/widgets/assistant_button.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/ads/ad_click_guard.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';

enum NativeLayout { large, medium, compact }

class CodeLockNativeAd extends StatefulWidget {
  final NativeLayout layoutType;
  final EdgeInsetsGeometry? margin;
  final String? customFactoryId;
  final String? screenName;

  /// Tells apart several ads on one screen, such as the slots in a list.
  final int slot;

  const CodeLockNativeAd({
    Key? key,
    this.layoutType = NativeLayout.large,
    this.margin,
    this.customFactoryId,
    this.screenName,
    this.slot = 0,
  }) : super(key: key);

  /// Fixed height matching the corresponding Android native layout.
  static double heightForLayout(NativeLayout layout) {
    switch (layout) {
      case NativeLayout.compact:
        return 140.0;
      case NativeLayout.medium:
      case NativeLayout.large:
        return 320.0;
    }
  }

  /// Registered platform factory ID for the given [layout].
  static String factoryIdForLayout(NativeLayout layout) {
    switch (layout) {
      case NativeLayout.compact:
        return 'compactNativeAd';
      case NativeLayout.medium:
        return 'listNativeAd';
      case NativeLayout.large:
        return 'largeNativeAd';
    }
  }

  @override
  State<CodeLockNativeAd> createState() => _CodeLockNativeAdState();
}

class _CodeLockNativeAdState extends State<CodeLockNativeAd>
    with
        SingleTickerProviderStateMixin,
        AutomaticKeepAliveClientMixin,
        KeepsAssistantAway {
  NativeAd? _nativeAd;
  bool _isLoaded = false;
  bool _isLoading = false;
  bool _hasFailed = false;
  Timer? _retryTimer;
  int _failureCount = 0;

  static const List<Duration> _retryDelays = [
    Duration(seconds: 30),
    Duration(minutes: 2),
  ];

  /// A loaded ad survives scrolling out of view instead of being requested again.
  @override
  bool get wantKeepAlive => _isLoaded || _isLoading;

  String get _guardKey =>
      widget.slot == 0 ? (widget.screenName ?? '') : '${widget.screenName}#${widget.slot}';

  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;

  late String _activeFactoryId;

  double get adHeight => CodeLockNativeAd.heightForLayout(widget.layoutType);

  /// The unit of this placement, or the shared one.
  String get _unitId {
    final own = RemoteConfigService.instance
        .screenAdUnitId(widget.screenName, 'native');
    return own.isNotEmpty ? own : AdService.to.nativeAdUnitId;
  }

  bool get _isAdAvailable {
    if (!Get.isRegistered<AdService>()) return false;
    return AdService.to.isNativeEnabled &&
        AdService.to.isScreenAdEnabled(widget.screenName, 'native') &&
        AdUnitValidator.isAllowedAdUnitIdForBuild(_unitId);
  }

  @override
  void initState() {
    super.initState();
    _activeFactoryId = widget.customFactoryId ??
        CodeLockNativeAd.factoryIdForLayout(widget.layoutType);

    // Shimmer controller for skeleton loading
    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.easeInOutSine),
    );

    AdConsentService.instance.canRequestAds.addListener(_onConsentChanged);
    PremiumService.instance.isActive.addListener(_hideOrShow);
    AdClickGuard.instance.addListener(_hideOrShow);
    if (_mayRequestNow) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadWhenNear());
    } else {
      _loadAd(); // Hides the card, and tries again after a cooldown.
    }
  }

  /// How far below the screen an ad is requested, so it is ready on arrival.
  static const double _preloadDistance = 250;

  ScrollPosition? _watchedScroll;

  bool get _mayRequestNow =>
      _isAdAvailable &&
      !AdService.to.isNativeCircuitBreakerActive &&
      AdRequestGuard.instance.remainingCooldownSeconds('native', _guardKey) <= 0;

  /// Requests the ad once the user has scrolled near it. An ad that nobody
  /// reaches would be a request without a view.
  void _loadWhenNear() {
    if (!mounted || _isLoaded || _isLoading) return;
    if (!_isNear) {
      if (_watchedScroll == null) {
        _watchedScroll = Scrollable.maybeOf(context)?.position;
        _watchedScroll?.addListener(_loadWhenNear);
      }
      return;
    }
    _stopWatchingScroll();
    _loadAd();
    if (_hasFailed) setState(() {});
  }

  bool get _isNear {
    if (Scrollable.maybeOf(context) == null) return true;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return true;
    final top = box.localToGlobal(Offset.zero).dy;
    return top < MediaQuery.sizeOf(context).height + _preloadDistance &&
        top > -adHeight - _preloadDistance;
  }

  void _stopWatchingScroll() {
    _watchedScroll?.removeListener(_loadWhenNear);
    _watchedScroll = null;
  }

  /// Buying Premium, or too many clicks, takes the ad away at once.
  void _hideOrShow() {
    if (mounted) setState(() {});
  }

  void _onConsentChanged() {
    if (!mounted ||
        !AdConsentService.instance.canRequestAds.value ||
        _isLoaded ||
        _isLoading) {
      return;
    }
    setState(() => _hasFailed = false);
    _loadWhenNear();
  }

  void _retryAfter(Duration delay) {
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () {
      if (!mounted || _isLoaded || _isLoading) return;
      if (!AdRequestGuard.isOnScreen(context)) {
        _retryAfter(AdRequestGuard.hiddenPause);
        return;
      }
      setState(() => _hasFailed = false);
      _loadWhenNear();
    });
  }

  Stopwatch? _loadStopwatch;

  // The text colours are fixed when the ad is requested, so the card behind
  // them must keep the same theme or the text can become unreadable.
  Color _cardColor = CodeLockColor.cardGradientStart;
  Color _cardBorderColor = CodeLockColor.glassBorder;

  void _loadAd() async {
    if (_isLoading || _nativeAd != null) return;

    // 1. Guard checks
    if (!_isAdAvailable) {
      AdLogger.logWarning(
        "NATIVE",
        "Native ads disabled in Remote Config${widget.screenName != null ? ' for ${widget.screenName}' : ''} or Unit ID empty.",
      );
      _hasFailed = true;
      return;
    }

    // 2. Circuit Breaker Check
    if (AdService.to.isNativeCircuitBreakerActive) {
      AdLogger.logWarning(
        "NATIVE",
        "Circuit breaker active (8s cooldown). Skipping request.",
      );
      _hasFailed = true;
      return;
    }

    // 3. Per-screen Rapid Back-and-In Cooldown Check
    if (!AdRequestGuard.instance.tryConsumeSlot('native', _guardKey)) {
      final remainingSec = AdRequestGuard.instance
          .remainingCooldownSeconds('native', _guardKey);
      AdLogger.logWarning(
        "NATIVE",
        "Cooldown active for ${widget.screenName ?? 'screen'} (${remainingSec}s left). Waiting before the next request.",
      );
      _hasFailed = true;
      _retryAfter(Duration(seconds: remainingSec));
      return;
    }

    final unitId = _unitId;
    if (!AdUnitValidator.isAllowedAdUnitIdForBuild(unitId)) {
      _hasFailed = true;
      return;
    }
    _isLoading = true;
    _loadStopwatch = AdLogger.startTimer();
    AdLogger.logRequest(
      "NATIVE",
      unitId: unitId,
      details: "Factory: $_activeFactoryId | Layout: ${widget.layoutType.name}",
    );

    _cardColor = CodeLockColor.cardGradientStart;
    _cardBorderColor = CodeLockColor.glassBorder;
    try {
      _nativeAd = NativeAd(
        adUnitId: unitId,
        factoryId: _activeFactoryId,
        request: const AdRequest(),
        customOptions: _themeOptions(),
        listener: NativeAdListener(
          onAdLoaded: (ad) {
            _isLoading = false;
            if (!mounted) return;
            final elapsed = _loadStopwatch?.elapsed ?? Duration.zero;
            AdLogger.logLoaded(
              "NATIVE",
              unitId: unitId,
              loadTime: elapsed,
              details: "Factory: $_activeFactoryId | Height: ${adHeight}px",
            );
            _shimmerController.stop();
            setState(() {
              _isLoaded = true;
              _hasFailed = false;
            });
            updateKeepAlive();
          },
          onAdFailedToLoad: (ad, error) {
            _isLoading = false;
            final elapsed = _loadStopwatch?.elapsed ?? Duration.zero;
            AdLogger.logFailed(
              "NATIVE",
              unitId: unitId,
              loadTime: elapsed,
              error: error,
              details: "Factory: $_activeFactoryId",
            );
            AnalyticsService.instance.logAdFailed(
              adType: 'native',
              unitId: unitId,
              screenName: widget.screenName,
              error: error,
            );
            ad.dispose();
            _nativeAd = null;
            AdService.to.triggerNativeCircuitBreaker();
            if (mounted) {
              setState(() {
                _isLoaded = false;
                _hasFailed = true;
                _nativeAd = null;
              });
              if (_failureCount < _retryDelays.length) {
                _retryAfter(_retryDelays[_failureCount]);
                _failureCount++;
              }
            }
          },
          onAdImpression: (ad) {
            AdLogger.logImpression("NATIVE", details: "Factory: $_activeFactoryId");
            AnalyticsService.instance.logAdImpression(
              adType: 'native',
              unitId: unitId,
              screenName: widget.screenName,
              extra: {
                'factory_id': _activeFactoryId,
                'layout': widget.layoutType.name,
              },
            );
          },
          onAdClicked: (ad) {
            AdLogger.logClick("NATIVE", details: "Factory: $_activeFactoryId");
            AdClickGuard.instance.recordClick('native');
            AnalyticsService.instance.logAdClicked(
              adType: 'native',
              unitId: unitId,
              screenName: widget.screenName,
            );
          },
          onPaidEvent: AnalyticsService.instance.paidEventLogger(
              adType: 'native', screenName: widget.screenName),
          onAdOpened: (ad) {
            AdLogger.logShow("NATIVE", details: "Opened Full Screen");
          },
          onAdClosed: (ad) {
            AdLogger.logDismissed("NATIVE", details: "Closed from Full Screen");
            AnalyticsService.instance.logAdDismissed(
              adType: 'native',
              unitId: unitId,
              screenName: widget.screenName,
            );
          },
        ),
      );
      await _nativeAd!.load();
    } catch (e) {
      _isLoading = false;
      final elapsed = _loadStopwatch?.elapsed ?? Duration.zero;
      AdLogger.logFailed(
        "NATIVE",
        unitId: unitId,
        loadTime: elapsed,
        error: e,
        details: "Exception caught",
      );
      _nativeAd = null;
      if (mounted) {
        setState(() {
          _isLoaded = false;
          _hasFailed = true;
          _nativeAd = null;
        });
      }
    }
  }

  /// Colours for the Android layout, so the ad matches the current theme.
  Map<String, Object> _themeOptions() => {
        'headlineColor': CodeLockColor.white.toARGB32(),
        'bodyColor': CodeLockColor.infoText.toARGB32(),
        'accentColor': CodeLockColor.accentVibrant.toARGB32(),
      };

  @override
  void dispose() {
    AdConsentService.instance.canRequestAds.removeListener(_onConsentChanged);
    PremiumService.instance.isActive.removeListener(_hideOrShow);
    AdClickGuard.instance.removeListener(_hideOrShow);
    _retryTimer?.cancel();
    _stopWatchingScroll();
    _shimmerController.dispose();
    final adToDispose = _nativeAd;
    _nativeAd = null;
    if (adToDispose != null) {
      // Delay disposal slightly so Android platform view unmounts cleanly
      // preventing "webview is destroyed" warnings from pending looper tasks
      Future.delayed(const Duration(milliseconds: 200), () {
        try {
          adToDispose.dispose();
        } catch (_) {}
      });
    }
    super.dispose();
  }

  Widget _buildAdCardContainer({
    required EdgeInsetsGeometry margin,
    required double shadowOpacity,
    required double shadowBlur,
    required double shadowYOffset,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      margin: margin,
      height: adHeight,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: _cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: _cardBorderColor,
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: (CodeLockColor.isDark
                    ? Colors.black
                    : const Color(0xFF0F172A))
                .withValues(alpha: shadowOpacity),
            blurRadius: shadowBlur,
            offset: Offset(0, shadowYOffset),
          ),
        ],
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // Runs only while its card is on the screen: it would use the battery.
    if (!_isAdAvailable || _hasFailed) {
      _shimmerController.stop();
      return const SizedBox.shrink();
    }

    final effectiveMargin = widget.margin ??
        EdgeInsets.symmetric(
          horizontal: widget.layoutType == NativeLayout.large ? 16 : 20,
          vertical: 6,
        );

    // When ad is loaded: Display Native AdView
    if (_isLoaded && _nativeAd != null) {
      return _buildAdCardContainer(
        margin: effectiveMargin,
        shadowOpacity: 0.06,
        shadowBlur: 14,
        shadowYOffset: 4,
        child: AdWidget(ad: _nativeAd!),
      );
    }

    // While loading: Display Shimmer Skeleton
    if (!_shimmerController.isAnimating) _shimmerController.repeat();
    return _buildAdCardContainer(
      margin: effectiveMargin,
      shadowOpacity: 0.04,
      shadowBlur: 10,
      shadowYOffset: 2,
      child: AnimatedBuilder(
        animation: _shimmerAnimation,
        builder: (context, child) {
          return ShaderMask(
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                stops: [
                  (_shimmerAnimation.value - 0.3).clamp(0.0, 1.0),
                  _shimmerAnimation.value.clamp(0.0, 1.0),
                  (_shimmerAnimation.value + 0.3).clamp(0.0, 1.0),
                ],
                colors: [
                  const Color(0xFF00D285).withValues(alpha: 0.03),
                  const Color(0xFF00D285).withValues(alpha: 0.12),
                  const Color(0xFF00D285).withValues(alpha: 0.03),
                ],
              ).createShader(bounds);
            },
            child: _buildSkeletonLayout(),
          );
        },
      ),
    );
  }

  /// Matches the compact Android layout: media on the left, text beside it.
  Widget _buildCompactSkeleton() {
    Widget block(double height, {double? width, Color? color}) => Container(
          width: width ?? double.infinity,
          height: height,
          decoration: BoxDecoration(
            color: color ?? const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(6),
          ),
        );
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          block(120, width: 120),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 6),
                block(14, width: 110),
                const SizedBox(height: 10),
                block(10),
                const Spacer(),
                block(40,
                    color: const Color(0xFF00D285).withValues(alpha: 0.25)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeletonLayout() {
    if (widget.layoutType == NativeLayout.compact) {
      return _buildCompactSkeleton();
    }
    return Padding(
      padding: const EdgeInsets.all(14.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 120,
                      height: 14,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      height: 10,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F9),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFF00D285).withValues(alpha: 0.25),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ],
      ),
    );
  }
}
