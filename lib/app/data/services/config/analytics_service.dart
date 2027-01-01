import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:get/get.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart'
    show OnPaidEventCallback;
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';
import 'package:code_lock/app/data/services/ads/install_source.dart';
import 'package:code_lock/app/data/services/ads/interstitial_ad_manager.dart';

/// Centralized Firebase Analytics Service
/// Tracks:
/// 1. Screen Visits & Pathways (Which screen user comes to and goes to next)
/// 2. Screen Time Spent (Engagement duration per screen)
/// 3. Ad Impressions & Views per screen & ad unit
/// 4. Ad Dismissals, Ignores, and Clicks
/// 5. App Exits/Kills during active ads (Ad abandonment/frustration)
/// 6. User Return Frequency, Sessions, and Retention Tiers
class AnalyticsService extends GetxService {
  AnalyticsService._internal();
  static final AnalyticsService instance = AnalyticsService._internal();
  static AnalyticsService get to => Get.find<AnalyticsService>();

  late FirebaseAnalytics _analytics;
  FirebaseAnalytics get analytics => _analytics;

  // Active Screen Tracking
  String _currentScreen = 'splash_screen';
  String get currentScreen => _currentScreen;

  DateTime? _screenStartTime;
  DateTime? get screenStartTime => _screenStartTime;

  // Route Observer instance
  static final AnalyticsRouteObserver routeObserver = AnalyticsRouteObserver();

  // Initialization flag
  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  /// Initialize Firebase Analytics & User Retention Tracking
  Future<void> init() async {
    if (_isInitialized) return;

    try {
      _analytics = FirebaseAnalytics.instance;

      // Enable Analytics collection
      await _analytics.setAnalyticsCollectionEnabled(true);

      _isInitialized = true;
      if (!Get.isRegistered<AnalyticsService>()) {
        Get.put<AnalyticsService>(this);
      }

      unawaited(_reportInstallSource());

      // 1. Process User Retention & Return Session
      await _trackUserSession();

      // 2. Check if the app was closed/killed while an ad was showing in the previous session
      await _checkAndReportAbandonedAd();

      AdLogger.logInfo("Firebase Analytics initialized successfully.");
    } catch (e) {
      debugPrint('[ANALYTICS] Initialization failed: $e');
    }
  }

  /// Lets Firebase reports compare paid with organic users.
  Future<void> _reportInstallSource() async {
    try {
      final source = await InstallSource.load();
      if (source.isEmpty) return;
      await _analytics.setUserProperty(name: 'install_source', value: source);
    } catch (e) {
      debugPrint('[ANALYTICS] Error reporting install source: $e');
    }
  }

  /// Track User Session, Launch Count, and Return Frequency
  Future<void> _trackUserSession() async {
    try {
      final now = DateTime.now();
      final nowMillis = now.millisecondsSinceEpoch;

      final firstLaunch = LocalData.getFirstLaunchTimestamp;
      final lastSession = LocalData.getLastSessionTimestamp;
      final launchCount = LocalData.getAppLaunchCount;

      int daysSinceFirstLaunch = 0;
      if (firstLaunch == 0) {
        await LocalData.setFirstLaunchTimestamp(nowMillis);
      } else {
        daysSinceFirstLaunch =
            now.difference(DateTime.fromMillisecondsSinceEpoch(firstLaunch)).inDays;
      }

      int hoursSinceLastSession = 0;
      String returnCategory = 'new_user';
      if (lastSession > 0) {
        final lastDate = DateTime.fromMillisecondsSinceEpoch(lastSession);
        hoursSinceLastSession = now.difference(lastDate).inHours;
        final minutesSinceLast = now.difference(lastDate).inMinutes;

        if (launchCount <= 1) {
          returnCategory = 'new_user';
        } else if (minutesSinceLast < 60) {
          returnCategory = 'immediate_return';
        } else if (hoursSinceLastSession < 24) {
          returnCategory = 'same_day_return';
        } else if (hoursSinceLastSession < 168) {
          returnCategory = 'weekly_return';
        } else {
          returnCategory = 'dormant_return';
        }
      }

      await LocalData.setLastSessionTimestamp(nowMillis);

      // The same groups that decide how many ads a user sees.
      final int userTier = InterstitialAdManager.instance.userTier;

      // Set Firebase User Properties for audience segmentation
      await _analytics.setUserProperty(name: 'user_tier', value: 'tier_$userTier');
      await _analytics.setUserProperty(
          name: 'total_launches', value: launchCount.toString());
      await _analytics.setUserProperty(
          name: 'days_since_install', value: daysSinceFirstLaunch.toString());
      await _analytics.setUserProperty(name: 'return_status', value: returnCategory);

      // Log App Return / Launch Event
      await _analytics.logEvent(
        name: 'user_session_open',
        parameters: {
          'launch_count': launchCount,
          'user_tier': userTier,
          'is_return_user': launchCount > 1 ? 1 : 0,
          'days_since_first_launch': daysSinceFirstLaunch,
          'hours_since_last_session': hoursSinceLastSession,
          'return_category': returnCategory,
        },
      );

      AdLogger.logInfo(
        "📊 [ANALYTICS] [USER SESSION] Launch #$launchCount | Tier: $userTier | Category: $returnCategory | Install Days: $daysSinceFirstLaunch",
      );
    } catch (e) {
      debugPrint('[ANALYTICS] Error tracking user session: $e');
    }
  }

