import 'dart:math' as math;

import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

/// Semantic visual category for styling Home dashboard cards.
enum CategoryCardKind {
  bank,
  creditCard,
  car,
  computer,
  license,
  passport,
  email,
  insurance,
  medical,
  tax,
  webLogin,
  login,
  general,
}

/// Visual theme specification resolved from a category's name and icon id.
class CategoryVisualSpec {
  final CategoryCardKind kind;
  final Color primary;
  final Color secondary;
  final IconData? vectorIcon;

  const CategoryVisualSpec({
    required this.kind,
    required this.primary,
    required this.secondary,
    this.vectorIcon,
  });

  static bool _containsWord(String text, String word) {
    final pattern = RegExp(
      '(^|[^a-z0-9])${RegExp.escape(word)}(\$|[^a-z0-9])',
    );
    return pattern.hasMatch(text);
  }

  static bool _matchesAny(
    String text, {
    List<String> substrings = const [],
    List<String> words = const [],
  }) {
    for (final s in substrings) {
      if (text.contains(s)) return true;
    }
    for (final w in words) {
      if (_containsWord(text, w)) return true;
    }
    return false;
  }

  /// Resolves the bespoke card UI style from [label] and optional [imgId].
  static CategoryVisualSpec resolve(String label, {String? imgId}) {
    final normalized = label.trim().toLowerCase();

    // Check specific identity/document categories before generic "card" matches.
    if (_matchesAny(
      normalized,
      substrings: const ['passport', 'travel doc'],
    )) {
      return _specFor(CategoryCardKind.passport, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const [
        'license',
        'licence',
        'driving',
        'aadhaar',
        'aadhar',
        'pan card',
        'id card',
        'identity',
        'document',
      ],
      words: const ['id', 'dl', 'voter', 'ssn'],
    )) {
      return _specFor(CategoryCardKind.license, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const [
        'credit',
        'debit',
        'mastercard',
        'rupay',
        'amex',
        'card',
      ],
      words: const ['visa', 'atm'],
    )) {
      return _specFor(CategoryCardKind.creditCard, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const ['email', 'e-mail', 'gmail', 'outlook', 'inbox'],
      words: const ['mail'],
    )) {
      return _specFor(CategoryCardKind.email, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const ['website', 'browser', 'domain', 'portal'],
      words: const ['web', 'url', 'site'],
    )) {
      return _specFor(CategoryCardKind.webLogin, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const [
        'bank',
        'saving',
        'checking',
        'finance',
        'ifsc',
        'iban'
      ],
      words: const ['upi', 'swift', 'vault'],
    )) {
      return _specFor(CategoryCardKind.bank, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const ['vehicle', 'scooter', 'garage', 'automobile'],
      words: const ['car', 'cars', 'auto', 'bike', 'bikes', 'motor'],
    )) {
      return _specFor(CategoryCardKind.car, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const [
        'computer',
        'laptop',
        'desktop',
        'server',
        'router',
        'network',
        'wi-fi'
      ],
      words: const ['pc', 'mac', 'wifi', 'tech', 'device'],
    )) {
      return _specFor(CategoryCardKind.computer, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const ['insurance', 'policy', 'assurance'],
      words: const ['claim', 'cover'],
    )) {
      return _specFor(CategoryCardKind.insurance, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const [
        'prescription',
        'medical',
        'medicine',
        'hospital',
        'clinic',
        'pharma',
      ],
      words: const ['health', 'doctor', 'rx'],
    )) {
      return _specFor(CategoryCardKind.medical, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const ['invoice', 'receipt', 'income'],
      words: const ['tax', 'taxes', 'gst', 'itr', 'bill', 'bills'],
    )) {
      return _specFor(CategoryCardKind.tax, normalized);
    }

    if (_matchesAny(
      normalized,
      substrings: const ['login', 'password', 'credential', 'social'],
      words: const ['pass', 'pin', '2fa', 'totp', 'auth'],
    )) {
      return _specFor(CategoryCardKind.login, normalized);
    }

    // Fallback to selected icon ID for custom/localized category names.
    switch (imgId) {
      case 'i1':
        return _specFor(CategoryCardKind.bank, normalized);
      case 'i2':
        return _specFor(CategoryCardKind.car, normalized);
      case 'i3':
        return _specFor(CategoryCardKind.insurance, normalized);
      case 'i4':
        return _specFor(CategoryCardKind.computer, normalized);
      case 'i5':
        return _specFor(CategoryCardKind.creditCard, normalized);
      case 'i6':
        return _specFor(CategoryCardKind.login, normalized);
      case 'i7':
        return _specFor(CategoryCardKind.webLogin, normalized);
      case 'i8':
        return _specFor(CategoryCardKind.license, normalized);
      case 'i9':
        return _specFor(CategoryCardKind.tax, normalized);
      default:
        return CategoryVisualSpec(
          kind: CategoryCardKind.general,
          primary: CodeLockColor.accentGradientEnd,
          secondary: CodeLockColor.accentSecondary,
        );
    }
  }

