import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/core/utils/steady_clock.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocalData {
  LocalData._internal();

  static late SharedPreferences _sharedPreferences;
  static bool _isInitialized = false;

  static Future<SharedPreferences> init() async {
    _sharedPreferences = await SharedPreferences.getInstance();
    _isInitialized = true;
    await SteadyClock.sync();
    return _sharedPreferences;
  }

  static setPasswordData(String? value) async =>
      await _sharedPreferences.setString(
          SharedKey.password, EncryptionHelper.encryptText(value) ?? '');

  /// Encrypts a passcode that an older version saved as plain text.
  static Future<void> protectPassword() async {
    final stored = _sharedPreferences.getString(SharedKey.password) ?? '';
    if (stored.isEmpty || isPasswordLockedToPhone) return;
    final password = getPasswordData;
    final locked = EncryptionHelper.encryptText(password);
    if (EncryptionHelper.decryptText(locked) != password) return;
    await _sharedPreferences.setString(SharedKey.password, locked!);
  }

  static bool get isPasswordLockedToPhone => EncryptionHelper.isPhoneLocked(
      _sharedPreferences.getString(SharedKey.password));

  static setLanguage(String? value) async =>
      await _sharedPreferences.setString(SharedKey.language, value ?? '');

  static setIsLogin(bool isLogin) async {
    await _sharedPreferences.setBool(SharedKey.isLogin, isLogin);
  }

  static setIsPass(bool pass) async {
    await _sharedPreferences.setBool(SharedKey.pass, pass);
  }

  static setIsSec(double sec) async {
    await _sharedPreferences.setDouble(SharedKey.sec, sec);
  }

  static bool get getIsAutoLockEnabled =>
      _isInitialized
          ? (_sharedPreferences.getBool(SharedKey.isAutoLockEnabled) ?? true)
          : true;

  static Future<void> setIsAutoLockEnabled(bool enabled) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setBool(SharedKey.isAutoLockEnabled, enabled);
  }

  static String? get getLanguage =>
      _sharedPreferences.getString(SharedKey.language) ?? 'English';

  static String? get getPasswordData {
    final stored = _sharedPreferences.getString(SharedKey.password) ?? '';
    // Older versions saved the passcode without encrypting it.
    return stored.startsWith('cdlk_')
        ? EncryptionHelper.decryptText(stored)
        : stored;
  }

  static bool? get getIsLogin =>
      _sharedPreferences.getBool(SharedKey.isLogin) ?? false;
  static bool? get getIsPass =>
      _sharedPreferences.getBool(SharedKey.pass) ?? false;
  static get getIsSec => _sharedPreferences.getDouble(SharedKey.sec) ?? 20;
  static bool get getIsOnboardingDone =>
      _sharedPreferences.getBool(SharedKey.isOnboardingDone) ?? false;

  static Future<void> setIsOnboardingDone(bool done) async {
    await _sharedPreferences.setBool(SharedKey.isOnboardingDone, done);
  }

  static int get getAcceptedPolicyVersion => _isInitialized
      ? (_sharedPreferences.getInt(SharedKey.acceptedPolicyVersion) ?? 0)
      : 0;

  static Future<void> setAcceptedPolicyVersion(int version) async {
    await _sharedPreferences.setInt(SharedKey.acceptedPolicyVersion, version);
  }

  /// Small texts and settings of the safety tools, stored under a [SharedKey].
  static String getText(String key) =>
      _isInitialized ? (_sharedPreferences.getString(key) ?? '') : '';

  static Future<void> setText(String key, String value) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setString(key, value);
  }

  static bool getFlag(String key, {bool orElse = false}) => _isInitialized
      ? (_sharedPreferences.getBool(key) ?? orElse)
      : orElse;

  static Future<void> setFlag(String key, bool value) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setBool(key, value);
  }

  /// Switched off in Settings. A user who was never asked has not done that.
  static bool get isAssistantTurnedOff =>
      !getFlag(SharedKey.assistantAllowed, orElse: true);

  static bool get isAssistantButtonLeft =>
      getFlag(SharedKey.assistantButtonLeft);

  /// How far down the side, from 0 to 1.
  static double get getAssistantButtonPlace => _isInitialized
      ? (_sharedPreferences.getDouble(SharedKey.assistantButtonPlace) ?? 0.74)
          .clamp(0.0, 1.0)
      : 0.6;

  static Future<void> setAssistantButton(
      {required bool isLeft, required double place}) async {
    if (!_isInitialized) return;
    await setFlag(SharedKey.assistantButtonLeft, isLeft);
    await _sharedPreferences.setDouble(SharedKey.assistantButtonPlace, place);
  }

  static bool get getIsHomeCoachDone =>
      _sharedPreferences.getBool(SharedKey.isHomeCoachDone) ?? false;

  static Future<void> setIsHomeCoachDone(bool done) async {
    await _sharedPreferences.setBool(SharedKey.isHomeCoachDone, done);
  }

  static bool get getIsQuickGuideDismissed =>
      _sharedPreferences.getBool(SharedKey.isQuickGuideDismissed) ?? false;

  static Future<void> setIsQuickGuideDismissed(bool dismissed) async {
    await _sharedPreferences.setBool(SharedKey.isQuickGuideDismissed, dismissed);
  }

  static bool get getIsDarkMode => getThemeMode == 'dark';

  static Future<void> setIsDarkMode(bool isDark) async {
    await setThemeMode(isDark ? 'dark' : 'light');
  }

  static String get getThemeMode {
    if (!_isInitialized) return 'light';
    final raw = _sharedPreferences.get(SharedKey.appThemeMode);
    return raw is String ? raw : 'light';
  }

  static Future<void> setThemeMode(String mode) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setString(SharedKey.appThemeMode, mode);
  }

  static int? get getAccentColorValue =>
      _isInitialized ? _sharedPreferences.getInt(SharedKey.accentColorValue) : null;

  static Future<void> setAccentColorValue(int? value) async {
    if (!_isInitialized) return;
    if (value == null) {
      await _sharedPreferences.remove(SharedKey.accentColorValue);
    } else {
      await _sharedPreferences.setInt(SharedKey.accentColorValue, value);
    }
  }

  static int? get getCustomBgColorValue =>
      _isInitialized ? _sharedPreferences.getInt(SharedKey.customBgColorValue) : null;

  static Future<void> setCustomBgColorValue(int? value) async {
    if (!_isInitialized) return;
    if (value == null) {
      await _sharedPreferences.remove(SharedKey.customBgColorValue);
    } else {
      await _sharedPreferences.setInt(SharedKey.customBgColorValue, value);
    }
  }

  static int? get getCustomCardColorValue =>
      _isInitialized ? _sharedPreferences.getInt(SharedKey.customCardColorValue) : null;

  static Future<void> setCustomCardColorValue(int? value) async {
    if (!_isInitialized) return;
    if (value == null) {
      await _sharedPreferences.remove(SharedKey.customCardColorValue);
    } else {
      await _sharedPreferences.setInt(SharedKey.customCardColorValue, value);
    }
  }

  static int? get getCustomTextColorValue =>
      _isInitialized ? _sharedPreferences.getInt(SharedKey.customTextColorValue) : null;

  static Future<void> setCustomTextColorValue(int? value) async {
    if (!_isInitialized) return;
    if (value == null) {
      await _sharedPreferences.remove(SharedKey.customTextColorValue);
    } else {
      await _sharedPreferences.setInt(SharedKey.customTextColorValue, value);
    }
  }

  static double get getTextScaleFactor =>
      _isInitialized ? (_sharedPreferences.getDouble(SharedKey.textScaleFactor) ?? 1.0) : 1.0;

  static Future<void> setTextScaleFactor(double scale) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setDouble(SharedKey.textScaleFactor, scale);
  }

  static String get getFontStyleKey =>
      _isInitialized ? (_sharedPreferences.getString(SharedKey.fontStyleKey) ?? 'default') : 'default';

  static Future<void> setFontStyleKey(String key) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setString(SharedKey.fontStyleKey, key);
  }

  static bool get getIsGridView =>
      _sharedPreferences.getBool(SharedKey.isGridView) ?? true; // Default to modern Grid layout

  static setIsGridView(bool isGrid) async {
    await _sharedPreferences.setBool(SharedKey.isGridView, isGrid);
  }

  static bool get getIsBiometric =>
      _isInitialized
          ? (_sharedPreferences.getBool(SharedKey.isBiometric) ?? false)
          : false;

  static setIsBiometric(bool val) async {
    await _sharedPreferences.setBool(SharedKey.isBiometric, val);
  }

  static bool get getIsBiometricSuggestionDismissed =>
      _isInitialized
          ? (_sharedPreferences.getBool(SharedKey.biometricSuggestionDismissed) ??
              false)
          : false;

  static Future<void> setIsBiometricSuggestionDismissed(bool dismissed) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setBool(
        SharedKey.biometricSuggestionDismissed, dismissed);
  }

  static bool get getIsBiometricBannerDismissed =>
      _isInitialized
          ? (_sharedPreferences.getBool(SharedKey.biometricBannerDismissed) ??
              false)
          : false;

  static Future<void> setIsBiometricBannerDismissed(bool dismissed) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setBool(
        SharedKey.biometricBannerDismissed, dismissed);
  }

  static bool get getIsScreenSecurity =>
      _sharedPreferences.getBool(SharedKey.isScreenSecurity) ?? false;

  static setIsScreenSecurity(bool val) async {
    await _sharedPreferences.setBool(SharedKey.isScreenSecurity, val);
  }

  static int get getAutoClearSec =>
      _sharedPreferences.getInt(SharedKey.autoClearSec) ?? 30;

  static setAutoClearSec(int sec) async {
    await _sharedPreferences.setInt(SharedKey.autoClearSec, sec);
  }

  static List<String> get getFavoriteTitleIds =>
      _sharedPreferences.getStringList(SharedKey.favoriteTitleIds) ?? [];

  static bool isTitleFavorite(String? id) {
    if (id == null) return false;
    return getFavoriteTitleIds.contains(id);
  }

  static Future<bool> toggleFavoriteTitle(String? id) async {
    if (id == null) return false;
    List<String> list = List.from(getFavoriteTitleIds);
    bool newState;
    if (list.contains(id)) {
      list.remove(id);
      newState = false;
    } else {
      list.add(id);
      newState = true;
    }
    await _sharedPreferences.setStringList(SharedKey.favoriteTitleIds, list);
    return newState;
  }

  static int get getAppLaunchCount =>
      _sharedPreferences.getInt(SharedKey.appLaunchCount) ?? 0;

  static Future<void> incrementAppLaunchCount() async {
    int current = getAppLaunchCount;
    await _sharedPreferences.setInt(SharedKey.appLaunchCount, current + 1);
  }

  static int get getFailedAttempts =>
      _sharedPreferences.getInt(SharedKey.failedPinAttempts) ?? 0;

  static Future<void> setFailedAttempts(int count) async {
    await _sharedPreferences.setInt(SharedKey.failedPinAttempts, count);
  }

  static int get getLockoutUntil =>
      _sharedPreferences.getInt(SharedKey.lockoutUntilTimestamp) ?? 0;

  /// [until] is a time of [SteadyClock].
  static Future<void> setLockoutUntil(int until) async {
    await _sharedPreferences.setInt(SharedKey.lockoutUntilTimestamp, until);
    await _sharedPreferences.setInt(
        SharedKey.lockoutBootCount, SteadyClock.bootCount);
  }

  static Future<void> clearLockout() async {
    await _sharedPreferences.setInt(SharedKey.failedPinAttempts, 0);
    await _sharedPreferences.setInt(SharedKey.lockoutUntilTimestamp, 0);
  }

  /// Reads values again that Autofill may have changed outside Flutter.
  static Future<void> reload() async {
    await SteadyClock.sync();
    await _sharedPreferences.reload();
  }

  static const int maxFailedAttempts = 3;
  static const Duration lockoutWait = Duration(minutes: 2);

  /// Counts a wrong passcode and locks after too many. Every place that asks
  /// for the passcode shares this count, also Autofill (PasscodeTries.kt).
  /// Returns how many tries are left.
  static Future<int> addFailedAttempt() async {
    final count = getFailedAttempts + 1;
    await setFailedAttempts(count);
    if (count >= maxFailedAttempts) {
      await setLockoutUntil(SteadyClock.now + lockoutWait.inMilliseconds);
    }
    return count >= maxFailedAttempts ? 0 : maxFailedAttempts - count;
  }

  /// Measured with [SteadyClock], because the phone's clock can be moved. After
  /// a restart of the phone the whole wait begins again. The same as in
  /// PasscodeTries.kt.
  static int getRemainingLockoutSeconds() {
    final until = getLockoutUntil;
    if (until <= 0) return 0;
    final left = until - SteadyClock.now;
    final isSameBoot =
        (_sharedPreferences.getInt(SharedKey.lockoutBootCount) ?? 0) ==
            SteadyClock.bootCount;
    if (!isSameBoot || left > lockoutWait.inMilliseconds) {
      setLockoutUntil(SteadyClock.now + lockoutWait.inMilliseconds);
      return lockoutWait.inSeconds;
    }
    if (left <= 0) {
      clearLockout();
      return 0;
    }
    return (left / 1000).ceil();
  }

  /// Locks new backups. Kept encrypted, like the passcode.
  static String get getBackupPassword =>
      EncryptionHelper.decryptText(
          _sharedPreferences.getString(SharedKey.backupPassword)) ??
      '';

  static Future<void> setBackupPassword(String value) async {
    await _sharedPreferences.setString(
        SharedKey.backupPassword, EncryptionHelper.encryptText(value) ?? '');
  }

  // User Session & Retention Tracking
  /// See InstallSource. Empty until Play has answered.
  static String get getInstallSource => _isInitialized
      ? (_sharedPreferences.getString(SharedKey.installSource) ?? '')
      : '';

  static Future<void> setInstallSource(String source) async {
    await _sharedPreferences.setString(SharedKey.installSource, source);
  }

  static int get getFirstLaunchTimestamp =>
      _sharedPreferences.getInt(SharedKey.firstLaunchTimestamp) ?? 0;

  static Future<void> setFirstLaunchTimestamp(int timestamp) async {
    await _sharedPreferences.setInt(SharedKey.firstLaunchTimestamp, timestamp);
  }

  /// Calendar days since the first launch: 0 on the first day. A missing or
  /// future date counts as today.
  static int daysSinceFirstLaunch(DateTime now) {
    final first = _isInitialized ? getFirstLaunchTimestamp : 0;
    if (first <= 0) return 0;
    final start = DateTime.fromMillisecondsSinceEpoch(first);
    final days = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(start.year, start.month, start.day))
        .inDays;
    return days < 0 ? 0 : days;
  }

  static int get getLastSessionTimestamp =>
      _sharedPreferences.getInt(SharedKey.lastSessionTimestamp) ?? 0;

  static Future<void> setLastSessionTimestamp(int timestamp) async {
    await _sharedPreferences.setInt(SharedKey.lastSessionTimestamp, timestamp);
  }

  static int get getLastBackupTimestamp =>
      _isInitialized ? (_sharedPreferences.getInt(SharedKey.lastBackupTimestamp) ?? 0) : 0;

  static Future<void> setLastBackupTimestamp(int timestamp) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setInt(SharedKey.lastBackupTimestamp, timestamp);
  }

  static int get getPremiumThemesUnlockedUntil => _isInitialized
      ? (_sharedPreferences.getInt(SharedKey.premiumThemesUnlockedUntil) ?? 0)
      : 0;

  static Future<void> setPremiumThemesUnlockedUntil(int timestamp) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setInt(
        SharedKey.premiumThemesUnlockedUntil, timestamp);
  }

  // Full-screen ad frequency limits
  static int get getLastAppOpenAdTimestamp => _isInitialized
      ? (_sharedPreferences.getInt(SharedKey.lastAppOpenAdTimestamp) ?? 0)
      : 0;

  static Future<void> setLastAppOpenAdTimestamp(int timestamp) async {
    await _sharedPreferences.setInt(
        SharedKey.lastAppOpenAdTimestamp, timestamp);
  }

  /// How many app open ads were shown on [day].
  static int getAppOpenCountFor(DateTime day) {
    if (!_isInitialized ||
        _sharedPreferences.getString(SharedKey.appOpenDay) != _dayKey(day)) {
      return 0;
    }
    return _sharedPreferences.getInt(SharedKey.appOpenDayCount) ?? 0;
  }

  static Future<void> recordAppOpenShown(DateTime now) async {
    final count = getAppOpenCountFor(now) + 1;
    await setLastAppOpenAdTimestamp(now.millisecondsSinceEpoch);
    await _sharedPreferences.setString(SharedKey.appOpenDay, _dayKey(now));
    await _sharedPreferences.setInt(SharedKey.appOpenDayCount, count);
  }

  /// When the last interstitial or app open ad closed, kept over a restart of
  /// the app so two never follow each other.
  static int get getLastFullScreenAdTimestamp => _isInitialized
      ? (_sharedPreferences.getInt(SharedKey.lastFullScreenAdTimestamp) ?? 0)
      : 0;

  static Future<void> setLastFullScreenAdTimestamp(int timestamp) async {
    if (!_isInitialized) return;
    await _sharedPreferences.setInt(
        SharedKey.lastFullScreenAdTimestamp, timestamp);
  }

  static String _dayKey(DateTime day) => '${day.year}-${day.month}-${day.day}';

  static int getInterstitialCountFor(DateTime day) {
    if (!_isInitialized ||
        _sharedPreferences.getString(SharedKey.interstitialDay) !=
            _dayKey(day)) {
      return 0;
    }
    return _sharedPreferences.getInt(SharedKey.interstitialDayCount) ?? 0;
  }

  static Future<void> recordInterstitialShown(DateTime day) async {
    final count = getInterstitialCountFor(day) + 1;
    await _sharedPreferences.setString(SharedKey.interstitialDay, _dayKey(day));
    await _sharedPreferences.setInt(SharedKey.interstitialDayCount, count);
  }

  // Active Ad Showing Tracking (To detect if app was closed/killed while an ad was displayed)
  static bool get getIsActiveAdShowing =>
      _sharedPreferences.getBool(SharedKey.activeAdShowing) ?? false;

  static String get getActiveAdType =>
      _sharedPreferences.getString(SharedKey.activeAdType) ?? '';

  static String get getActiveAdScreen =>
      _sharedPreferences.getString(SharedKey.activeAdScreen) ?? '';

  static int get getActiveAdStartTime =>
      _sharedPreferences.getInt(SharedKey.activeAdStartTime) ?? 0;

  static String get getActiveAdUnitId =>
      _sharedPreferences.getString(SharedKey.activeAdUnitId) ?? '';

  static Future<void> markAdShowing({
    required String adType,
    required String screenName,
    required String unitId,
  }) async {
    await _sharedPreferences.setBool(SharedKey.activeAdShowing, true);
    await _sharedPreferences.setString(SharedKey.activeAdType, adType);
    await _sharedPreferences.setString(SharedKey.activeAdScreen, screenName);
    await _sharedPreferences.setInt(
        SharedKey.activeAdStartTime, DateTime.now().millisecondsSinceEpoch);
    await _sharedPreferences.setString(SharedKey.activeAdUnitId, unitId);
  }

  static Future<void> markAdDismissed() async {
    await _sharedPreferences.setBool(SharedKey.activeAdShowing, false);
    await _sharedPreferences.remove(SharedKey.activeAdType);
    await _sharedPreferences.remove(SharedKey.activeAdScreen);
    await _sharedPreferences.remove(SharedKey.activeAdStartTime);
    await _sharedPreferences.remove(SharedKey.activeAdUnitId);
  }

  static Future<bool> clear() {
    return _sharedPreferences.clear();
  }
}

