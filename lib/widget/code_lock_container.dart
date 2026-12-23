import 'package:code_lock/custom/colors/code_lock_color.dart';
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
        return 'Encrypted Vault';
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
                                maxLines: 1,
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

class Home_container extends StatelessWidget {
  const Home_container({
    required this.Label,
    required this.CountNo,
    required this.MenuIcon,
    this.imgId,
    Key? key,
  }) : super(key: key);

  final String Label;
  final int CountNo;
  final AssetImage MenuIcon;
  final String? imgId;

  @override
  Widget build(BuildContext context) {
    final isDark = CodeLockColor.isDark;
    final spec = CategoryVisualSpec.resolve(Label, imgId: imgId);
    final palette = spec.palette(isDark);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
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
                              letterSpacing: 0,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            CountNo == 0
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
    Key? key,
  }) : super(key: key);

  final String Label;
  final int CountNo;
  final AssetImage MenuIcon;
  final String? imgId;

  @override
  Widget build(BuildContext context) {
    final isDark = CodeLockColor.isDark;
    final spec = CategoryVisualSpec.resolve(Label, imgId: imgId);
    final palette = spec.palette(isDark);

    return Container(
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
                                letterSpacing: 0,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    CountNo == 0 ? "Tap to add" : "$CountNo saved",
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