  static CategoryVisualSpec _specFor(
    CategoryCardKind kind,
    String normalizedLabel,
  ) {
    switch (kind) {
      case CategoryCardKind.bank:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.bank,
          primary: Color(0xFF059669),
          secondary: Color(0xFF0D9488),
          vectorIcon: Icons.account_balance_rounded,
        );
      case CategoryCardKind.creditCard:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.creditCard,
          primary: Color(0xFF2563EB),
          secondary: Color(0xFF4F46E5),
          vectorIcon: Icons.credit_card_rounded,
        );
      case CategoryCardKind.car:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.car,
          primary: Color(0xFFEA580C),
          secondary: Color(0xFFD97706),
          vectorIcon: Icons.directions_car_filled_rounded,
        );
      case CategoryCardKind.computer:
        final isWifi = normalizedLabel.contains('wifi') ||
            normalizedLabel.contains('wi-fi') ||
            normalizedLabel.contains('router');
        return CategoryVisualSpec(
          kind: CategoryCardKind.computer,
          primary: const Color(0xFF0284C7),
          secondary: const Color(0xFF06B6D4),
          vectorIcon: isWifi ? Icons.wifi_rounded : Icons.laptop_mac_rounded,
        );
      case CategoryCardKind.license:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.license,
          primary: Color(0xFF0F766E),
          secondary: Color(0xFF0891B2),
          vectorIcon: Icons.badge_rounded,
        );
      case CategoryCardKind.passport:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.passport,
          primary: Color(0xFF4338CA),
          secondary: Color(0xFF1E40AF),
          vectorIcon: Icons.public_rounded,
        );
      case CategoryCardKind.email:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.email,
          primary: Color(0xFF0284C7),
          secondary: Color(0xFF38BDF8),
          vectorIcon: Icons.mark_email_read_rounded,
        );
      case CategoryCardKind.insurance:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.insurance,
          primary: Color(0xFF7C3AED),
          secondary: Color(0xFF6366F1),
          vectorIcon: Icons.verified_user_rounded,
        );
      case CategoryCardKind.medical:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.medical,
          primary: Color(0xFFE11D48),
          secondary: Color(0xFFF43F5E),
          vectorIcon: Icons.medical_services_rounded,
        );
      case CategoryCardKind.tax:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.tax,
          primary: Color(0xFFB45309),
          secondary: Color(0xFFD97706),
          vectorIcon: Icons.receipt_long_rounded,
        );
      case CategoryCardKind.webLogin:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.webLogin,
          primary: Color(0xFF0D9488),
          secondary: Color(0xFF06B6D4),
          vectorIcon: Icons.language_rounded,
        );
      case CategoryCardKind.login:
        return const CategoryVisualSpec(
          kind: CategoryCardKind.login,
          primary: Color(0xFF4F46E5),
          secondary: Color(0xFF7C3AED),
          vectorIcon: Icons.vpn_key_rounded,
        );
      case CategoryCardKind.general:
        return CategoryVisualSpec(
          kind: CategoryCardKind.general,
          primary: CodeLockColor.accentVibrant,
          secondary: CodeLockColor.accentSecondary,
        );
    }
  }

  /// A payment card keeps its dark blue surface in both themes.
  bool get usesDarkPaymentSurface => kind == CategoryCardKind.creditCard;

  /// Resolves the light/dark surface and foreground palette for this category.
  CategoryCardPalette palette(bool isDark) =>
      CategoryCardPalette.from(this, isDark);

  /// Human-readable semantic card label for inside screen headers.
  String get typeLabel {
    switch (kind) {
      case CategoryCardKind.bank:
        return 'Bank Vault';
      case CategoryCardKind.creditCard:
        return 'Payment Card';
      case CategoryCardKind.car:
        return 'Vehicle Profile';
      case CategoryCardKind.computer:
        return vectorIcon == Icons.wifi_rounded
            ? 'Network & Wi-Fi'
            : 'Device & Tech';
      case CategoryCardKind.license:
        return 'ID & License';
      case CategoryCardKind.passport:
        return 'Passport ID';
      case CategoryCardKind.email:
        return 'Email Vault';
      case CategoryCardKind.insurance:
        return 'Insurance Policy';
      case CategoryCardKind.medical:
        return 'Medical & Rx';
      case CategoryCardKind.tax:
        return 'Tax & Billing';
      case CategoryCardKind.webLogin:
        return 'Web Login';
      case CategoryCardKind.login:
        return 'Credentials';
      case CategoryCardKind.general:
        return 'Private Vault';
    }
  }

  /// Entry banner label used when adding a new record inside this category.
  String get entryLabel => '$typeLabel Entry';
}

