import 'dart:math' as math;
import 'package:flutter/material.dart';

extension HeightWidth on BuildContext {
  double get getHeight => MediaQuery.of(this).size.height;

  double get getWidth => MediaQuery.of(this).size.width;
}

/// Shared responsive layout helpers across mobile, tablet, and web viewports.
class ResponsiveLayout {
  const ResponsiveLayout._();

  static const double compactMobileBreakpoint = 360.0;
  static const double tabletBreakpoint = 600.0;
  static const double desktopBreakpoint = 960.0;

  /// Horizontal padding that keeps [minPadding] on mobile and centers content
  /// inside [maxWidth] on wide tablet/desktop web screens.
  static double contentHorizontalPadding(
    double viewportWidth, {
    double maxWidth = 760.0,
    double minPadding = 20.0,
  }) {
    final extra = (viewportWidth - maxWidth) / 2;
    return math.max(minPadding, extra);
  }

  /// Responsive column count for the Home category Bento Grid.
  static int gridColumns(double viewportWidth) {
    if (viewportWidth >= 960.0) return 4;
    if (viewportWidth >= 600.0) return 3;
    return 2;
  }

  /// Fixed sensible card height so grid cards neither overflow on 320px phones
  /// nor stretch into oversized squares on wide desktop web viewports.
  static double gridCardExtent(double viewportWidth) {
    if (viewportWidth < compactMobileBreakpoint) return 146.0;
    if (viewportWidth >= tabletBreakpoint) return 160.0;
    return 154.0;
  }

  /// Bounded width for OTP/Passcode input rows across narrow phones and wide web.
  static double otpContainerWidth(
    double viewportWidth, {
    double horizontalMargin = 50.0,
    double maxWidth = 340.0,
  }) {
    return math.max(220.0, math.min(viewportWidth - horizontalMargin, maxWidth));
  }

  /// Responsive per-box width inside a 4-digit OTP input row.
  static double otpBoxWidth(
    double viewportWidth, {
    int length = 4,
    double horizontalMargin = 50.0,
    double maxContainerWidth = 340.0,
  }) {
    final total = otpContainerWidth(
      viewportWidth,
      horizontalMargin: horizontalMargin,
      maxWidth: maxContainerWidth,
    );
    return ((total - 36.0) / length).clamp(48.0, 64.0);
  }

  /// Responsive primary CTA button size bounded for both small phones and web.
  static Size clampedButtonSize(
    double viewportWidth, {
    double fraction = 0.78,
    double maxWidth = 340.0,
    double height = 54.0,
  }) {
    return Size(math.min(viewportWidth * fraction, maxWidth), height);
  }
}