  /// Check if an ad was active when app was closed/killed in previous run
  Future<void> _checkAndReportAbandonedAd() async {
    try {
      if (LocalData.getIsActiveAdShowing) {
        final adType = LocalData.getActiveAdType;
        final screenName = LocalData.getActiveAdScreen;
        final unitId = LocalData.getActiveAdUnitId;
        final startTime = LocalData.getActiveAdStartTime;

        int viewSeconds = 0;
        if (startTime > 0) {
          viewSeconds = ((DateTime.now().millisecondsSinceEpoch - startTime) / 1000).round();
        }

        AdLogger.logWarning(
          "ANALYTICS",
          "⚠️ App was CLOSED/KILLED while showing $adType on screen [$screenName]! Logging abandonment.",
        );

        await logAdAppExit(
          adType: adType.isNotEmpty ? adType : 'interstitial',
          screenName: screenName.isNotEmpty ? screenName : 'unknown_screen',
          unitId: unitId,
          viewDurationSeconds: viewSeconds,
          exitReason: 'app_killed_or_swiped_during_ad',
        );

        // Reset the flag
        await LocalData.markAdDismissed();
      }
    } catch (e) {
      debugPrint('[ANALYTICS] Error checking abandoned ad: $e');
    }
  }

  // ==========================================
  // SCREEN VIEW & TIME SPENT TRACKING
  // ==========================================