/// Resolved colors for a category card across Light and Dark themes.
class CategoryCardPalette {
  final List<Color> surfaceGradient;
  final Color borderColor;
  final Color shadowColor;
  final Color titleColor;
  final Color subtitleColor;
  final Color dotColor;
  final Color pillBg;
  final Color pillBorder;
  final Color pillFg;
  final Color chevronColor;
  final List<Color> badgeGradient;
  final Color? badgeBorder;
  final Color badgeShadow;

  const CategoryCardPalette({
    required this.surfaceGradient,
    required this.borderColor,
    required this.shadowColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.dotColor,
    required this.pillBg,
    required this.pillBorder,
    required this.pillFg,
    required this.chevronColor,
    required this.badgeGradient,
    required this.badgeBorder,
    required this.badgeShadow,
  });

  factory CategoryCardPalette.from(CategoryVisualSpec spec, bool isDark) {
    final fgTint =
        isDark ? Color.lerp(spec.primary, Colors.white, 0.36)! : spec.primary;

    // One quiet surface for every category. The icon carries the colour.
    return CategoryCardPalette(
      surfaceGradient: [CodeLockColor.glassBg, CodeLockColor.glassBg],
      borderColor: CodeLockColor.glassBorder,
      shadowColor: Colors.transparent,
      titleColor: CodeLockColor.white,
      subtitleColor: CodeLockColor.infoText,
      dotColor: fgTint,
      pillBg: spec.primary.withValues(alpha: isDark ? 0.20 : 0.10),
      pillBorder: Colors.transparent,
      pillFg: fgTint,
      chevronColor: CodeLockColor.hinttext,
      badgeGradient: [spec.primary, spec.primary],
      badgeBorder: null,
      badgeShadow: Colors.transparent,
    );
  }

  /// The colourful surface of the category cards on Home. Every category has its
  /// own tint, and a payment card looks like one.
  factory CategoryCardPalette.home(CategoryVisualSpec spec, bool isDark) {
    if (spec.usesDarkPaymentSurface) {
      return CategoryCardPalette(
        surfaceGradient: isDark
            ? const [Color(0xFF172554), Color(0xFF312E81)]
            : const [Color(0xFF1E3A8A), Color(0xFF312E81)],
        borderColor: const Color(0xFF60A5FA).withValues(alpha: 0.42),
        shadowColor: const Color(0xFF1E3A8A).withValues(alpha: 0.28),
        titleColor: Colors.white,
        subtitleColor: Colors.white.withValues(alpha: 0.78),
        dotColor: const Color(0xFFFBBF24),
        pillBg: Colors.white.withValues(alpha: 0.16),
        pillBorder: Colors.white.withValues(alpha: 0.28),
        pillFg: Colors.white,
        chevronColor: Colors.white.withValues(alpha: 0.65),
        badgeGradient: [
          Colors.white.withValues(alpha: 0.22),
          Colors.white.withValues(alpha: 0.08),
        ],
        badgeBorder: Colors.white.withValues(alpha: 0.30),
        badgeShadow: const Color(0xFF0F172A).withValues(alpha: 0.24),
      );
    }

    final fgTint =
        isDark ? Color.lerp(spec.primary, Colors.white, 0.36)! : spec.primary;

    final surfaceColors = isDark
        ? [
            Color.lerp(const Color(0xFF162033), spec.primary, 0.18)!,
            Color.lerp(const Color(0xFF0F172A), spec.secondary, 0.10)!,
          ]
        : [
            Color.lerp(Colors.white, spec.primary, 0.06)!,
            Color.lerp(Colors.white, spec.secondary, 0.12)!,
          ];

    return CategoryCardPalette(
      surfaceGradient: surfaceColors,
      borderColor: spec.primary.withValues(alpha: isDark ? 0.36 : 0.24),
      shadowColor: isDark
          ? Colors.black.withValues(alpha: 0.34)
          : spec.primary.withValues(alpha: 0.10),
      titleColor: CodeLockColor.white,
      subtitleColor: CodeLockColor.infoText,
      dotColor: fgTint,
      pillBg: spec.primary.withValues(alpha: isDark ? 0.20 : 0.11),
      pillBorder: spec.primary.withValues(alpha: isDark ? 0.38 : 0.26),
      pillFg: fgTint,
      chevronColor: CodeLockColor.white.withValues(alpha: 0.42),
      badgeGradient: [spec.primary, spec.secondary],
      badgeBorder: null,
      badgeShadow: spec.primary.withValues(alpha: 0.30),
    );
  }
}

/// Shared badge for a category icon across Home and inside screens.
class CategoryBadgeIcon extends StatelessWidget {
  const CategoryBadgeIcon({
    required this.spec,
    required this.palette,
    this.fallbackImage,
    this.fallbackIcon = Icons.lock_rounded,
    this.iconSize = 24,
    this.padding = 12,
    this.radius = 15,
    Key? key,
  }) : super(key: key);

