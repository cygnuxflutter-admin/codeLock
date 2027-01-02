import 'dart:math' as math;
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

enum AppThemeModeOption { light, dark, system }

enum AppFontStyleOption { systemDefault, rounded, monospace, serif }

class ThemeColorPreset {
  final String name;
  final Color color;

  const ThemeColorPreset({required this.name, required this.color});
}

/// Centralized reactive controller managing Theme Mode, Custom Colors,
/// and Global Text Customization (size, font style, and text color).
class ThemeController extends GetxController with WidgetsBindingObserver {
  ThemeController._internal();

  static ThemeController get instance {
    if (Get.isRegistered<ThemeController>()) {
      return Get.find<ThemeController>();
    }
    return Get.put<ThemeController>(ThemeController._internal(), permanent: true);
  }

  static const Color defaultAccentColor = Color(0xFF00D285);
  static const double minTextScale = 0.85;
  static const double maxTextScale = 1.30;
  static const int freeAccentPresetCount = 3;
  static const int freeBackgroundPresetCount = 2;
  static const int freeCardPresetCount = 2;
  static const int freeTextPresetCount = 2;
  static const Duration proThemeUnlockDuration = Duration(days: 7);

  static const List<ThemeColorPreset> accentPresets = [
    ThemeColorPreset(name: 'Cyber Emerald', color: Color(0xFF00D285)),
    ThemeColorPreset(name: 'Indigo', color: Color(0xFF4F46E5)),
    ThemeColorPreset(name: 'Ocean Cyan', color: Color(0xFF06B6D4)),
    ThemeColorPreset(name: 'Royal Purple', color: Color(0xFF8B5CF6)),
    ThemeColorPreset(name: 'Sunset Amber', color: Color(0xFFFFB020)),
    ThemeColorPreset(name: 'Crimson Rose', color: Color(0xFFFF4D4F)),
    ThemeColorPreset(name: 'Cobalt Blue', color: Color(0xFF3B82F6)),
    ThemeColorPreset(name: 'Teal Mint', color: Color(0xFF14B8A6)),
  ];

  static const List<ThemeColorPreset> backgroundPresets = [
    ThemeColorPreset(name: 'Pearl Mist', color: Color(0xFFF6F8FC)),
    ThemeColorPreset(name: 'Mint Ice', color: Color(0xFFECFDF5)),
    ThemeColorPreset(name: 'Lavender Air', color: Color(0xFFF5F3FF)),
    ThemeColorPreset(name: 'Warm Ivory', color: Color(0xFFFFFBEB)),
    ThemeColorPreset(name: 'Deep Midnight', color: Color(0xFF0B1120)),
    ThemeColorPreset(name: 'Pure AMOLED', color: Color(0xFF000000)),
    ThemeColorPreset(name: 'Obsidian Mint', color: Color(0xFF071A15)),
    ThemeColorPreset(name: 'Royal Plum', color: Color(0xFF151029)),
  ];

  static const List<ThemeColorPreset> cardPresets = [
    ThemeColorPreset(name: 'Pure White', color: Color(0xFFFFFFFF)),
    ThemeColorPreset(name: 'Cool Frosted', color: Color(0xFFF1F5F9)),
    ThemeColorPreset(name: 'Warm Cream', color: Color(0xFFFFFDF7)),
    ThemeColorPreset(name: 'Slate Glass', color: Color(0xFF182238)),
    ThemeColorPreset(name: 'Charcoal Card', color: Color(0xFF111827)),
    ThemeColorPreset(name: 'Dark Indigo', color: Color(0xFF1E1B4B)),
  ];

  static const List<ThemeColorPreset> textPresets = [
    ThemeColorPreset(name: 'Deep Slate', color: Color(0xFF0F172A)),
    ThemeColorPreset(name: 'Soft White', color: Color(0xFFF8FAFC)),
    ThemeColorPreset(name: 'Cool Graphite', color: Color(0xFF334155)),
    ThemeColorPreset(name: 'Emerald Ink', color: Color(0xFF065F46)),
    ThemeColorPreset(name: 'Cyan Ice', color: Color(0xFF67E8F9)),
    ThemeColorPreset(name: 'Warm Gold', color: Color(0xFFFDE68A)),
  ];

  final Rx<AppThemeModeOption> themeMode = AppThemeModeOption.light.obs;
  final Rx<Color> accentColor = defaultAccentColor.obs;
  final Rxn<Color> customBgColor = Rxn<Color>();
  final Rxn<Color> customCardColor = Rxn<Color>();
  final Rxn<Color> customTextColor = Rxn<Color>();
  final RxDouble textScale = 1.0.obs;
  final Rx<AppFontStyleOption> fontStyle = AppFontStyleOption.systemDefault.obs;
  final RxInt themeVersion = 0.obs;
  final RxInt proThemesUnlockedUntilMs = 0.obs;