  /// Internal handler when entering a new screen
  Future<void> onScreenEntered(String screenName, {String? previousScreen}) async {
    final prev = previousScreen ?? _currentScreen;
    _currentScreen = screenName;
    _screenStartTime = DateTime.now();

    try {
      // 1. Firebase standard Screen View
      await _analytics.logScreenView(
        screenName: screenName,
        screenClass: screenName,
      );

      // 2. Custom Screen View Event with previous screen source
      await _analytics.logEvent(
        name: 'custom_screen_view',
        parameters: {
          'screen_name': screenName,
          'previous_screen': prev,
          'launch_count': LocalData.getAppLaunchCount,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      AdLogger.logInfo(
        "📍 [ANALYTICS] Screen View: [$screenName] (From: [$prev])",
      );
    } catch (e) {
      debugPrint('[ANALYTICS] Error onScreenEntered: $e');
    }
  }

  /// Internal handler when leaving a screen (to calculate time spent)
  Future<void> onScreenExited({
    required String screenName,
    required String exitAction,
    String? nextScreen,
  }) async {
    if (_screenStartTime == null) return;

    final now = DateTime.now();
    final duration = now.difference(_screenStartTime!);
    final seconds = duration.inSeconds;
    final ms = duration.inMilliseconds;

    // Reset start time
    _screenStartTime = null;

    // Only log if spent at least 500ms on screen to avoid instant redirect noise
    if (ms < 500) return;

    try {
      await _analytics.logEvent(
        name: 'screen_time_spent',
        parameters: {
          'screen_name': screenName,
          'duration_seconds': seconds,
          'duration_ms': ms,
          'exit_action': exitAction,
          'next_screen': nextScreen ?? 'none',
        },
      );

      AdLogger.logInfo(
        "⏱️ [ANALYTICS] Screen Dwell Time: [$screenName] spent ${seconds}s ($ms ms) -> Exit: $exitAction",
      );
    } catch (e) {
      debugPrint('[ANALYTICS] Error logging screen_time_spent: $e');
    }
  }

  /// Log route transition pathways (From Screen A -> Screen B)
  Future<void> logScreenTransition({
    required String fromScreen,
    required String toScreen,
    required String action, // push, pop, replace
  }) async {
    try {
      await _analytics.logEvent(
        name: 'screen_transition',
        parameters: {
          'from_screen': fromScreen,
          'to_screen': toScreen,
          'action': action,
        },
      );
    } catch (e) {
      debugPrint('[ANALYTICS] Error logScreenTransition: $e');
    }
  }

  // ==========================================
  // AD ANALYTICS TRACKING
  // ==========================================

  /// Log when an ad impression is recorded (User sees the ad)
  Future<void> logAdImpression({
    required String adType, // 'banner', 'native', 'interstitial', 'app_open', 'rewarded'
    required String unitId,
    String? screenName,
    Map<String, Object>? extra,
  }) async {
    final screen = screenName ?? _currentScreen;
    try {
      final params = <String, Object>{
        'ad_type': adType,
        'ad_unit_id': unitId,
        'screen_name': screen,
        'launch_count': LocalData.getAppLaunchCount,
        'timestamp': DateTime.now().toIso8601String(),
      };
      if (extra != null) {
        params.addAll(extra);
      }

      await _analytics.logEvent(
        name: 'ad_impression_custom',
        parameters: params,
      );

      AdLogger.logInfo(
        "👁️ [ANALYTICS] [AD IMPRESSION] Format: $adType | Screen: [$screen] | Unit: $unitId",
      );
    } catch (e) {
      debugPrint('[ANALYTICS] Error logAdImpression: $e');
    }
  }

  /// Records what AdMob estimates an ad view earned, by screen and format.
  ///
  /// The event has its own name: Firebase already counts `ad_impression` revenue
  /// itself once AdMob is linked, and must not count it twice.
  OnPaidEventCallback paidEventLogger({
    required String adType,
    String? screenName,
  }) {
    final screen = screenName ?? _currentScreen;
    return (ad, valueMicros, precision, currencyCode) async {
      try {
        await _analytics.logEvent(
          name: 'ad_paid_custom',
          parameters: {
            'ad_type': adType,
            'ad_unit_id': ad.adUnitId,
            'screen_name': screen,
            'ad_value': valueMicros / 1000000,
            'ad_currency': currencyCode,
            'precision': precision.name,
            'user_tier': InterstitialAdManager.instance.userTier,
          },
        );
      } catch (e) {
        debugPrint('[ANALYTICS] Error logging ad revenue: $e');
      }
    };
  }

  /// Log when user clicks on an ad
  Future<void> logAdClicked({
    required String adType,
    required String unitId,
    String? screenName,
  }) async {
    final screen = screenName ?? _currentScreen;
    try {
      await _analytics.logEvent(
        name: 'ad_click_custom',
        parameters: {
          'ad_type': adType,
          'ad_unit_id': unitId,
          'screen_name': screen,
          'launch_count': LocalData.getAppLaunchCount,
        },
      );

      AdLogger.logInfo(
        "👆 [ANALYTICS] [AD CLICKED] Format: $adType | Screen: [$screen] | Unit: $unitId",
      );
    } catch (e) {
      debugPrint('[ANALYTICS] Error logAdClicked: $e');
    }
  }

  /// Log when user dismisses / closes an ad (or ignores it)
  Future<void> logAdDismissed({
    required String adType,
    required String unitId,
    String? screenName,
    Duration? viewDuration,
    bool wasClicked = false,
  }) async {
    final screen = screenName ?? _currentScreen;
    final viewSeconds = viewDuration?.inSeconds ?? 0;
    // If dismissed in under 2 seconds, classify as quick ignore/dismiss
    final isQuickDismiss = viewSeconds < 2;

    try {
      await _analytics.logEvent(
        name: 'ad_dismissed_custom',
        parameters: {
          'ad_type': adType,
          'ad_unit_id': unitId,
          'screen_name': screen,
          'view_duration_seconds': viewSeconds,
          'was_clicked': wasClicked ? 1 : 0,
          'quick_dismiss': isQuickDismiss ? 1 : 0,
        },
      );

      AdLogger.logInfo(
        "🚪 [ANALYTICS] [AD DISMISSED] Format: $adType | Screen: [$screen] | Viewed: ${viewSeconds}s | Clicked: $wasClicked",
      );
    } catch (e) {
      debugPrint('[ANALYTICS] Error logAdDismissed: $e');
    }
  }

  /// Log when an ad fails to load or show
  Future<void> logAdFailed({
    required String adType,
    required String unitId,
    String? screenName,
    required dynamic error,
  }) async {
    final screen = screenName ?? _currentScreen;
    try {
      await _analytics.logEvent(
        name: 'ad_failed_custom',
        parameters: {
          'ad_type': adType,
          'ad_unit_id': unitId,
          'screen_name': screen,
          'error': error.toString(),
        },
      );
    } catch (e) {
      debugPrint('[ANALYTICS] Error logAdFailed: $e');
    }
  }

  /// Log when app is exited or closed WHILE an ad was showing (User quit because of ad)
  Future<void> logAdAppExit({
    required String adType,
    required String screenName,
    required String unitId,
    required int viewDurationSeconds,
    String exitReason = 'app_backgrounded_or_closed_during_ad',
  }) async {
    try {
      await _analytics.logEvent(
        name: 'app_exit_during_ad',
        parameters: {
          'ad_type': adType,
          'screen_name': screenName,
          'ad_unit_id': unitId,
          'ad_view_seconds_before_exit': viewDurationSeconds,
          'exit_reason': exitReason,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );

      AdLogger.logWarning(
        "ANALYTICS",
        "🚨 [AD APP EXIT] User left app while ad [$adType] was displayed on [$screenName] after ${viewDurationSeconds}s!",
      );
    } catch (e) {
      debugPrint('[ANALYTICS] Error logAdAppExit: $e');
    }
  }

  /// Log user earned rewarded video ad reward
  Future<void> logRewardEarned({
    required String rewardType,
    required int amount,
    String? screenName,
  }) async {
    final screen = screenName ?? _currentScreen;
    try {
      await _analytics.logEvent(
        name: 'ad_reward_earned',
        parameters: {
          'reward_type': rewardType,
          'amount': amount,
          'screen_name': screen,
        },
      );
    } catch (e) {
      debugPrint('[ANALYTICS] Error logRewardEarned: $e');
    }
  }

  @visibleForTesting
  static void Function(String name)? onEventForTesting;

  /// Log generic custom analytics event safely
  Future<void> logCustomEvent({
    required String name,
    Map<String, Object>? parameters,
  }) async {
    onEventForTesting?.call(name);
    if (!_isInitialized) return;
    try {
      await _analytics.logEvent(name: name, parameters: parameters);
    } catch (e) {
      debugPrint('[ANALYTICS] Error logging $name: $e');
    }
  }

  /// Log force update dialog presentation
  Future<void> logForceUpdateShown({
    required String currentVersion,
    required String minVersion,
    required String latestVersion,
    required bool isMandatory,
  }) async {
    await logCustomEvent(
      name: 'force_update_dialog_shown',
      parameters: {
        'current_version': currentVersion,
        'min_version': minVersion,
        'latest_version': latestVersion,
        'is_mandatory': isMandatory ? 'true' : 'false',
      },
    );
  }

  /// Log when user taps "Update Now"
  Future<void> logForceUpdateClicked({
    required String currentVersion,
    required String latestVersion,
    required bool isMandatory,
    required String storeUrl,
  }) async {
    await logCustomEvent(
      name: 'force_update_button_clicked',
      parameters: {
        'current_version': currentVersion,
        'latest_version': latestVersion,
        'is_mandatory': isMandatory ? 'true' : 'false',
        'store_url': storeUrl,
      },
    );
  }

  /// Log when user taps "Maybe Later" on flexible update
  Future<void> logForceUpdateDismissed({
    required String currentVersion,
    required String latestVersion,
  }) async {
    await logCustomEvent(
      name: 'force_update_dismissed_later',
      parameters: {
        'current_version': currentVersion,
        'latest_version': latestVersion,
      },
    );
  }

  // ==========================================
  // SCREEN NAME NORMALIZATION HELPER
  // ==========================================

  /// Normalize raw Flutter route name into standard snake_case screen identifier
  static String normalizeScreenName(String? rawRouteName) {
    if (rawRouteName == null || rawRouteName.isEmpty) return 'unknown_screen';
    if (rawRouteName == '/') return 'splash_screen';

    String cleaned = rawRouteName.startsWith('/') ? rawRouteName.substring(1) : rawRouteName;

    switch (cleaned) {
      case 'SplashScreen':
        return 'splash_screen';
      case 'LoadingScreen':
        return 'loading_screen';
      case 'OnboardingScreen':
        return 'onboarding_screen';
      case 'OnboardingScreen2':
        return 'onboarding_screen_2';
      case 'OnboardingScreen3':
        return 'onboarding_screen_3';
      case 'OnboardingScreen4':
        return 'onboarding_screen_4';
      case 'StartScreen':
        return 'start_screen';
      case 'HomeScreen':
      case 'Home_Screen':
        return 'home_screen';
      case 'MasterPassword':
        return 'master_password_screen';
      case 'SettingScreen':
        return 'setting_screen';
      case 'ThemeScreen':
        return 'theme_screen';
      case 'LanguageScreen':
        return 'language_screen';
      case 'FieldScreen':
        return 'field_screen';
      case 'InformationScreen':
        return 'information_screen';
      case 'Infoaddvalue':
        return 'info_add_value_screen';
      case 'ChangeCodeLockScreen':
        return 'change_codelock_screen';
      case 'DescriptionScreen':
        return 'description_screen';
      case 'DisclaimerScreen':
        return 'disclaimer_screen';
      case 'restoreScreen':
        return 'restore_screen';
      case 'EditFieldScreen':
        return 'edit_field_screen';
      default:
        // Convert PascalCase / CamelCase to snake_case
        return cleaned
            .replaceAllMapped(RegExp(r'([A-Z])'), (m) => '_${m[1]!.toLowerCase()}')
            .replaceAll('__', '_')
            .replaceAll(RegExp(r'^_'), '')
            .toLowerCase();
    }
  }
}

/// Custom Route Observer for Automatic Screen View & Dwell Time Measurement
class AnalyticsRouteObserver extends NavigatorObserver {
  String? _lastScreen;

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPush(route, previousRoute);
    _handleTransition(
      fromRoute: previousRoute,
      toRoute: route,
      action: 'push',
    );
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    super.didPop(route, previousRoute);
    _handleTransition(
      fromRoute: route,
      toRoute: previousRoute,
      action: 'pop',
    );
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    super.didReplace(newRoute: newRoute, oldRoute: oldRoute);
    _handleTransition(
      fromRoute: oldRoute,
      toRoute: newRoute,
      action: 'replace',
    );
  }

  void _handleTransition({
    required Route<dynamic>? fromRoute,
    required Route<dynamic>? toRoute,
    required String action,
  }) {
    // Only track PageRoutes with route names to ignore transient dialogs/menus
    final toName = toRoute?.settings.name;
    final fromName = fromRoute?.settings.name;

    if (toName == null && fromName == null) return;

    final toScreen = toName != null ? AnalyticsService.normalizeScreenName(toName) : null;
    final fromScreen = fromName != null ? AnalyticsService.normalizeScreenName(fromName) : _lastScreen;

    // 1. If exiting a screen, measure dwell time spent on that screen
    if (fromScreen != null && fromScreen.isNotEmpty) {
      AnalyticsService.instance.onScreenExited(
        screenName: fromScreen,
        exitAction: '${action}_to_${toScreen ?? "previous"}',
        nextScreen: toScreen,
      );
    }

    // 2. If entering a new screen, log transition and screen view
    if (toScreen != null && toScreen.isNotEmpty) {
      if (fromScreen != null && fromScreen.isNotEmpty) {
        AnalyticsService.instance.logScreenTransition(
          fromScreen: fromScreen,
          toScreen: toScreen,
          action: action,
        );
      }

      AnalyticsService.instance.onScreenEntered(
        toScreen,
        previousScreen: fromScreen,
      );

      _lastScreen = toScreen;
    }
  }
}
