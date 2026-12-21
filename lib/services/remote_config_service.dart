import 'dart:convert';
import 'dart:io';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';
import 'ad_logger.dart';
import 'ad_unit_validator.dart';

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
  static const String keySplashTimeoutSec = 'splash_timeout_seconds';
  static const String keyForegroundAppOpen = 'foreground_app_open';
  static const String keySplashScreenAdsManage = 'splash_screen_ads_manage';
  static const String keyAppOpenFallbackInterstitial = 'app_open_fallback_interstitial';

  static const String keyInterTargetTier1 = 'interstitial_target_clicks_tier1';
  static const String keyInterTargetTier2 = 'interstitial_target_clicks_tier2';
  static const String keyInterTargetTier3 = 'interstitial_target_clicks_tier3';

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
  static const String defaultAndroidStoreUrl =
      'https://play.google.com/store/apps/details?id=com.neev.codelock';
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

  static final Map<String, dynamic> defaultScreenAdsConfig = {
    "screens": {
      "splash_screen": {
        "app_open": {"show": true, "timeout_seconds": 4},
        "interstitial_fallback": {"show": true}
      },
      "loading_screen": {
        "banner": {"show": true}
      },
      "onboarding_screen": {
        "banner": {"show": true},
        "interstitial": {"show": true, "click_count": 3}
      },
      "onboarding_screen_2": {
        "banner": {"show": true},
        "interstitial": {"show": true, "click_count": 3}
      },
      "onboarding_screen_3": {
        "banner": {"show": true},
        "interstitial": {"show": true, "click_count": 3}
      },
      "onboarding_screen_4": {
        "banner": {"show": true},
        "interstitial": {"show": true, "click_count": 3}
      },
      "start_screen": {
        "banner": {"show": true},
        "native": {"show": false},
        "interstitial": {"show": true, "click_count": 1}
      },
      "master_password_screen": {
        "native": {"show": true},
        "interstitial": {"show": true, "click_count": 3}
      },
      "home_screen": {
        "native": {"show": true},
        "interstitial": {"show": true, "click_count": 4},
        "banner": {"show": false}
      },
      "information_screen": {
        "native": {"show": true, "interval_count": 2},
        "interstitial": {"show": true, "click_count": 4},
        "banner": {"show": false}
      },
      "description_screen": {
        "native": {"show": true},
        "interstitial": {"show": true, "click_count": 3}
      },
      "info_add_value_screen": {
        "banner": {"show": true},
        "interstitial": {"show": true, "click_count": 3}
      },
      "field_screen": {
        "banner": {"show": true},
        "interstitial": {"show": true, "click_count": 3}
      },
      "edit_field_screen": {
        "banner": {"show": true},
        "interstitial": {"show": true, "click_count": 3}
      },
      "setting_screen": {
        "native": {"show": true},
        "rewarded": {"show": true, "backup": true, "export_backup": true}
      },
      "theme_screen": {
        "rewarded": {"show": true}
      },
      "restore_screen": {
        "native": {"show": true},
        "rewarded": {"show": true}
      },
      "change_codelock_screen": {
        "native": {"show": true},
        "interstitial": {"show": true, "click_count": 2}
      },
      "language_screen": {
        "native": {"show": true}
      },
      "disclaimer_screen": {
        "native": {"show": true}
      },
      "exit_dialog": {
        "native": {"show": true}
      }
    }
  };

  Map<String, dynamic> _screenAdsConfig = {};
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

  Future<void> init() async {
    final bool useTestDefaults = !AdUnitValidator.isReleaseBuild;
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
        keySplashTimeoutSec: 5,
        keySplashScreenAdsManage: 1,
        keyAppOpenFallbackInterstitial: 1,
        keyForegroundAppOpen: jsonEncode({
          "enabled": true,
          "app_open_ad": useTestDefaults ? testAndroidAppOpen : '',
          "cooldown_seconds": 5,
          "suppress_on_ad_click": true,
          "suppress_on_intent": true
        }),
        keyInterTargetTier1: 8,
        keyInterTargetTier2: 5,
        keyInterTargetTier3: 3,
        'interstitial_clicks_first_time_user': 8,
        'interstitial_clicks_second_time_user': 5,
        'interstitial_clicks_third_time_user': 3,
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

      await _remoteConfig.fetchAndActivate();
      _parseFallbackJsonConfig();
      _parseScreenAdsConfig();
      _parseForceUpdateConfig();
      _isInitialized = true;
      _logReleaseAdConfigSummary();
      debugPrint('[RemoteConfigService] Initialized & activated successfully.');
    } catch (e) {
      _parseFallbackJsonConfig();
      _parseScreenAdsConfig();
      _parseForceUpdateConfig();
      _isInitialized = true; // Still initialized with defaults
      _logReleaseAdConfigSummary();
      debugPrint('[RemoteConfigService] Fetch warning (using defaults): $e');
    }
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

  Map<String, dynamic> _fallbackJsonParams = {};

  void _parseFallbackJsonConfig() {
    try {
      String raw = _remoteConfig.getString('code_lock_config').trim();
      if (raw.isEmpty) {
        try {
          final all = _remoteConfig.getAll();
          for (final entry in all.entries) {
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
    _fallbackJsonParams.clear();
    _screenAdsConfig = Map<String, dynamic>.from(defaultScreenAdsConfig['screens']);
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

  String? _getFallbackValue(String key) {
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
            _screenAdsConfig = Map<String, dynamic>.from(decoded['screens']);
          } else {
            _screenAdsConfig = Map<String, dynamic>.from(decoded);
          }
          return;
        }
      }
    } catch (e) {
      debugPrint('[RemoteConfigService] Error parsing screen ads JSON: $e');
    }
    // Fallback to defaults
    _screenAdsConfig = Map<String, dynamic>.from(defaultScreenAdsConfig['screens']);
  }

  // Getters with platform awareness & test fallbacks
  bool get isAdsEnabled {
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

  bool get isBannerEnabled => isAdsEnabled && _getBoolConfig(keyIsBannerEnabled);
  bool get isNativeEnabled => isAdsEnabled && _getBoolConfig(keyIsNativeEnabled);
  bool get isInterstitialEnabled => isAdsEnabled && _getBoolConfig(keyIsInterstitialEnabled);
  bool get isAppOpenEnabled => isAdsEnabled && _getBoolConfig(keyIsAppOpenEnabled);
  bool get isRewardedEnabled => isAdsEnabled && _getBoolConfig(keyIsRewardedEnabled);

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
  int get splashTimeoutSeconds => _getIntConfig(keySplashTimeoutSec, defaultValue: 5);
  int get splashScreenAdsManage => _getIntConfig(keySplashScreenAdsManage, defaultValue: 1);
  int get appOpenFallbackInterstitial => _getIntConfig(keyAppOpenFallbackInterstitial, defaultValue: 1);

  int get interstitialTargetTier1 {
    final fb = _getFallbackValue('interstitial_clicks_first_time_user') ??
        _getFallbackValue(keyInterTargetTier1);
    if (fb != null && int.tryParse(fb) != null) return int.parse(fb);
    try {
      int val = _remoteConfig.getInt('interstitial_clicks_first_time_user');
      if (val > 0) return val;
      val = _remoteConfig.getInt(keyInterTargetTier1);
      if (val > 0) return val;
    } catch (_) {}
    return 8;
  }

  int get interstitialTargetTier2 {
    final fb = _getFallbackValue('interstitial_clicks_second_time_user') ??
        _getFallbackValue(keyInterTargetTier2);
    if (fb != null && int.tryParse(fb) != null) return int.parse(fb);
    try {
      int val = _remoteConfig.getInt('interstitial_clicks_second_time_user');
      if (val > 0) return val;
      val = _remoteConfig.getInt(keyInterTargetTier2);
      if (val > 0) return val;
    } catch (_) {}
    return 5;
  }

  int get interstitialTargetTier3 {
    final fb = _getFallbackValue('interstitial_clicks_third_time_user') ??
        _getFallbackValue(keyInterTargetTier3);
    if (fb != null && int.tryParse(fb) != null) return int.parse(fb);
    try {
      int val = _remoteConfig.getInt('interstitial_clicks_third_time_user');
      if (val > 0) return val;
      val = _remoteConfig.getInt(keyInterTargetTier3);
      if (val > 0) return val;
    } catch (_) {}
    return 3;
  }

  int get bannerGateTier1 => _getIntConfig(keyBannerGateTier1, defaultValue: 1);
  int get bannerGateTier2 => _getIntConfig(keyBannerGateTier2, defaultValue: 1);
  int get bannerGateTier3 => _getIntConfig(keyBannerGateTier3, defaultValue: 1);

  /// Raw JSON string for `foreground_app_open` from Remote Config or fallback template.
  String getForegroundAppOpenConfigRaw() {
    return _getStringConfig(keyForegroundAppOpen);
  }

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

    final fallbackId = (_getFallbackValue(key) ?? '').trim();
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

    return true; // Default to true if not explicitly disabled for this screen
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

  /// Get custom interstitial target clicks for a screen (if defined in JSON)
  int getScreenAdClickCount(String? screenName, {int fallback = 3}) {
    if (screenName != null && screenName.isNotEmpty) {
      final screen = _screenAdsConfig[screenName];
      if (screen is Map<String, dynamic>) {
        final inter = screen['interstitial'];
        if (inter is Map<String, dynamic> && inter['click_count'] != null) {
          final count = int.tryParse(inter['click_count'].toString());
          if (count != null && count > 0) return count;
        }
        if (screen['click_count'] != null) {
          final count = int.tryParse(screen['click_count'].toString());
          if (count != null && count > 0) return count;
        }
      }
    }
    return fallback;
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

  /// Get splash screen timeout seconds from JSON
  int getSplashTimeout({int fallback = 4}) {
    final splash = _screenAdsConfig['splash_screen'];
    if (splash is Map<String, dynamic>) {
      final open = splash['app_open'];
      if (open is Map<String, dynamic> && open['timeout_seconds'] != null) {
        final timeout = int.tryParse(open['timeout_seconds'].toString());
        if (timeout != null && timeout > 0) return timeout;
      }
    }
    return splashTimeoutSeconds > 0 ? splashTimeoutSeconds : fallback;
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
