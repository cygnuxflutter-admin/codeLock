import 'package:code_lock/app/core/values/app_urls.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/config/network_log.dart';
import 'dart:convert';
import 'dart:io';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'package:code_lock/app/data/services/ads/ad_click_guard.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';
import 'package:code_lock/app/data/services/ads/ad_placement_policy.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/config/config_server.dart';
import 'package:code_lock/app/data/services/ads/install_source.dart';

class RemoteConfigService {
  RemoteConfigService._internal();
  static final RemoteConfigService instance = RemoteConfigService._internal();

  FirebaseRemoteConfig? _mockRemoteConfig;
  @visibleForTesting
  set mockRemoteConfig(FirebaseRemoteConfig? mock) => _mockRemoteConfig = mock;

  FirebaseRemoteConfig get _remoteConfig => _mockRemoteConfig ?? FirebaseRemoteConfig.instance;

  // Keys
  static const String keyIsAdsEnabledAndroid = 'is_ads_enabled_android';
  static const String keyIsAdsEnabledIOS = 'is_ads_enabled_ios';
  static const String keyIsBannerEnabled = 'is_banner_enabled';
  static const String keyIsNativeEnabled = 'is_native_enabled';
  static const String keyIsInterstitialEnabled = 'is_interstitial_enabled';
  static const String keyIsAppOpenEnabled = 'is_app_open_enabled';
  static const String keyIsRewardedEnabled = 'is_rewarded_enabled';

  static const String keyNativeAdInterval = 'native_ad_interval';
  static const String keyNativeFirstAfter = 'native_first_after';
  static const String keySplashTimeoutSec = 'splash_timeout_seconds';
  static const String keyForegroundAppOpen = 'foreground_app_open';
  static const String keySplashScreenAdsManage = 'splash_screen_ads_manage';

  /// Ad rules by days since the first launch. The older keys that counted
  /// launches (interstitial_clicks_*, interstitial_daily_cap) belong to earlier
  /// versions of the app, so these have names of their own.
  static const String keyNewUserDays = 'ad_new_user_days';
  static const String keyLearningUserDays = 'ad_learning_user_days';
  static const String keyInterBreaks = 'interstitial_breaks';
  static const String keyInterCapNew = 'interstitial_daily_cap_new';
  static const String keyInterCapLearning = 'interstitial_daily_cap_learning';
  static const String keyInterCapRegular = 'interstitial_daily_cap_regular';
  static const String keyAppOpenCapNew = 'app_open_daily_cap_new';

  static const String keyInterMinIntervalSec = 'interstitial_min_interval_seconds';
  static const String keyAppOpenMinIntervalMin = 'app_open_min_interval_minutes';

  /// When true, the app refuses to open without internet or with an ad blocker.
  /// Off by default: a vault has to open offline.
  static const String keyAdBlockerCheck = 'is_ad_blocker_check_enabled';
  static const String keyRequireInternetAndAds = 'require_internet_and_ads';

  static const String keyBannerGateTier1 = 'banner_touch_gate_tier1';
  static const String keyBannerGateTier2 = 'banner_touch_gate_tier2';
  static const String keyBannerGateTier3 = 'banner_touch_gate_tier3';

  static const String keyAndroidBannerId = 'android_banner_id';
  static const String keyIOSBannerId = 'ios_banner_id';
  static const String keyAndroidInterstitialId = 'android_interstitial_id';
  static const String keyIOSInterstitialId = 'ios_interstitial_id';
  static const String keyAndroidAppOpenId = 'android_app_open_id';
  static const String keyIOSAppOpenId = 'ios_app_open_id';
  static const String keyAndroidNativeId = 'android_native_id';
  static const String keyIOSNativeId = 'ios_native_id';
  static const String keyAndroidRewardedId = 'android_rewarded_id';
  static const String keyIOSRewardedId = 'ios_rewarded_id';

  static const String keyScreenAdsConfig = 'screen_ads_config';

  /// Values that replace the normal ones for users from a paid campaign, such
  /// as `{"interstitial_daily_cap_regular": 4, "screens": {...}}`. Whatever is
  /// not in it stays as for everybody else.
  static const String keyPaidOverrides = 'paid_overrides';