class SharedKey {
  static String lockoutBootCount = 'lockoutBootCount';
  static String backupPassword = 'backupPassword';
  static String password = "password";
  static String isLogin = "isLogin";
  static String pass = "pass";
  static String sec = 'sec';
  static String isAutoLockEnabled = 'isAutoLockEnabled';
  static String language = 'language';
  static String themeMode = 'themeMode';
  static String appThemeMode = 'appThemeMode';
  static String accentColorValue = 'accentColorValue';
  static String customBgColorValue = 'customBgColorValue';
  static String customCardColorValue = 'customCardColorValue';
  static String customTextColorValue = 'customTextColorValue';
  static String textScaleFactor = 'textScaleFactor';
  static String fontStyleKey = 'fontStyleKey';
  static String isGridView = 'isGridView';
  static String isBiometric = 'isBiometric';
  static String biometricSuggestionDismissed = 'biometricSuggestionDismissed';
  static String biometricBannerDismissed = 'biometricBannerDismissed';
  static String isScreenSecurity = 'isScreenSecurity';
  static String favoriteTitleIds = 'favoriteTitleIds';
  static String autoClearSec = 'autoClearSec';
  static String appLaunchCount = 'appLaunchCount';
  static String isOnboardingDone = 'isOnboardingDone';
  static String acceptedPolicyVersion = 'acceptedPolicyVersion';
  static String assistantAllowed = 'assistantAllowed';
  static String assistantButtonLeft = 'assistantButtonLeft';
  static String assistantButtonPlace = 'assistantButtonPlace';
  static String isHomeCoachDone = 'isHomeCoachDone';
  static String lastBackupTest = 'lastBackupTest';
  static String lostPhonePlan = 'lostPhonePlan';
  static String numberChange = 'numberChange';
  static String networkLog = 'networkLog';
  static String adBlockerNoticed = 'adBlockerNoticed';
  static String serverConfig = 'serverConfig';
  static String premiumActive = 'premiumActive';
  static String premiumReported = 'premiumReported';
  static String premiumStatus = 'premiumStatus';
  static String installId = 'installId';
  static String moduleUse = 'moduleUse';
  static String adClicks = 'adClicks';
  static String paywallShownAt = 'paywallShownAt';
  static String ratingVisits = 'ratingVisits';
  static String ratingAskedAt = 'ratingAskedAt';
  static String testPurchase = 'testPurchase';
  static String simpleMode = 'simpleMode';
  static String simpleVeryBig = 'simpleVeryBig';
  static String simpleHideEdit = 'simpleHideEdit';
  static String simpleScamWarning = 'simpleScamWarning';
  static String isQuickGuideDismissed = 'isQuickGuideDismissed';
  static String failedPinAttempts = 'failedPinAttempts';
  static String lockoutUntilTimestamp = 'lockoutUntilTimestamp';
  static String installSource = 'installSource';
  static String firstLaunchTimestamp = 'firstLaunchTimestamp';
  static String lastSessionTimestamp = 'lastSessionTimestamp';
  static String lastBackupTimestamp = 'lastBackupTimestamp';
  static String premiumThemesUnlockedUntil = 'premiumThemesUnlockedUntil';
  static String lastAppOpenAdTimestamp = 'lastAppOpenAdTimestamp';
  static String appOpenDay = 'appOpenDay';
  static String appOpenDayCount = 'appOpenDayCount';
  static String lastFullScreenAdTimestamp = 'lastFullScreenAdTimestamp';
  static String interstitialDay = 'interstitialDay';
  static String interstitialDayCount = 'interstitialDayCount';
  static String activeAdShowing = 'activeAdShowing';
  static String activeAdType = 'activeAdType';
  static String activeAdScreen = 'activeAdScreen';
  static String activeAdStartTime = 'activeAdStartTime';
  static String activeAdUnitId = 'activeAdUnitId';
}