  final CategoryVisualSpec spec;
  final CategoryCardPalette palette;
  final AssetImage? fallbackImage;
  final IconData fallbackIcon;
  final double iconSize;
  final double padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.badgeGradient,
        ),
        border: palette.badgeBorder != null
            ? Border.all(color: palette.badgeBorder!, width: 1.0)
            : null,
        boxShadow: [
          BoxShadow(
            color: palette.badgeShadow,
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: spec.vectorIcon != null
          ? Icon(
              spec.vectorIcon,
              size: iconSize,
              color: Colors.white,
            )
          : (fallbackImage != null
              ? Image(
                  height: iconSize,
                  width: iconSize,
                  color: Colors.white,
                  image: fallbackImage!,
                )
              : Icon(
                  fallbackIcon,
                  size: iconSize,
                  color: Colors.white,
                )),
    );
  }
}

/// Reusable themed banner/hero card displaying category-specific UI in inside screens.
class CategoryHeroCard extends StatelessWidget {
  const CategoryHeroCard({
    required this.categoryLabel,
    this.imgId,
    this.fallbackImage,
    this.eyebrow,
    required this.title,
    required this.subtitle,
    this.trailing,
    this.topRightBadge,
    this.margin = EdgeInsets.zero,
    this.padding = const EdgeInsets.all(18),
    this.titleFontSize = 18,
    Key? key,
  }) : super(key: key);

  final String categoryLabel;
  final String? imgId;
  final AssetImage? fallbackImage;
  final String? eyebrow;
  final String title;
  final String subtitle;
  final Widget? trailing;
  final Widget? topRightBadge;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;
  final double titleFontSize;

  @override
  Widget build(BuildContext context) {
    final isDark = CodeLockColor.isDark;
    final spec = CategoryVisualSpec.resolve(categoryLabel, imgId: imgId);
    final palette = spec.palette(isDark);

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: palette.surfaceGradient,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: palette.borderColor,
              width: 1.25,
            ),
          ),
          child: Stack(
            children: [
              Padding(
                padding: padding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (eyebrow != null || topRightBadge != null) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (eyebrow != null)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: palette.dotColor,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  eyebrow!,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0,
                                    color: palette.pillFg,
                                  ),
                                ),
                              ],
                            )
                          else
                            const SizedBox.shrink(),
                          if (topRightBadge != null) topRightBadge!,
                        ],
                      ),
                      const SizedBox(height: 10),
                    ],
                    Row(
                      children: [
                        CategoryBadgeIcon(
                          spec: spec,
                          palette: palette,
                          fallbackImage: fallbackImage,
                          iconSize: 26,
                          padding: 12,
                          radius: 16,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: titleFontSize,
                                  fontWeight: FontWeight.w800,
                                  color: palette.titleColor,
                                  letterSpacing: 0,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                subtitle,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: palette.subtitleColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (trailing != null) ...[
                          const SizedBox(width: 10),
                          trailing!,
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Widget _buildCategoryCountPill({
  required bool isLocked,
  required CategoryCardPalette palette,
  required IconData icon,
  required int count,
  required double iconSize,
  required double fontSize,
  required EdgeInsetsGeometry padding,
  required double radius,
}) {
  return Container(
    padding: padding,
    decoration: BoxDecoration(
      color: palette.pillBg,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: palette.pillBorder, width: 1),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isLocked)
          Icon(Icons.lock_rounded,
              key: const Key('category_lock'),
              size: iconSize + 5,
              color: palette.pillFg)
        else ...[
          Icon(icon, size: iconSize, color: palette.pillFg),
          const SizedBox(width: 4),
          Text(
            count.toString(),
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: fontSize,
              color: palette.pillFg,
            ),
          ),
        ],
      ],
    ),
  );
}

class Home_container extends StatelessWidget {
  const Home_container({
    required this.Label,
    required this.CountNo,
    required this.MenuIcon,
    this.imgId,
    this.isLocked = false,
    Key? key,
  }) : super(key: key);