  /// The only settings [keyPaidOverrides] can change, next to `screens`.
  static const Set<String> _paidKeys = {
    keyIsAdsEnabledAndroid,
    keyIsAdsEnabledIOS,
    keyIsBannerEnabled,
    keyIsNativeEnabled,
    keyIsInterstitialEnabled,
    keyIsAppOpenEnabled,
    keyIsRewardedEnabled,
    keyNativeAdInterval,
    keyNativeFirstAfter,
    keySplashTimeoutSec,
    keySplashScreenAdsManage,
    keyForegroundAppOpen,
    keyNewUserDays,
    keyLearningUserDays,
    keyInterBreaks,
    keyInterCapNew,
    keyInterCapLearning,
    keyInterCapRegular,
    keyAppOpenCapNew,
    keyInterMinIntervalSec,
    keyAppOpenMinIntervalMin,
    keyBannerGateTier1,
    keyBannerGateTier2,
    keyBannerGateTier3,
    keyAndroidBannerId,
    keyIOSBannerId,
    keyAndroidInterstitialId,
    keyIOSInterstitialId,
    keyAndroidAppOpenId,
    keyIOSAppOpenId,
    keyAndroidNativeId,
    keyIOSNativeId,
    keyAndroidRewardedId,
    keyIOSRewardedId,
  };

  // Force Update Keys
  static const String keyForceUpdateConfig = 'force_update_config';
  static const String keyMinRequiredVersion = 'min_required_version';
  static const String keyLatestVersion = 'latest_version';
  static const String keyIsForceUpdate = 'is_force_update';
  static const String keyUpdateTitle = 'update_title';
  static const String keyUpdateMessage = 'update_message';
  static const String keyUpdateReleaseNotes = 'update_release_notes';
  static const String keyUpdateUrlAndroid = 'update_url_android';
  static const String keyUpdateUrlIos = 'update_url_ios';

  // Force Update Defaults
  static const String defaultAndroidStoreUrl = AppUrls.playStore;
  static const String defaultIosStoreUrl = '';
  static const String defaultMinVersion = '1.0.0';
  static const String defaultLatestVersion = '1.0.0';
  static const String defaultUpdateTitle = 'Update Available';
  static const String defaultUpdateMessage =
      'A new version of Code Lock is available with enhanced vault security and performance optimizations. Please update your app.';
  static const List<String> defaultReleaseNotes = [
    'Critical security patches and encryption upgrades',
    'Improved biometric and PIN authentication',
    'Bug fixes and performance improvements',
  ];

  static final Map<String, dynamic> defaultForceUpdateConfig = {
    "min_required_version": defaultMinVersion,
    "latest_version": defaultLatestVersion,
    "is_force_update": false,
    "update_title": defaultUpdateTitle,
    "update_message": defaultUpdateMessage,
    "release_notes": defaultReleaseNotes,
    "play_store_url": defaultAndroidStoreUrl,
    "app_store_url": defaultIosStoreUrl,
  };

  /// Placements that are on by default. Sensitive screens are not listed because
  /// [AdPlacementPolicy] blocks them whatever Remote Config says.
  static final Map<String, dynamic> defaultScreenAdsConfig = {
    "screens": {
      "splash_screen": {
        "app_open": {"show": true, "timeout_seconds": 4}
      },
      "home_screen": {
        "native": {"show": true},
        "banner": {"show": false}
      },
      "information_screen": {
        "native": {"show": true, "interval_count": 6},
        "interstitial": {"show": true},
        "banner": {"show": false}
      },
      "setting_screen": {
        "native": {"show": true}
      },
      "theme_screen": {
        "banner": {"show": true},
        "interstitial": {"show": false},
        "rewarded": {"show": true}
      },
      "language_screen": {
        "native": {"show": true}
      },
      "disclaimer_screen": {
        "native": {"show": true}
      }
    }
  };

  Map<String, dynamic> _normalScreens = {};

  /// [_normalScreens] with the `screens` of [keyPaidOverrides] laid over them.
  Map<String, dynamic> _paidScreens = {};
  Map<String, String> _paidValues = {};

  Map<String, dynamic> get _screenAdsConfig =>
      InstallSource.isPaid ? _paidScreens : _normalScreens;
  Map<String, dynamic> get screenAdsConfig => _screenAdsConfig;

  // Standard Google AdMob Test IDs (Zero breakages if live IDs not yet deployed)
  static const String testAndroidBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String testIOSBanner = 'ca-app-pub-3940256099942544/2934735716';
  static const String testAndroidInterstitial = 'ca-app-pub-3940256099942544/1033173712';
  static const String testIOSInterstitial = 'ca-app-pub-3940256099942544/4411468910';
  static const String testAndroidAppOpen = 'ca-app-pub-3940256099942544/9257395921';
  static const String testIOSAppOpen = 'ca-app-pub-3940256099942544/5662645252';
  static const String testAndroidNative = 'ca-app-pub-3940256099942544/2247696110';
  static const String testIOSNative = 'ca-app-pub-3940256099942544/3986624511';
  static const String testAndroidRewarded = 'ca-app-pub-3940256099942544/5224354917';
  static const String testIOSRewarded = 'ca-app-pub-3940256099942544/1712485313';

  bool _isInitialized = false;
  bool get isInitialized => _isInitialized;

