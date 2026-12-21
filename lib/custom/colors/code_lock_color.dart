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
    systemNavigationBarColor: Color(0xFFEAEFF7),
    systemNavigationBarIconBrightness: Brightness.dark,
    systemStatusBarContrastEnforced: false,
    systemNavigationBarContrastEnforced: false,
  );

  static SystemUiOverlayStyle get darkSystemUiOverlayStyle {
    final navColor = _customBgColor != null
        ? bgGradientEnd
        : const Color(0xFF0B1120);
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

  // Brand & Customizable Accent Palette
  static Color get accentVibrant => _accentColor;

  static Color get accentGradientStart {
    if (_accentColor.toARGB32() == 0xFF00D285) {
      return const Color(0xFF00E599);
    }
    return _shiftLightness(_accentColor, 0.06);
  }

  static Color get accentGradientEnd {
    if (_accentColor.toARGB32() == 0xFF00D285) {
      return const Color(0xFF00A86B);
    }
    return _shiftLightness(_accentColor, -0.09);
  }

  static Color get accentSecondary => const Color(0xFF06B6D4);
  static Color get accentCyan => const Color(0xFF06B6D4);
  static Color get accentTeal => const Color(0xFF14B8A6);
  static Color get accentAmber => const Color(0xFFFFB020);
  static Color get accentRose => const Color(0xFFFF4D4F);
  static Color get accentPurple => const Color(0xFF8B5CF6);
  static Color get accentBlue => const Color(0xFF3B82F6);

  // Background Gradients (Dynamic Light / Dark / Custom)
  static Color get bgGradientStart {
    if (_customBgColor != null) return _customBgColor!;
    return isDark ? const Color(0xFF0B1120) : const Color(0xFFF6F8FC);
  }

  static Color get bgGradientEnd {
    if (_customBgColor != null) {
      return _shiftLightness(_customBgColor!, isDark ? 0.05 : -0.05);
    }
    return isDark ? const Color(0xFF131C31) : const Color(0xFFEAEFF7);
  }

  // Glass & Card Surfaces
  static Color get glassBg {
    if (_customCardColor != null) return _customCardColor!;
    return isDark
        ? const Color(0xFF162033).withValues(alpha: 0.92)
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
        ? Colors.white.withValues(alpha: 0.12)
        : const Color(0xFFE2E8F0);
  }

  static Color get cardGradientStart {
    if (_customCardColor != null) return _customCardColor!;
    return isDark ? const Color(0xFF182238) : Colors.white;
  }

  static Color get cardGradientEnd {
    if (_customCardColor != null) {
      final cardIsDark =
          ThemeData.estimateBrightnessForColor(_customCardColor!) ==
              Brightness.dark;
      return _shiftLightness(_customCardColor!, cardIsDark ? -0.03 : -0.025);
    }
    return isDark ? const Color(0xFF121A2D) : const Color(0xFFF8FAFC);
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

  static Color get red => const Color(0xFFFF4D4F);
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
    return isDark ? const Color(0xFF64748B) : const Color(0xFF94A3B8);
  }

  static Color get infoText {
    if (_customTextColor != null) {
      return _customTextColor!.withValues(alpha: 0.72);
    }
    return isDark ? const Color(0xFF94A3B8) : const Color(0xFF475569);
  }

  static Color get ccwhite =>
      isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
  static Color get checkBox =>
      isDark ? const Color(0xFF334155) : const Color(0xFFCBD5E1);
  static Color get green => accentVibrant;
  static Color get black87 => isDark ? Colors.white70 : Colors.black87;
}
