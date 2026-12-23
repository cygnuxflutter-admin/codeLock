import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class CodeLockColor {
  static bool isDark = false;

  // Dynamic customization overrides (managed by ThemeController)
  static Color _accentColor = const Color(0xFF00D285);
  static Color? _customBgColor;
  static Color? _customCardColor;
  static Color? _customTextColor;

  /// Applies the active theme mode and custom color overrides synchronously.
  static void applyTheme({
    required bool dark,
    required Color accent,
    Color? bg,
    Color? card,
    Color? text,
  }) {
    isDark = dark;
    _accentColor = accent;
    _customBgColor = bg;
    _customCardColor = card;
    _customTextColor = text;
  }

  static const SystemUiOverlayStyle lightSystemUiOverlayStyle =
      SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Color(0xFFF5F7FA),
    systemNavigationBarIconBrightness: Brightness.dark,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarContrastEnforced: false,
  );

  static SystemUiOverlayStyle get darkSystemUiOverlayStyle {
    final navColor = _customBgColor != null
        ? bgGradientEnd
        : const Color(0xFF0B1626);
    return SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: navColor,
      systemNavigationBarIconBrightness: Brightness.light,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarContrastEnforced: false,
    );
  }

  static SystemUiOverlayStyle get currentSystemUiOverlayStyle {
    if (isDark) return darkSystemUiOverlayStyle;
    if (_customBgColor != null) {
      return lightSystemUiOverlayStyle.copyWith(
        systemNavigationBarColor: bgGradientEnd,
      );
    }
    return lightSystemUiOverlayStyle;
  }

  static Color _shiftLightness(Color base, double delta) {
    final hsl = HSLColor.fromColor(base);
    final next = (hsl.lightness + delta).clamp(0.0, 1.0);
    return hsl.withLightness(next).toColor();
  }

  /// CodeLock's brand green, tuned for the surface it sits on. The bright green
  /// only reaches about 2:1 on white, so light screens use a deeper one.
  static const Color brandGreen = Color(0xFF00D285);
  static const Color brandGreenOnLight = Color(0xFF00805A);

  static Color resolveAccent(Color accent, {required bool dark}) =>
      !dark && accent.toARGB32() == brandGreen.toARGB32()
          ? brandGreenOnLight
          : accent;

  // Brand & Customizable Accent Palette
  static Color get accentVibrant => resolveAccent(_accentColor, dark: isDark);

  static Color get accentGradientStart {
    if (_accentColor.toARGB32() == 0xFF00D285) {
      return const Color(0xFF00855D);
    }
    return _shiftLightness(_accentColor, 0.06);
  }

  static Color get accentGradientEnd {
    if (_accentColor.toARGB32() == 0xFF00D285) {
      return const Color(0xFF007A55);
    }
    return _shiftLightness(_accentColor, -0.09);
  }

  // Status and category accents: brighter on dark, deeper on light, so labels
  // set in these colours stay readable in both modes.
  static Color _tone(int dark, int light) => Color(isDark ? dark : light);
  static Color get accentSecondary => _tone(0xFF38BDD8, 0xFF0E7490);
  static Color get accentCyan => accentSecondary;
  static Color get accentTeal => _tone(0xFF2DD4BF, 0xFF0F766E);
  static Color get accentAmber => _tone(0xFFFFB020, 0xFFB45309);
  static Color get accentRose => _tone(0xFFFF7A7C, 0xFFD92D3A);
  static Color get accentPurple => _tone(0xFFA78BFA, 0xFF7C3AED);
  static Color get accentBlue => _tone(0xFF60A5FA, 0xFF2563EB);

  // Background Gradients (Dynamic Light / Dark / Custom)
  static Color get bgGradientStart {
    if (_customBgColor != null) return _customBgColor!;
    return isDark ? const Color(0xFF0B1626) : const Color(0xFFF5F7FA);
  }

  static Color get bgGradientEnd {
    if (_customBgColor != null) {
      return _shiftLightness(_customBgColor!, isDark ? 0.05 : -0.05);
    }
    return isDark ? const Color(0xFF0B1626) : const Color(0xFFF5F7FA);
  }

  // Glass & Card Surfaces
  static Color get glassBg {
    if (_customCardColor != null) return _customCardColor!;
    return isDark
        ? const Color(0xFF132238)
        : Colors.white;
  }

  static Color get glassBorder {
    if (_customCardColor != null) {
      final cardIsDark =
          ThemeData.estimateBrightnessForColor(_customCardColor!) ==
              Brightness.dark;
      return cardIsDark
          ? Colors.white.withValues(alpha: 0.14)
          : Colors.black.withValues(alpha: 0.09);
    }
    return isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFFE3E8EF);
  }

  static Color get cardGradientStart {
    if (_customCardColor != null) return _customCardColor!;
    return isDark ? const Color(0xFF132238) : Colors.white;
  }

  static Color get cardGradientEnd {
    if (_customCardColor != null) {
      final cardIsDark =
          ThemeData.estimateBrightnessForColor(_customCardColor!) ==
              Brightness.dark;
      return _shiftLightness(_customCardColor!, cardIsDark ? -0.03 : -0.025);
    }
    return isDark ? const Color(0xFF132238) : Colors.white;
  }

  // Original & Compatibility Colors
  static Color get darkblue =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  static Color get blue => accentVibrant;

  // Primary foreground / text color used across screens
  static Color get white {
    if (_customTextColor != null) return _customTextColor!;
    return isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
  }

  static Color get red => accentRose;
  static Color get black => isDark ? const Color(0xFF0B1120) : Colors.white;
  static Color get dropdown =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  static Color get grey => Colors.grey;
  static Color get gray =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color get homelist =>
      isDark ? const Color(0xFF182238) : Colors.white;
  static Color get homelistback =>
      isDark ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9);
  static Color get homeback =>
      isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0);
  static Color get listiconcolor =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color get hinttext {
    if (_customTextColor != null) {
      return _customTextColor!.withValues(alpha: 0.55);
    }
    return isDark ? const Color(0xFF8595AB) : const Color(0xFF64748B);
  }

  static Color get infoText {
    if (_customTextColor != null) {
      return _customTextColor!.withValues(alpha: 0.72);
    }
    return isDark ? const Color(0xFFA9B8CC) : const Color(0xFF475569);
  }

  static Color get ccwhite =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color get checkBox =>
      isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
  static Color get green => accentVibrant;
  static Color get black87 => isDark ? Colors.white70 : Colors.black87;
}