  Future<void>? _loading;

  /// The start screen and the ads both ask for this; it runs once for both.
  Future<void> init() =>
      _loading ??= _load().whenComplete(() => _loading = null);

  /// How long Firebase may hold up the start. Without a working network its own
  /// time limit is not kept: it took 50 seconds on a phone. The values that were
  /// fetched last are used then, and a late answer counts for the next start.
  static const Duration _firebaseLimit = Duration(seconds: 5);

  Future<void> _load() async {
    final bool useTestDefaults = !AdUnitValidator.isReleaseBuild;
    // Both are asked at once, so that Firebase does not delay the server.
    final fromServer = ConfigServer.fetch();
    try {
      await _remoteConfig.setDefaults({
        keyIsAdsEnabledAndroid: true,
        keyIsAdsEnabledIOS: true,
        keyIsBannerEnabled: true,
        keyIsNativeEnabled: true,
        keyIsInterstitialEnabled: true,
        keyIsAppOpenEnabled: true,
        keyIsRewardedEnabled: true,
        keyNativeAdInterval: 2,
        keyNativeFirstAfter: 2,
        keySplashTimeoutSec: 4,
        keySplashScreenAdsManage: 1,
        keyForegroundAppOpen: jsonEncode({
          "enabled": true,
          "app_open_ad": useTestDefaults ? testAndroidAppOpen : '',
          "cooldown_seconds": 5,
          "suppress_on_ad_click": true,
          "suppress_on_intent": true
        }),
        keyNewUserDays: 2,
        keyLearningUserDays: 7,
        keyInterBreaks: 2,
        keyInterCapNew: 0,
        keyInterCapLearning: 2,
        keyInterCapRegular: 3,
        keyAppOpenCapNew: 1,
        keyInterMinIntervalSec: 180,
        keyAppOpenMinIntervalMin: 120,
        keyAdBlockerCheck: false,
        keyRequireInternetAndAds: false,
        keyPaidOverrides: '{}',
        keyBannerGateTier1: 1,
        keyBannerGateTier2: 1,
        keyBannerGateTier3: 1,
        keyAndroidBannerId: useTestDefaults ? testAndroidBanner : '',
        keyIOSBannerId: useTestDefaults ? testIOSBanner : '',
        keyAndroidInterstitialId: useTestDefaults ? testAndroidInterstitial : '',
        keyIOSInterstitialId: useTestDefaults ? testIOSInterstitial : '',
        keyAndroidAppOpenId: useTestDefaults ? testAndroidAppOpen : '',
        keyIOSAppOpenId: useTestDefaults ? testIOSAppOpen : '',
        keyAndroidNativeId: useTestDefaults ? testAndroidNative : '',
        keyIOSNativeId: useTestDefaults ? testIOSNative : '',
        keyAndroidRewardedId: useTestDefaults ? testAndroidRewarded : '',
        keyIOSRewardedId: useTestDefaults ? testIOSRewarded : '',
        keyScreenAdsConfig: jsonEncode(defaultScreenAdsConfig),
        keyForceUpdateConfig: jsonEncode(defaultForceUpdateConfig),
        keyMinRequiredVersion: defaultMinVersion,
        keyLatestVersion: defaultLatestVersion,
        keyIsForceUpdate: false,
        keyUpdateTitle: defaultUpdateTitle,
        keyUpdateMessage: defaultUpdateMessage,
        keyUpdateReleaseNotes: defaultReleaseNotes.join('\n'),
        keyUpdateUrlAndroid: defaultAndroidStoreUrl,
        keyUpdateUrlIos: defaultIosStoreUrl,
      });

      await _remoteConfig.setConfigSettings(RemoteConfigSettings(
        fetchTimeout: const Duration(seconds: 10),
        minimumFetchInterval: kDebugMode ? Duration.zero : const Duration(hours: 1),
      ));

      NetworkLog.record(NetworkUse.appSettings);
      await _remoteConfig.fetchAndActivate().timeout(_firebaseLimit);
      debugPrint('[RemoteConfigService] Initialized & activated successfully.');
    } catch (e) {
      debugPrint('[RemoteConfigService] Fetch warning (using defaults): $e');
    }
    _serverParams = await fromServer ?? ConfigServer.saved;
    _parseFallbackJsonConfig();
    _parseScreenAdsConfig();
    _parseForceUpdateConfig();
    _isInitialized = true; // Also when only the defaults are there
    _logReleaseAdConfigSummary();
  }