  final String Label;
  final int CountNo;
  final AssetImage MenuIcon;
  final String? imgId;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final isDark = CodeLockColor.isDark;
    final spec = CategoryVisualSpec.resolve(Label, imgId: imgId);
    final palette = CategoryCardPalette.home(spec, isDark);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: palette.shadowColor,
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: palette.surfaceGradient,
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: palette.borderColor,
              width: 1.25,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: CategoryCardMotifPainter(
                    spec: spec,
                    isDark: isDark,
                    isCompactList: true,
                  ),
                ),
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                child: Row(
                  children: [
                    CategoryBadgeIcon(
                      spec: spec,
                      palette: palette,
                      fallbackImage: MenuIcon,
                      iconSize: 25,
                      padding: 12,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            Label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 17.5,
                              fontWeight: FontWeight.w700,
                              color: palette.titleColor,
                              letterSpacing: 0.3,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isLocked
                                ? "Locked"
                                : CountNo == 0
                                ? "Tap to add"
                                : "$CountNo ${CountNo == 1 ? 'record' : 'records'} stored",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: palette.subtitleColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    _buildCategoryCountPill(
                      isLocked: isLocked,
                      palette: palette,
                      icon: Icons.lock_outline_rounded,
                      count: CountNo,
                      iconSize: 13,
                      fontSize: 13,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      radius: 12,
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: palette.chevronColor,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bento Grid category card with category-specific surface & UI motifs.
class HomeGridContainer extends StatelessWidget {
  const HomeGridContainer({
    required this.Label,
    required this.CountNo,
    required this.MenuIcon,
    this.imgId,
    this.isLocked = false,
    Key? key,
  }) : super(key: key);

  final String Label;
  final int CountNo;
  final AssetImage MenuIcon;
  final String? imgId;
  final bool isLocked;

  @override
  Widget build(BuildContext context) {
    final isDark = CodeLockColor.isDark;
    final spec = CategoryVisualSpec.resolve(Label, imgId: imgId);
    final palette = CategoryCardPalette.home(spec, isDark);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: palette.shadowColor,
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: palette.surfaceGradient,
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: palette.borderColor,
              width: 1.25,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: CategoryCardMotifPainter(
                    spec: spec,
                    isDark: isDark,
                    isCompactList: false,
                  ),
                ),
              ),
              LayoutBuilder(
                builder: (context, box) {
                  final isTight = box.maxWidth < 152;
                  return Padding(
                    padding: EdgeInsets.all(isTight ? 12 : 15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Top Row: Category Icon Badge + Count Pill
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CategoryBadgeIcon(
                              spec: spec,
                              palette: palette,
                              fallbackImage: MenuIcon,
                              iconSize: isTight ? 20 : 23,
                              padding: isTight ? 9 : 11,
                              radius: isTight ? 13 : 15,
                            ),
                            _buildCategoryCountPill(
                              isLocked: isLocked,
                              palette: palette,
                              icon: Icons.shield_outlined,
                              count: CountNo,
                              iconSize: 11,
                              fontSize: isTight ? 11.5 : 12,
                              padding: EdgeInsets.symmetric(
                                horizontal: isTight ? 7 : 9,
                                vertical: 4,
                              ),
                              radius: 10,
                            ),
                          ],
                        ),
                        // Bottom Info
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              Label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: isTight ? 15 : 16.5,
                                fontWeight: FontWeight.w700,
                                color: palette.titleColor,
                                letterSpacing: 0.2,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: palette.dotColor,
                                  ),
                                ),
                                const SizedBox(width: 5),
                                Flexible(
                                  child: Text(
                                    isLocked
                                        ? "Locked"
                                        : CountNo == 0
                                        ? "Tap to add"
                                        : "$CountNo saved",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: isTight ? 12 : 13,
                                      fontWeight: FontWeight.w500,
                                      color: palette.subtitleColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Paints bespoke category UI artwork behind the card foreground without risking layout overflow.
class CategoryCardMotifPainter extends CustomPainter {
  final CategoryVisualSpec spec;
  final bool isDark;
  final bool isCompactList;

  const CategoryCardMotifPainter({
    required this.spec,
    required this.isDark,
    required this.isCompactList,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final inkColor = spec.usesDarkPaymentSurface
        ? Colors.white
        : (isDark
            ? Color.lerp(spec.primary, Colors.white, 0.35)!
            : spec.primary);

    // Subtle accent edge stripe (top for grid cards, left for list cards)
    if (!spec.usesDarkPaymentSurface) {
      final accentPaint = Paint()
        ..shader = LinearGradient(
          colors: [
            spec.primary.withValues(alpha: isDark ? 0.72 : 0.65),
            spec.secondary.withValues(alpha: isDark ? 0.45 : 0.38),
          ],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      if (isCompactList) {
        canvas.drawRect(Rect.fromLTWH(0, 0, 4.0, size.height), accentPaint);
      } else {
        canvas.drawRect(Rect.fromLTWH(0, 0, size.width, 3.5), accentPaint);
      }
    }

    switch (spec.kind) {
      case CategoryCardKind.bank:
        _drawBankMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.creditCard:
        _drawCreditCardMotif(canvas, size);
        break;
      case CategoryCardKind.car:
        _drawCarMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.computer:
        _drawComputerMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.license:
        _drawLicenseIdMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.passport:
        _drawPassportMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.email:
        _drawEmailMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.insurance:
        _drawInsuranceMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.medical:
        _drawMedicalMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.tax:
        _drawTaxMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.webLogin:
        _drawWebLoginMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.login:
        _drawLoginMotif(canvas, size, inkColor);
        break;
      case CategoryCardKind.general:
        _drawGeneralMotif(canvas, size, inkColor);
        break;
    }
  }

  void _drawBankMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.20 : 0.14)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final cx = isCompactList ? w * 0.72 : w * 0.78;
    final cy = isCompactList ? h * 0.52 : h * 0.52;
    final bw = isCompactList ? 34.0 : 42.0;

    // Classical bank pediment + 3 pillars + stepped base
    final roof = Path()
      ..moveTo(cx - bw / 2, cy - bw * 0.16)
      ..lineTo(cx, cy - bw * 0.45)
      ..lineTo(cx + bw / 2, cy - bw * 0.16)
      ..close();
    canvas.drawPath(roof, stroke);

    for (final dx in [-0.30, 0.0, 0.30]) {
      final px = cx + bw * dx;
      canvas.drawLine(
        Offset(px, cy - bw * 0.12),
        Offset(px, cy + bw * 0.24),
        stroke,
      );
    }
    canvas.drawLine(
      Offset(cx - bw * 0.48, cy + bw * 0.28),
      Offset(cx + bw * 0.48, cy + bw * 0.28),
      stroke,
    );

    if (!isCompactList) {
      // Passbook ledger stripes in mid-left band
      final ledgerPaint = Paint()
        ..color = ink.withValues(alpha: isDark ? 0.16 : 0.11)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(16, h * 0.50),
        Offset(w * 0.44, h * 0.50),
        ledgerPaint,
      );
      canvas.drawLine(
        Offset(16, h * 0.56),
        Offset(w * 0.32, h * 0.56),
        ledgerPaint,
      );
    }
  }

  void _drawCreditCardMotif(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Subtle diagonal specular sheen across payment card
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: 0.12),
          Colors.white.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(w * 0.65, 0)
        ..lineTo(w * 0.25, h)
        ..lineTo(0, h)
        ..close(),
      sheen,
    );

    // Golden metallic EMV chip
    final chipRect = isCompactList
        ? RRect.fromRectAndRadius(
            Rect.fromLTWH(w * 0.56, (h - 17) / 2, 24, 17),
            const Radius.circular(3.5),
          )
        : RRect.fromRectAndRadius(
            Rect.fromLTWH(w - 46, h * 0.36, 28, 20),
            const Radius.circular(4),
          );
    final chipPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFDE68A), Color(0xFFF59E0B)],
      ).createShader(chipRect.outerRect);
    canvas.drawRRect(chipRect, chipPaint);

    // Chip internal contact lines
    final chipLine = Paint()
      ..color = const Color(0xFF92400E).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.9;
    final cr = chipRect.outerRect;
    canvas.drawLine(
      Offset(cr.left + cr.width * 0.35, cr.top),
      Offset(cr.left + cr.width * 0.35, cr.bottom),
      chipLine,
    );
    canvas.drawLine(
      Offset(cr.left + cr.width * 0.65, cr.top),
      Offset(cr.left + cr.width * 0.65, cr.bottom),
      chipLine,
    );
    canvas.drawLine(
      Offset(cr.left, cr.center.dy),
      Offset(cr.right, cr.center.dy),
      chipLine,
    );

    // Contactless NFC arcs beside EMV chip
    final nfcCenter = Offset(cr.left - 8, cr.center.dy);
    final nfcPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (final r in [4.5, 8.0, 11.5]) {
      canvas.drawArc(
        Rect.fromCircle(center: nfcCenter, radius: r),
        -math.pi * 0.28,
        math.pi * 0.56,
        false,
        nfcPaint,
      );
    }

    if (!isCompactList) {
      // Masked card digits strip (••••  ••••)
      final dotPaint = Paint()..color = Colors.white.withValues(alpha: 0.34);
      for (int group = 0; group < 2; group++) {
        for (int dot = 0; dot < 4; dot++) {
          canvas.drawCircle(
            Offset(17.0 + group * 26.0 + dot * 5.0, h * 0.55),
            1.6,
            dotPaint,
          );
        }
      }

      // Dual overlapping card-network circles in bottom-right
      canvas.drawCircle(
        Offset(w - 28, h - 22),
        10.5,
        Paint()..color = const Color(0xFFEF4444).withValues(alpha: 0.48),
      );
      canvas.drawCircle(
        Offset(w - 17, h - 22),
        10.5,
        Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.52),
      );
    }
  }

  void _drawCarMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final center = Offset(isCompactList ? w * 0.72 : w * 0.77, h * 0.56);
    final radius = isCompactList ? 18.0 : 24.0;

    final arcPaint = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.22 : 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      math.pi * 0.85,
      math.pi * 1.3,
      false,
      arcPaint,
    );

    // Speedometer ticks & needle
    final tickPaint = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.24 : 0.18)
      ..strokeWidth = 1.4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i <= 4; i++) {
      final a = math.pi * 0.85 + (i / 4) * math.pi * 1.3;
      canvas.drawLine(
        Offset(center.dx + (radius - 5) * math.cos(a),
            center.dy + (radius - 5) * math.sin(a)),
        Offset(
            center.dx + radius * math.cos(a), center.dy + radius * math.sin(a)),
        tickPaint,
      );
    }
    const needleAngle = -math.pi * 0.22;
    canvas.drawLine(
      center,
      Offset(center.dx + (radius - 6) * math.cos(needleAngle),
          center.dy + (radius - 6) * math.sin(needleAngle)),
      arcPaint,
    );

    if (!isCompactList) {
      // Highway road dashes
      final dashPaint = Paint()
        ..color = ink.withValues(alpha: isDark ? 0.18 : 0.12)
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 3; i++) {
        final x = 16.0 + i * 14.0;
        canvas.drawLine(
            Offset(x, h * 0.54), Offset(x + 7, h * 0.54), dashPaint);
      }
    }
  }

  void _drawComputerMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final linePaint = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.22 : 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    if (!isCompactList) {
      // Terminal window traffic dots in mid band
      final dotColors = [
        const Color(0xFFEF4444),
        const Color(0xFFF59E0B),
        const Color(0xFF10B981),
      ];
      for (int i = 0; i < dotColors.length; i++) {
        canvas.drawCircle(
          Offset(19.0 + i * 9.0, h * 0.51),
          2.6,
          Paint()..color = dotColors[i].withValues(alpha: 0.45),
        );
      }
    }

    // Circuit trace + solder nodes
    final rx = isCompactList ? w * 0.68 : w * 0.72;
    final ry = h * 0.46;
    final trace = Path()
      ..moveTo(rx - 14, ry)
      ..lineTo(rx, ry)
      ..lineTo(rx + 8, ry + 10)
      ..lineTo(rx + 22, ry + 10);
    canvas.drawPath(trace, linePaint);
    canvas.drawCircle(Offset(rx - 14, ry), 2.5, linePaint);
    canvas.drawCircle(Offset(rx + 22, ry + 10), 2.5, linePaint);
  }

  void _drawLicenseIdMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.22 : 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final boxLeft = isCompactList ? w * 0.63 : w * 0.56;
    final boxTop = isCompactList ? h * 0.28 : h * 0.44;
    // Mini ID photo frame
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(boxLeft, boxTop, 18, 22),
        const Radius.circular(4),
      ),
      stroke,
    );
    canvas.drawCircle(Offset(boxLeft + 9, boxTop + 8), 3.4, stroke);

    // Horizontal ID field bars next to portrait
    final barPaint = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.20 : 0.14)
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 3; i++) {
      final y = boxTop + 5.0 + i * 6.5;
      canvas.drawLine(
        Offset(boxLeft + 24, y),
        Offset(boxLeft + (i == 2 ? 38 : 48), y),
        barPaint,
      );
    }

    if (!isCompactList) {
      // Mini vertical barcode in bottom-right corner
      final bar = Paint()
        ..color = ink.withValues(alpha: isDark ? 0.18 : 0.13)
        ..strokeWidth = 1.4;
      for (int i = 0; i < 7; i++) {
        final bx = w - 34.0 + i * 3.2;
        canvas.drawLine(Offset(bx, h - 28), Offset(bx, h - 18), bar);
      }
    }
  }

  void _drawPassportMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.22 : 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final center = Offset(isCompactList ? w * 0.72 : w * 0.77, h * 0.52);
    final r = isCompactList ? 16.0 : 21.0;

    // Globe circle + meridian + equator
    canvas.drawCircle(center, r, stroke);
    canvas.drawOval(
      Rect.fromCenter(center: center, width: r * 0.95, height: r * 2),
      stroke,
    );
    canvas.drawLine(
      Offset(center.dx - r, center.dy),
      Offset(center.dx + r, center.dy),
      stroke,
    );

    if (!isCompactList) {
      // MRZ code dashes at bottom-right
      final mrzPaint = Paint()
        ..color = ink.withValues(alpha: isDark ? 0.20 : 0.13)
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 5; i++) {
        final x = w - 46.0 + i * 6.5;
        canvas.drawLine(Offset(x, h - 22), Offset(x + 3.5, h - 22), mrzPaint);
      }
    }
  }

  void _drawEmailMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.22 : 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeJoin = StrokeJoin.round;

    final left = isCompactList ? w * 0.65 : w * 0.62;
    // High enough to stay clear of the title.
    final top = isCompactList ? h * 0.28 : h * 0.36;
    final ew = isCompactList ? 34.0 : 44.0;
    final eh = isCompactList ? 24.0 : 30.0;

    final rect = RRect.fromRectAndRadius(
      Rect.fromLTWH(left, top, ew, eh),
      const Radius.circular(4),
    );
    canvas.drawRRect(rect, stroke);
    canvas.drawPath(
      Path()
        ..moveTo(left + 2, top + 2)
        ..lineTo(left + ew / 2, top + eh * 0.56)
        ..lineTo(left + ew - 2, top + 2),
      stroke,
    );
  }

  void _drawInsuranceMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.22 : 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;

    final cx = isCompactList ? w * 0.72 : w * 0.77;
    final cy = h * 0.52;
    final r = isCompactList ? 16.0 : 21.0;

    final shield = Path()
      ..moveTo(cx, cy - r)
      ..lineTo(cx + r * 0.85, cy - r * 0.6)
      ..quadraticBezierTo(cx + r * 0.85, cy + r * 0.45, cx, cy + r)
      ..quadraticBezierTo(
          cx - r * 0.85, cy + r * 0.45, cx - r * 0.85, cy - r * 0.6)
      ..close();
    canvas.drawPath(shield, stroke);
    canvas.drawCircle(Offset(cx, cy), r * 0.35, stroke);
  }

  void _drawMedicalMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final pulse = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.24 : 0.17)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final startX = isCompactList ? w * 0.58 : 16.0;
    final midY = h * 0.54;
    final endX = isCompactList ? w * 0.80 : w - 16.0;
    final span = endX - startX;

    // ECG heartbeat waveform
    final ecg = Path()
      ..moveTo(startX, midY)
      ..lineTo(startX + span * 0.28, midY)
      ..lineTo(startX + span * 0.36, midY - 9)
      ..lineTo(startX + span * 0.44, midY + 11)
      ..lineTo(startX + span * 0.52, midY - 6)
      ..lineTo(startX + span * 0.60, midY)
      ..lineTo(endX, midY);
    canvas.drawPath(ecg, pulse);

    if (!isCompactList) {
      // Subtle medical cross
      final crossPaint = Paint()
        ..color = ink.withValues(alpha: isDark ? 0.16 : 0.12)
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;
      final cx = w - 26.0;
      final cy = h * 0.44;
      canvas.drawLine(Offset(cx - 7, cy), Offset(cx + 7, cy), crossPaint);
      canvas.drawLine(Offset(cx, cy - 7), Offset(cx, cy + 7), crossPaint);
    }
  }

  void _drawTaxMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.22 : 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final left = isCompactList ? w * 0.66 : w * 0.64;
    final top = isCompactList ? h * 0.24 : h * 0.42;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(left, top, 30, 34),
        const Radius.circular(4),
      ),
      stroke,
    );
    for (int i = 0; i < 3; i++) {
      final y = top + 9.0 + i * 7.5;
      canvas.drawLine(Offset(left + 6, y), Offset(left + 24, y), stroke);
    }
  }

  void _drawWebLoginMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.22 : 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    // Mini browser address bar pill
    final barLeft = isCompactList ? w * 0.56 : 16.0;
    final barTop = isCompactList ? h * 0.34 : h * 0.47;
    final barWidth = isCompactList ? 48.0 : w * 0.48;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barLeft, barTop, barWidth, 16),
        const Radius.circular(8),
      ),
      stroke,
    );
    canvas.drawCircle(
      Offset(barLeft + 9, barTop + 8),
      2.5,
      Paint()..color = ink.withValues(alpha: isDark ? 0.28 : 0.20),
    );
    canvas.drawLine(
      Offset(barLeft + 15, barTop + 8),
      Offset(barLeft + barWidth - 8, barTop + 8),
      stroke,
    );
  }

  void _drawLoginMotif(Canvas canvas, Size size, Color ink) {
    final w = size.width;
    final h = size.height;
    final dotPaint = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.24 : 0.17);
    final startX = isCompactList ? w * 0.68 : w * 0.68;
    final startY = isCompactList ? h * 0.38 : h * 0.46;

    // 3x2 keypad / 2FA security dot matrix
    for (int row = 0; row < 2; row++) {
      for (int col = 0; col < 3; col++) {
        canvas.drawCircle(
          Offset(startX + col * 9.0, startY + row * 9.0),
          2.2,
          dotPaint,
        );
      }
    }
  }

  void _drawGeneralMotif(Canvas canvas, Size size, Color ink) {
    final stroke = Paint()
      ..color = ink.withValues(alpha: isDark ? 0.14 : 0.10)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final center = Offset(size.width * 0.84, size.height * 0.62);
    canvas.drawCircle(center, 18, stroke);
    canvas.drawCircle(center, 28, stroke);
  }

  @override
  bool shouldRepaint(covariant CategoryCardMotifPainter oldDelegate) =>
      oldDelegate.spec.kind != spec.kind ||
      oldDelegate.spec.primary != spec.primary ||
      oldDelegate.isDark != isDark ||
      oldDelegate.isCompactList != isCompactList;
}