  DateTime Function() nowProvider = DateTime.now;

  bool _initialized = false;

  /// Loads persisted theme and text preferences and applies them immediately.
  void init() {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);

    themeMode.value = _parseThemeMode(LocalData.getThemeMode);

    final int? savedAccent = LocalData.getAccentColorValue;
    accentColor.value =
        savedAccent != null ? Color(savedAccent) : defaultAccentColor;

    final int? savedBg = LocalData.getCustomBgColorValue;
    customBgColor.value = savedBg != null ? Color(savedBg) : null;

    final int? savedCard = LocalData.getCustomCardColorValue;
    customCardColor.value = savedCard != null ? Color(savedCard) : null;

    final int? savedText = LocalData.getCustomTextColorValue;
    customTextColor.value = savedText != null ? Color(savedText) : null;

    textScale.value =
        LocalData.getTextScaleFactor.clamp(minTextScale, maxTextScale);
    fontStyle.value = _parseFontStyle(LocalData.getFontStyleKey);
    proThemesUnlockedUntilMs.value = LocalData.getPremiumThemesUnlockedUntil;

    _syncPaletteAndSystemBars();
  }

  @override
  void onClose() {
    if (_initialized) {
      WidgetsBinding.instance.removeObserver(this);
    }
    super.onClose();
  }

  @override
  void didChangePlatformBrightness() {
    if (themeMode.value == AppThemeModeOption.system) {
      _applyAndNotify(persist: false);
    }
  }

  bool get isDark {
    if (customBgColor.value != null) {
      return ThemeData.estimateBrightnessForColor(customBgColor.value!) ==
          Brightness.dark;
    }
    switch (themeMode.value) {
      case AppThemeModeOption.light:
        return false;
      case AppThemeModeOption.dark:
        return true;
      case AppThemeModeOption.system:
        return WidgetsBinding.instance.platformDispatcher.platformBrightness ==
            Brightness.dark;
    }
  }

  ThemeMode get flutterThemeMode {
    switch (themeMode.value) {
      case AppThemeModeOption.light:
        return ThemeMode.light;
      case AppThemeModeOption.dark:
        return ThemeMode.dark;
      case AppThemeModeOption.system:
        return ThemeMode.system;
    }
  }

  String get modeSummary {
    switch (themeMode.value) {
      case AppThemeModeOption.light:
        return 'Light';
      case AppThemeModeOption.dark:
        return 'Dark';
      case AppThemeModeOption.system:
        return 'System';
    }
  }

  String get fontLabel => fontStyleLabel(fontStyle.value);

  String get textScalePercentLabel => '${(textScale.value * 100).round()}%';

  static String fontStyleLabel(AppFontStyleOption option) {
    switch (option) {
      case AppFontStyleOption.systemDefault:
        return 'System Clean';
      case AppFontStyleOption.rounded:
        return 'Modern Smooth';
      case AppFontStyleOption.monospace:
        return 'Vault Mono';
      case AppFontStyleOption.serif:
        return 'Classic Serif';
    }
  }

  static String fontStyleSubtitle(AppFontStyleOption option) {
    switch (option) {
      case AppFontStyleOption.systemDefault:
        return 'Crisp default sans-serif';
      case AppFontStyleOption.rounded:
        return 'Friendly medium geometric';
      case AppFontStyleOption.monospace:
        return 'Fixed-width security style';
      case AppFontStyleOption.serif:
        return 'Editorial classic look';
    }
  }

  static String? fontFamilyFor(AppFontStyleOption option) {
    switch (option) {
      case AppFontStyleOption.systemDefault:
        return null;
      case AppFontStyleOption.rounded:
        return 'sans-serif-medium';
      case AppFontStyleOption.monospace:
        return 'monospace';
      case AppFontStyleOption.serif:
        return 'serif';
    }
  }

  static List<String>? fontFallbackFor(AppFontStyleOption option) {
    switch (option) {
      case AppFontStyleOption.systemDefault:
        return null;
      case AppFontStyleOption.rounded:
        return const ['.SF UI Rounded', 'SF Pro Rounded', 'sans-serif'];
      case AppFontStyleOption.monospace:
        return const ['Menlo', 'Courier New', 'monospace'];
      case AppFontStyleOption.serif:
        return const ['Georgia', 'Times New Roman', 'serif'];
    }
  }

  String? get resolvedFontFamily => fontFamilyFor(fontStyle.value);
  List<String>? get resolvedFontFallback => fontFallbackFor(fontStyle.value);

  Color get effectiveBackgroundColor => CodeLockColor.bgGradientStart;
  Color get effectiveCardColor => CodeLockColor.cardGradientStart;
  Color get effectiveTextColor => CodeLockColor.white;

  Color get onAccentColor =>
      ThemeData.estimateBrightnessForColor(CodeLockColor.accentVibrant) ==
              Brightness.dark
          ? Colors.white
          : const Color(0xFF0F172A);

  /// Text colour for surfaces filled with the accent gradient.
  Color get onAccentGradientColor =>
      contrastRatio(Colors.white, CodeLockColor.accentGradientEnd) >= 3
          ? Colors.white
          : const Color(0xFF0F172A);

  bool get hasCustomOverrides =>
      themeMode.value != AppThemeModeOption.light ||
      accentColor.value.toARGB32() != defaultAccentColor.toARGB32() ||
      customBgColor.value != null ||
      customCardColor.value != null ||
      customTextColor.value != null ||
      (textScale.value - 1.0).abs() > 0.005 ||
      fontStyle.value != AppFontStyleOption.systemDefault;

  /// Computes WCAG 2.1 contrast ratio between foreground and background colors.
  static double contrastRatio(Color foreground, Color background) {
    final l1 = foreground.computeLuminance();
    final l2 = background.computeLuminance();
    final lighter = math.max(l1, l2);
    final darker = math.min(l1, l2);
    return (lighter + 0.05) / (darker + 0.05);
  }

  double get textBackgroundContrast =>
      contrastRatio(effectiveTextColor, effectiveBackgroundColor);

  double get textCardContrast =>
      contrastRatio(effectiveTextColor, effectiveCardColor);

  double get minActiveTextContrast =>
      math.min(textBackgroundContrast, textCardContrast);

  bool get isProThemesUnlocked =>
      PremiumService.instance.isActive.value ||
      proThemesUnlockedUntilMs.value > nowProvider().millisecondsSinceEpoch;

  Duration get proThemesRemaining {
    final diffMs =
        proThemesUnlockedUntilMs.value - nowProvider().millisecondsSinceEpoch;
    if (diffMs <= 0) return Duration.zero;
    return Duration(milliseconds: diffMs);
  }

  String get proThemesRemainingLabel {
    final rem = proThemesRemaining;
    if (rem <= Duration.zero) return '';
    if (rem.inDays >= 1) {
      // Rounded up, so a fresh 7 day unlock reads 7d and not 6d.
      return '${(rem.inMinutes / Duration.minutesPerDay).ceil()}d left';
    }
    final hours = math.max(1, rem.inHours);
    return '${hours}h left';
  }

  bool isAccentPresetLocked(int index) =>
      !isProThemesUnlocked && index >= freeAccentPresetCount;

  bool isBgPresetLocked(int index) =>
      !isProThemesUnlocked && index >= freeBackgroundPresetCount;

  bool isCardPresetLocked(int index) =>
      !isProThemesUnlocked && index >= freeCardPresetCount;

  bool isTextPresetLocked(int index) =>
      !isProThemesUnlocked && index >= freeTextPresetCount;

  bool get isCustomPickerLocked => !isProThemesUnlocked;

  Future<void> unlockProThemes({
    Duration duration = proThemeUnlockDuration,
  }) async {
    final untilMs = nowProvider().add(duration).millisecondsSinceEpoch;
    proThemesUnlockedUntilMs.value = untilMs;
    await LocalData.setPremiumThemesUnlockedUntil(untilMs);
    themeVersion.value++;
    update();
  }

  @visibleForTesting
  Future<void> resetProUnlockForTesting() async {
    proThemesUnlockedUntilMs.value = 0;
    await LocalData.setPremiumThemesUnlockedUntil(0);
    themeVersion.value++;
    update();
  }

  Future<void> setThemeMode(AppThemeModeOption mode) async {
    themeMode.value = mode;
    await _applyAndNotify();
  }

  Future<void> setAccentColor(Color color) async {
    accentColor.value = color.withValues(alpha: 1.0);
    await _applyAndNotify();
  }

  Future<void> setCustomBgColor(Color? color) async {
    customBgColor.value = color?.withValues(alpha: 1.0);
    await _applyAndNotify();
  }

  Future<void> setCustomCardColor(Color? color) async {
    customCardColor.value = color?.withValues(alpha: 1.0);
    await _applyAndNotify();
  }

  Future<void> setCustomTextColor(Color? color) async {
    customTextColor.value = color?.withValues(alpha: 1.0);
    await _applyAndNotify();
  }

  Future<void> setTextScale(double scale, {bool persist = true}) async {
    textScale.value = scale.clamp(minTextScale, maxTextScale);
    await _applyAndNotify(persist: persist);
  }

  Future<void> setFontStyle(AppFontStyleOption style) async {
    fontStyle.value = style;
    await _applyAndNotify();
  }

  Future<void> resetToDefault() async {
    themeMode.value = AppThemeModeOption.light;
    accentColor.value = defaultAccentColor;
    customBgColor.value = null;
    customCardColor.value = null;
    customTextColor.value = null;
    textScale.value = 1.0;
    fontStyle.value = AppFontStyleOption.systemDefault;
    await _applyAndNotify();
  }

  void _syncPaletteAndSystemBars() {
    CodeLockColor.applyTheme(
      dark: isDark,
      accent: accentColor.value,
      bg: customBgColor.value,
      card: customCardColor.value,
      text: customTextColor.value,
    );
    SystemChrome.setSystemUIOverlayStyle(
      CodeLockColor.currentSystemUiOverlayStyle,
    );
  }

  Future<void> _applyAndNotify({bool persist = true}) async {
    _syncPaletteAndSystemBars();

    if (persist) {
      await LocalData.setThemeMode(_serializeThemeMode(themeMode.value));
      await LocalData.setAccentColorValue(accentColor.value.toARGB32());
      await LocalData.setCustomBgColorValue(customBgColor.value?.toARGB32());
      await LocalData.setCustomCardColorValue(
          customCardColor.value?.toARGB32());
      await LocalData.setCustomTextColorValue(
          customTextColor.value?.toARGB32());
      await LocalData.setTextScaleFactor(textScale.value);
      await LocalData.setFontStyleKey(_serializeFontStyle(fontStyle.value));
    }

    themeVersion.value++;
    update();

    if (Get.key.currentState != null) {
      Get.changeThemeMode(flutterThemeMode);
      Get.changeTheme(buildThemeData());
    }
  }

  /// Builds the app ThemeData reflecting current dark/light mode, custom colors,
  /// and typography settings.
  ThemeData buildThemeData({Brightness? brightnessOverride}) {
    final bool useDark = brightnessOverride != null
        ? brightnessOverride == Brightness.dark
        : isDark;
    final Brightness brightness =
        useDark ? Brightness.dark : Brightness.light;

    final Color bgColor = customBgColor.value ??
        (useDark ? const Color(0xFF0B1626) : const Color(0xFFF5F7FA));
    final Color cardColor = customCardColor.value ??
        (useDark ? const Color(0xFF132238) : Colors.white);
    final Color textColor = customTextColor.value ??
        (useDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A));

    final Color accent =
        CodeLockColor.resolveAccent(accentColor.value, dark: useDark);

    final baseTheme = useDark ? ThemeData.dark() : ThemeData.light();
    final String? family = resolvedFontFamily;
    final List<String>? fallback = resolvedFontFallback;

    final TextTheme styledTextTheme = baseTheme.textTheme
        .apply(
          fontFamily: family,
          fontFamilyFallback: fallback,
          bodyColor: textColor,
          displayColor: textColor,
        );

    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: bgColor,
      primaryColor: accent,
      fontFamily: family,
      fontFamilyFallback: fallback,
      textTheme: styledTextTheme,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: brightness,
        primary: accent,
        surface: cardColor,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: accent,
        linearTrackColor: textColor.withValues(alpha: 0.10),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: accent,
        selectionHandleColor: accent,
        selectionColor: accent.withValues(alpha: 0.24),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      // Keeps popups a readable width on tablets and open folding phones.
      dialogTheme: const DialogThemeData(
        constraints: BoxConstraints(minWidth: 280, maxWidth: 460),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: textColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        systemOverlayStyle: useDark
            ? CodeLockColor.darkSystemUiOverlayStyle
            : CodeLockColor.lightSystemUiOverlayStyle,
      ),
    );
  }

  static AppThemeModeOption _parseThemeMode(String raw) {
    switch (raw) {
      case 'dark':
        return AppThemeModeOption.dark;
      case 'system':
        return AppThemeModeOption.system;
      case 'light':
      default:
        return AppThemeModeOption.light;
    }
  }

  static String _serializeThemeMode(AppThemeModeOption mode) {
    switch (mode) {
      case AppThemeModeOption.light:
        return 'light';
      case AppThemeModeOption.dark:
        return 'dark';
      case AppThemeModeOption.system:
        return 'system';
    }
  }

  static AppFontStyleOption _parseFontStyle(String raw) {
    switch (raw) {
      case 'rounded':
        return AppFontStyleOption.rounded;
      case 'monospace':
        return AppFontStyleOption.monospace;
      case 'serif':
        return AppFontStyleOption.serif;
      case 'default':
      default:
        return AppFontStyleOption.systemDefault;
    }
  }

  static String _serializeFontStyle(AppFontStyleOption style) {
    switch (style) {
      case AppFontStyleOption.systemDefault:
        return 'default';
      case AppFontStyleOption.rounded:
        return 'rounded';
      case AppFontStyleOption.monospace:
        return 'monospace';
      case AppFontStyleOption.serif:
        return 'serif';
    }
  }

  static String colorToHex(Color color) {
    final hex = color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
    return '#${hex.substring(2)}';
  }
}