  void _logReleaseAdConfigSummary() {
    if (!AdUnitValidator.isReleaseBuild) return;
    AdLogger.logInfo(
      "Release live-ad validation active (test ads strictly blocked): "
      "Banner=${bannerAdUnitId.isNotEmpty ? 'LIVE' : 'DISABLED'}, "
      "Interstitial=${interstitialAdUnitId.isNotEmpty ? 'LIVE' : 'DISABLED'}, "
      "AppOpen=${appOpenAdUnitId.isNotEmpty ? 'LIVE' : 'DISABLED'}, "
      "Native=${nativeAdUnitId.isNotEmpty ? 'LIVE' : 'DISABLED'}, "
      "Rewarded=${rewardedAdUnitId.isNotEmpty ? 'LIVE' : 'DISABLED'}",
    );
  }

  /// Settings from the admin panel. They win over everything in Firebase, which
  /// only fills in what they do not have.
  Map<String, dynamic> _serverParams = {};

  Map<String, dynamic> _fallbackJsonParams = {};

  void _parseFallbackJsonConfig() {
    try {
      String raw = _remoteConfig.getString('code_lock_config').trim();
      if (raw.isEmpty) {
        try {
          final all = _remoteConfig.getAll();
          for (final entry in all.entries) {
            if (entry.key == keyPaidOverrides) continue;
            final val = entry.value.asString().trim();
            if (val.startsWith('{') && val.contains('is_ads_enabled_android')) {
              raw = val;
              debugPrint('[RemoteConfigService] Found JSON config under key: ${entry.key}');
              break;
            }
          }
        } catch (_) {}
      }
      if (raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          if (decoded['parameters'] is Map<String, dynamic>) {
            _fallbackJsonParams = Map<String, dynamic>.from(decoded['parameters']);
          } else {
            _fallbackJsonParams = decoded;
          }
          debugPrint('[RemoteConfigService] Successfully parsed fallback config: ${_fallbackJsonParams.keys.toList()}');
        }
      }
    } catch (e) {
      debugPrint('[RemoteConfigService] Error parsing code_lock_config JSON: $e');
    }
    _fallbackJsonParams = {..._fallbackJsonParams, ..._serverParams};
  }

  @visibleForTesting
  void setFallbackJsonForTesting(String jsonStr) {
    try {
      final decoded = jsonDecode(jsonStr);
      if (decoded is Map<String, dynamic>) {
        if (decoded['parameters'] is Map<String, dynamic>) {
          _fallbackJsonParams = Map<String, dynamic>.from(decoded['parameters']);
        } else {
          _fallbackJsonParams = decoded;
        }
      }
    } catch (_) {}
    _parseScreenAdsConfig();
    _parseForceUpdateConfig();
  }

  @visibleForTesting
  void clearFallbackForTesting() {
    _serverParams = {};
    _fallbackJsonParams = {};
    _parseScreenAdsConfig();
    _forceUpdateConfig.clear();
  }

  Map<String, dynamic> _forceUpdateConfig = {};
  Map<String, dynamic> get forceUpdateConfig => _forceUpdateConfig;

  void _parseForceUpdateConfig() {
    _forceUpdateConfig.clear();
    try {
      String raw = (_getFallbackValue(keyForceUpdateConfig) ?? '').trim();
      if (raw.isEmpty) {
        try {
          raw = _remoteConfig.getString(keyForceUpdateConfig).trim();
        } catch (_) {}
      }
      if (raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          _forceUpdateConfig = Map<String, dynamic>.from(decoded);
          return;
        }
      }
    } catch (e) {
      debugPrint('[RemoteConfigService] Error parsing force_update_config JSON: $e');
    }
  }

  String _getStringConfig(String key, {String defaultValue = ''}) {
    final fb = _getFallbackValue(key);
    if (fb != null && fb.isNotEmpty) {
      return fb;
    }
    try {
      final val = _remoteConfig.getString(key);
      if (val.isNotEmpty) return val;
    } catch (_) {}
    return defaultValue;
  }

  String? _getFallbackValue(String key) =>
      _paidValue(key) ?? _getNormalFallbackValue(key);

  String? _paidValue(String key) =>
      InstallSource.isPaid ? _paidValues[key] : null;

  String? _getNormalFallbackValue(String key) {
    if (_fallbackJsonParams.containsKey(key)) {
      final item = _fallbackJsonParams[key];
      if (item is Map<String, dynamic> && item['defaultValue'] != null) {
        final dv = item['defaultValue'];
        if (dv is Map<String, dynamic> && dv['value'] != null) {
          final v = dv['value'];
          return v is String ? v : jsonEncode(v);
        }
      } else if (item != null) {
        return item is String ? item : jsonEncode(item);
      }
    }
    return null;
  }

  bool _getBoolConfig(String key, {bool defaultValue = true}) {
    final fb = _getFallbackValue(key);
    if (fb != null) {
      return fb.trim().toLowerCase() == 'true';
    }
    try {
      return _remoteConfig.getBool(key);
    } catch (_) {
      return defaultValue;
    }
  }

  void _parseScreenAdsConfig() {
    _parseNormalScreens();
    _parsePaidOverrides();
  }

  void _parsePaidOverrides() {
    _paidValues = {};
    _paidScreens = _normalScreens;
    try {
      final raw = _getStringConfig(keyPaidOverrides).trim();
      if (raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      for (final entry in decoded.entries) {
        final value = entry.value;
        if (entry.key == 'screens') {
          if (value is Map<String, dynamic>) {
            _paidScreens = _mergeMaps(_normalScreens, value);
          }
        } else if (!_paidKeys.contains(entry.key)) {
          debugPrint('[RemoteConfigService] paid_overrides cannot change '
              '"${entry.key}"');
        } else if (value != null) {
          _paidValues[entry.key] = value is String ? value : jsonEncode(value);
        }
      }
    } catch (e) {
      debugPrint('[RemoteConfigService] Error parsing paid_overrides JSON: $e');
    }
  }

  static Map<String, dynamic> _mergeMaps(
      Map<String, dynamic> base, Map<String, dynamic> changes) {
    final merged = Map<String, dynamic>.from(base);
    for (final entry in changes.entries) {
      final old = merged[entry.key];
      final value = entry.value;
      merged[entry.key] = old is Map<String, dynamic> &&
              value is Map<String, dynamic>
          ? _mergeMaps(old, value)
          : value;
    }
    return merged;
  }

  void _parseNormalScreens() {
    try {
      String raw = (_getFallbackValue(keyScreenAdsConfig) ?? '').trim();
      if (raw.isEmpty) {
        try {
          raw = _remoteConfig.getString(keyScreenAdsConfig).trim();
        } catch (_) {}
      }
      if (raw.isNotEmpty) {
        final decoded = jsonDecode(raw);
        if (decoded is Map<String, dynamic>) {
          if (decoded['screens'] is Map<String, dynamic>) {
            _normalScreens = Map<String, dynamic>.from(decoded['screens']);
          } else {
            _normalScreens = Map<String, dynamic>.from(decoded);
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('[RemoteConfigService] Error parsing screen ads JSON: $e');
    }
    // Fallback to defaults
    _normalScreens = Map<String, dynamic>.from(defaultScreenAdsConfig['screens']);
  }

  // Getters with platform awareness & test fallbacks
  bool get isAdsEnabled =>
      !PremiumService.instance.isActive.value &&
      AdConsentService.instance.canRequestAds.value &&
      _isAdsSwitchOn;

  /// Whether to look for an ad blocker. It does not wait for the consent form,
  /// because a blocker can stop that form too.
  bool get isAdBlockerCheckOn =>
      !PremiumService.instance.isActive.value &&
      _isAdsSwitchOn &&
      _getBoolConfig(keyAdBlockerCheck, defaultValue: false);

  bool get _isAdsSwitchOn {
    if (Platform.isIOS) {
      final fb = _getFallbackValue(keyIsAdsEnabledIOS);
      if (fb != null) return fb.trim().toLowerCase() == 'true';
      try {
        return _remoteConfig.getBool(keyIsAdsEnabledIOS);
      } catch (_) {
        return true;
      }
    } else {
      final fb = _getFallbackValue(keyIsAdsEnabledAndroid);
      if (fb != null) return fb.trim().toLowerCase() == 'true';
      try {
        return _remoteConfig.getBool(keyIsAdsEnabledAndroid);
      } catch (_) {
        return true;
      }
    }
  }

  bool _isTypeOn(String key, String adType) =>
      isAdsEnabled &&
      _getBoolConfig(key) &&
      !AdClickGuard.instance.isStopped(adType);

  bool get isBannerEnabled => _isTypeOn(keyIsBannerEnabled, 'banner');
  bool get isNativeEnabled => _isTypeOn(keyIsNativeEnabled, 'native');
  bool get isInterstitialEnabled => _isTypeOn(keyIsInterstitialEnabled, 'interstitial');
  bool get isAppOpenEnabled => _isTypeOn(keyIsAppOpenEnabled, 'app_open');
  bool get isRewardedEnabled => _isTypeOn(keyIsRewardedEnabled, 'rewarded');

  int _getIntConfig(String key, {int defaultValue = 0}) {
    final fb = _getFallbackValue(key);
    if (fb != null && int.tryParse(fb) != null) {
      return int.parse(fb);
    }
    try {
      final val = _remoteConfig.getInt(key);
      if (val > 0) return val;
    } catch (_) {}
    return defaultValue;
  }

  int get nativeAdInterval => _getIntConfig(keyNativeAdInterval, defaultValue: 2);

  /// Records above the first native ad of a list.
  int get nativeFirstAfter => _getIntConfig(keyNativeFirstAfter, defaultValue: 2);
  int get splashTimeoutSeconds => _getIntConfig(keySplashTimeoutSec, defaultValue: 4);
  int get splashScreenAdsManage => _getLimit(keySplashScreenAdsManage, 1);
  int get interstitialMinIntervalSeconds =>
      _getIntConfig(keyInterMinIntervalSec, defaultValue: 180);

  /// Like [_getIntConfig], but 0 is a real value: it switches something off.
  int _getLimit(String key, int defaultValue) {
    final value = int.tryParse(_getStringConfig(key).trim());
    return value == null || value < 0 ? defaultValue : value;
  }

  /// Days from the first launch in which a user counts as new, and up to which
  /// they are still learning the app.
  int get newUserDays => _getLimit(keyNewUserDays, 2);
  int get learningUserDays => _getLimit(keyLearningUserDays, 7);

  /// Natural breaks before an interstitial is considered. Never below 2: AdMob
  /// asks for at most one interstitial after every two actions of the user.
  int get interstitialBreaks {
    final breaks = _getIntConfig(keyInterBreaks, defaultValue: 2);
    return breaks < 2 ? 2 : breaks;
  }
  int get interstitialCapNew => _getLimit(keyInterCapNew, 0);
  int get interstitialCapLearning => _getLimit(keyInterCapLearning, 2);
  int get interstitialCapRegular => _getLimit(keyInterCapRegular, 3);
  int get appOpenCapNew => _getLimit(keyAppOpenCapNew, 1);
  int get appOpenMinIntervalMinutes =>
      _getIntConfig(keyAppOpenMinIntervalMin, defaultValue: 120);
  /// How many clicks on ads stop them, as JSON. Empty when not published.
  String get adClickProtectionRaw => _getStringConfig('ad_click_protection');

  /// Who may use which module, as published in the admin panel.
  String get moduleAccessRaw => _getStringConfig('module_access');

  /// IDs of the categories with a lock, as JSON. Empty when not published.
  String get lockedCategoriesRaw => _getStringConfig('locked_categories');

  /// Whether the app offers Premium at all, and shows its screen at the start.
  bool get isPremiumVisible => _getStringConfig('is_premium_visible') != 'false';
  bool get isPaywallEnabled => _getStringConfig('is_paywall_enabled') != 'false';
  /// A small offer on Home. Off until the panel turns it on.
  bool get isPremiumPopupEnabled =>
      _getStringConfig('is_premium_popup_enabled') == 'true';
  int get paywallEveryDays => _getIntConfig('paywall_every_days', defaultValue: 3);

  bool get isRatingEnabled => _getStringConfig('is_rating_enabled') == 'true';
  int get ratingAfterVisits =>
      _getIntConfig('rating_after_visits', defaultValue: 3);

  bool get requireInternetAndAds =>
      !PremiumService.instance.isActive.value &&
      _getBoolConfig(keyRequireInternetAndAds, defaultValue: false);

  int get bannerGateTier1 => _getIntConfig(keyBannerGateTier1, defaultValue: 1);
  int get bannerGateTier2 => _getIntConfig(keyBannerGateTier2, defaultValue: 1);
  int get bannerGateTier3 => _getIntConfig(keyBannerGateTier3, defaultValue: 1);

  /// Raw JSON string for `foreground_app_open` from Remote Config or fallback template.
  String getForegroundAppOpenConfigRaw() {
    // The ad unit in it would win over one that paid users have of their own.
    final paidUnitKey = Platform.isIOS ? keyIOSAppOpenId : keyAndroidAppOpenId;
    if (_paidValue(paidUnitKey) != null &&
        _paidValue(keyForegroundAppOpen) == null) {
      return '';
    }
    // So would the one in Firebase over the one from the admin panel.
    if (_serverAdUnitId(paidUnitKey, 'APP_OPEN').isNotEmpty) return '';
    return _getStringConfig(keyForegroundAppOpen);
  }

  String _serverAdUnitId(String key, String adFormat) =>
      AdUnitValidator.resolveLiveAdUnitId(
        (_serverParams[key] ?? '').toString().trim(),
        adFormat: adFormat,
        configKey: key,
      );

  String _resolveAdUnitId({
    required String adFormat,
    required String iosKey,
    required String androidKey,
    required String testIosId,
    required String testAndroidId,
  }) {
    if (!AdUnitValidator.isReleaseBuild) {
      return Platform.isIOS ? testIosId : testAndroidId;
    }

    final key = Platform.isIOS ? iosKey : androidKey;
    final paidId = AdUnitValidator.resolveLiveAdUnitId(
      (_paidValue(key) ?? '').trim(),
      adFormat: adFormat,
      configKey: key,
    );
    if (paidId.isNotEmpty) return paidId;
    final serverId = _serverAdUnitId(key, adFormat);
    if (serverId.isNotEmpty) return serverId;
    String remoteId = '';
    try {
      remoteId = _remoteConfig.getString(key).trim();
    } catch (_) {}

    final validatedRemote = AdUnitValidator.resolveLiveAdUnitId(
      remoteId,
      adFormat: adFormat,
      configKey: key,
    );
    if (validatedRemote.isNotEmpty) {
      return validatedRemote;
    }

    final fallbackId = (_getNormalFallbackValue(key) ?? '').trim();
    return AdUnitValidator.resolveLiveAdUnitId(
      fallbackId,
      adFormat: adFormat,
      configKey: key,
    );
  }

  String get bannerAdUnitId => _resolveAdUnitId(
        adFormat: 'BANNER',
        iosKey: keyIOSBannerId,
        androidKey: keyAndroidBannerId,
        testIosId: testIOSBanner,
        testAndroidId: testAndroidBanner,
      );

  String get interstitialAdUnitId => _resolveAdUnitId(
        adFormat: 'INTERSTITIAL',
        iosKey: keyIOSInterstitialId,
        androidKey: keyAndroidInterstitialId,
        testIosId: testIOSInterstitial,
        testAndroidId: testAndroidInterstitial,
      );

  String get appOpenAdUnitId => _resolveAdUnitId(
        adFormat: 'APP_OPEN',
        iosKey: keyIOSAppOpenId,
        androidKey: keyAndroidAppOpenId,
        testIosId: testIOSAppOpen,
        testAndroidId: testAndroidAppOpen,
      );

  String get nativeAdUnitId => _resolveAdUnitId(
        adFormat: 'NATIVE',
        iosKey: keyIOSNativeId,
        androidKey: keyAndroidNativeId,
        testIosId: testIOSNative,
        testAndroidId: testAndroidNative,
      );

  String get rewardedAdUnitId => _resolveAdUnitId(
        adFormat: 'REWARDED',
        iosKey: keyIOSRewardedId,
        androidKey: keyAndroidRewardedId,
        testIosId: testIOSRewarded,
        testAndroidId: testAndroidRewarded,
      );


  /// Check if an ad is enabled for a specific screen and ad type
  bool isScreenAdEnabled(String? screenName, String adType) {
    if (!isAdsEnabled) return false;
    if (!AdPlacementPolicy.isAllowed(screenName, adType)) return false;

    // Check global type flags
    switch (adType.toLowerCase()) {
      case 'banner':
        if (!isBannerEnabled) return false;
        break;
      case 'native':
        if (!isNativeEnabled) return false;
        break;
      case 'interstitial':
      case 'interstitial_fallback':
        if (!isInterstitialEnabled) return false;
        break;
      case 'app_open':
        if (!isAppOpenEnabled) return false;
        break;
      case 'rewarded':
        if (!isRewardedEnabled) return false;
        break;
    }

    if (screenName == null || screenName.isEmpty) return true;

    final screen = _screenAdsConfig[screenName];
    if (screen is Map<String, dynamic>) {
      final adConfig = screen[adType];
      if (adConfig is Map<String, dynamic> && adConfig.containsKey('show')) {
        return adConfig['show'] == true;
      }
    }

    // A full-screen ad needs an explicit yes on any screen but the record list.
    if (adType.toLowerCase() == 'interstitial') {
      return screenName == 'information_screen';
    }
    return true; // Default to true if not explicitly disabled for this screen
  }

  /// The ad unit that Remote Config gives this one placement, as
  /// `android_unit_id` or `ios_unit_id` in `screen_ads_config`, so AdMob can
  /// report every placement apart. Empty means the shared unit is used, as in
  /// debug builds, which only show test ads.
  String screenAdUnitId(String? screenName, String adType) {
    if (!AdUnitValidator.isReleaseBuild) return '';
    final screen = _screenAdsConfig[screenName];
    final ad = screen is Map ? screen[adType] : null;
    if (ad is! Map) return '';
    final key = Platform.isIOS ? 'ios_unit_id' : 'android_unit_id';
    return AdUnitValidator.resolveLiveAdUnitId(
      ad[key]?.toString(),
      adFormat: adType.toUpperCase(),
      configKey: '$screenName.$key',
    );
  }

  /// Checks whether rewarded ads are enabled globally, for [screenName],
  /// and optionally for a specific [placement] under that screen's `rewarded`
  /// config (e.g. `backup` or `export_backup` on `setting_screen`).
  bool isRewardedPlacementEnabled(String screenName, {String? placement}) {
    if (!isScreenAdEnabled(screenName, 'rewarded')) {
      return false;
    }
    if (placement == null || placement.isEmpty) {
      return true;
    }
    final screen = _screenAdsConfig[screenName];
    if (screen is Map<String, dynamic>) {
      final rewarded = screen['rewarded'];
      if (rewarded is Map<String, dynamic> && rewarded.containsKey(placement)) {
        return rewarded[placement] == true;
      }
    }
    return true;
  }

  /// Get native ad repeating interval for a screen (e.g. InformationScreen list)
  int getScreenNativeInterval(String? screenName, {int fallback = 2}) {
    if (screenName != null && screenName.isNotEmpty) {
      final screen = _screenAdsConfig[screenName];
      if (screen is Map<String, dynamic>) {
        final native = screen['native'];
        if (native is Map<String, dynamic> && native['interval_count'] != null) {
          final interval = int.tryParse(native['interval_count'].toString());
          if (interval != null && interval > 0) return interval;
        }
      }
    }
    return nativeAdInterval > 0 ? nativeAdInterval : fallback;
  }

  // ==================== FORCE UPDATE GETTERS ====================

  /// Minimum version required to run the app (e.g. "1.0.0").
  /// Users below this version MUST update if force update is active.
  String get minRequiredVersion {
    if (_forceUpdateConfig['min_required_version'] != null) {
      final val = _forceUpdateConfig['min_required_version'].toString().trim();
      if (val.isNotEmpty) return val;
    }
    return _getStringConfig(keyMinRequiredVersion, defaultValue: defaultMinVersion);
  }

  /// Latest published version available on the store (e.g. "1.0.1").
  String get latestVersion {
    if (_forceUpdateConfig['latest_version'] != null) {
      final val = _forceUpdateConfig['latest_version'].toString().trim();
      if (val.isNotEmpty) return val;
    }
    return _getStringConfig(keyLatestVersion, defaultValue: defaultLatestVersion);
  }

  /// Whether the update is strictly mandatory when current < minRequiredVersion.
  bool get isForceUpdateEnabled {
    if (_forceUpdateConfig['is_force_update'] != null) {
      final val = _forceUpdateConfig['is_force_update'];
      if (val is bool) return val;
      if (val is String) return val.trim().toLowerCase() == 'true';
    }
    return _getBoolConfig(keyIsForceUpdate, defaultValue: false);
  }

  /// Title for the update dialog.
  String get updateTitle {
    if (_forceUpdateConfig['update_title'] != null) {
      final val = _forceUpdateConfig['update_title'].toString().trim();
      if (val.isNotEmpty) return val;
    }
    return _getStringConfig(keyUpdateTitle, defaultValue: defaultUpdateTitle);
  }

  /// Descriptive message explaining the update.
  String get updateMessage {
    if (_forceUpdateConfig['update_message'] != null) {
      final val = _forceUpdateConfig['update_message'].toString().trim();
      if (val.isNotEmpty) return val;
    }
    return _getStringConfig(keyUpdateMessage, defaultValue: defaultUpdateMessage);
  }

  /// Release notes list for the update dialog.
  List<String> get updateReleaseNotes {
    if (_forceUpdateConfig['release_notes'] != null) {
      final rawNotes = _forceUpdateConfig['release_notes'];
      if (rawNotes is List) {
        return rawNotes
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();
      } else if (rawNotes is String && rawNotes.trim().isNotEmpty) {
        return rawNotes
            .split('\n')
            .map((e) => e.replaceFirst(RegExp(r'^[•\-\*]\s*'), '').trim())
            .where((e) => e.isNotEmpty)
            .toList();
      }
    }
    final rawString = _getStringConfig(keyUpdateReleaseNotes, defaultValue: '');
    if (rawString.isNotEmpty) {
      return rawString
          .split('\n')
          .map((e) => e.replaceFirst(RegExp(r'^[•\-\*]\s*'), '').trim())
          .where((e) => e.isNotEmpty)
          .toList();
    }
    return defaultReleaseNotes;
  }

  /// Store URL to direct the user when tapping Update.
  String get updateStoreUrl {
    if (Platform.isIOS) {
      if (_forceUpdateConfig['app_store_url'] != null) {
        final val = _forceUpdateConfig['app_store_url'].toString().trim();
        if (val.isNotEmpty) return val;
      }
      return _getStringConfig(keyUpdateUrlIos, defaultValue: defaultIosStoreUrl);
    } else {
      if (_forceUpdateConfig['play_store_url'] != null) {
        final val = _forceUpdateConfig['play_store_url'].toString().trim();
        if (val.isNotEmpty) return val;
      }
      return _getStringConfig(keyUpdateUrlAndroid, defaultValue: defaultAndroidStoreUrl);
    }
  }
}
