import 'package:code_lock/app/core/widgets/assistant_button.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_alertdialogbox.dart';
import 'package:code_lock/app/core/widgets/code_lock_banner_ad.dart';
import 'package:code_lock/app/core/widgets/natural_break_scope.dart';
import 'package:code_lock/app/core/widgets/setting_focus.dart';
import 'package:code_lock/app/modules/theme/widgets/code_lock_color_picker_sheet.dart';
import 'package:code_lock/app/core/widgets/code_lock_tost.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class ThemeScreen extends StatefulWidget {
  const ThemeScreen({super.key});

  @override
  State<ThemeScreen> createState() => _ThemeScreenState();
}

class _ThemeScreenState extends State<ThemeScreen>
    with RefreshesAfterAssistant {
  final ThemeController _tc = ThemeController.instance;
  final String? _focus = SettingFocus.requested;

  Widget _focusable(String row, Widget child) =>
      SettingFocus(isTarget: _focus == row, child: child);

  bool get _isRewardedGateEnabled =>
      AdService.isRewardedAdActiveFor('theme_screen');

  bool get _isCustomPickerLocked =>
      _isRewardedGateEnabled && _tc.isCustomPickerLocked;

  Widget _buildSectionTitle(String title, {Widget? trailing}) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 20, bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: CodeLockColor.white),
          ),
          if (trailing != null) trailing,
        ],
      ),
    );
  }

  Widget _buildGlassCard({required Widget child, EdgeInsetsGeometry? padding}) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: padding ?? const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                CodeLockColor.cardGradientStart,
                CodeLockColor.cardGradientEnd,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: CodeLockColor.glassBorder,
              width: 1.2,
            ),
          ),
          child: child,
        ),
      ),
    );
  }

  Future<void> _openColorPicker({
    required String title,
    required Color initialColor,
    required List<Color> swatches,
    required Future<void> Function(Color) onPick,
  }) async {
    detectOnTap();
    final Color? picked = await CodeLockColorPickerSheet.show(
      context,
      title: title,
      initialColor: initialColor,
      quickSwatches: swatches,
    );
    if (picked != null) {
      await onPick(picked);
    }
  }

  Future<void> _resetTheme() async {
    detectOnTap();
    HapticFeedback.mediumImpact();
    await _tc.resetToDefault();
    if (!mounted) return;
    CodeLockToast(context, text: 'Theme reset to default');
  }

  Future<void> _completeProUnlock(Future<void> Function()? afterUnlock) async {
    await _tc.unlockProThemes();
    if (afterUnlock != null) {
      await afterUnlock();
    }
    if (!mounted) return;
    CodeLockToast(
      context,
      text: 'Pro Themes & Custom Colors unlocked for 7 days!',
    );
  }

  void _promptProThemeUnlock({Future<void> Function()? afterUnlock}) {
    detectOnTap();
    CodeLockAlertDialogbox(
      context,
      titletext: 'Unlock Pro Themes?',
      text:
          'Watch 1 short rewarded video to unlock all Pro Accent Styles, Surface Themes & Custom Color Pickers free for 7 days.',
      first: allLanguages?.notNow ?? 'Not Now',
      second: 'Watch Ad',
      NoOnPressed: () {
        detectOnTap();
        Get.back();
      },
      YesOnPressed: () {
        detectOnTap();
        Get.back();
        if (Get.isRegistered<AdService>()) {
          AdService.to.showRewardedAd(
            screenName: 'theme_screen',
            context: context,
            loadingMessage: 'Loading rewarded ad to unlock Pro themes...',
            onRewardEarned: () => _completeProUnlock(afterUnlock),
            onFailed: () => _completeProUnlock(afterUnlock),
          );
        } else {
          _completeProUnlock(afterUnlock);
        }
      },
    );
  }

  Widget _buildProThemeBanner(Color accent, Color onAccent) {
    final bool unlocked = _tc.isProThemesUnlocked;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: _buildGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          key: const Key('pro_themes_unlock_card'),
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.3)),
              ),
              child: Icon(
                unlocked
                    ? Icons.verified_rounded
                    : Icons.workspace_premium_rounded,
                size: 20,
                color: accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    unlocked
                        ? 'Pro Theme Studio Active'
                        : 'Pro Themes & Accent Studio',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: CodeLockColor.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    unlocked
                        ? 'All Pro accents & pickers unlocked • ${_tc.proThemesRemainingLabel}'
                        : 'Watch 1 ad to unlock Pro styles & color pickers (7d)',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: CodeLockColor.infoText,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (!unlocked)
              ElevatedButton(
                key: const Key('pro_themes_unlock_btn'),
                onPressed: () => _promptProThemeUnlock(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: onAccent,
                  elevation: 0,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(11),
                  ),
                ),
                child: const Text(
                  'Unlock',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              )
            else
              Container(
                key: const Key('pro_themes_unlocked_badge'),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: accent.withValues(alpha: 0.35)),
                ),
                child: Text(
                  _tc.proThemesRemainingLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: accent,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      // Subscribe to themeVersion so every setting change updates live
      _tc.themeVersion.value;

      final Color accent = CodeLockColor.accentVibrant;
      final Color onAccent = _tc.onAccentColor;

      return NaturalBreakScope(
        screenName: 'theme_screen',
        child: Scaffold(
          extendBodyBehindAppBar: true,
          bottomNavigationBar: const SafeArea(
            top: false,
            child: CodeLockBannerAd(screenName: 'theme_screen'),
          ),
          appBar: AppBar(
            elevation: 0,
            backgroundColor: Colors.transparent,
            leading: Padding(
              padding: const EdgeInsets.only(left: 16.0),
              child: Center(
                child: InkWell(
                  onTap: () {
                    detectOnTap();
                    Navigator.maybePop(context);
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: CodeLockColor.glassBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: CodeLockColor.glassBorder,
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      semanticLabel: 'Back',
                      size: 18,
                      color: CodeLockColor.white,
                    ),
                  ),
                ),
              ),
            ),
            centerTitle: true,
            title: Text(
              'Appearance & Theme',
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: CodeLockColor.white,
                letterSpacing: 0.4,
              ),
            ),
            actions: [
              if (_tc.hasCustomOverrides)
                Padding(
                  padding: const EdgeInsets.only(right: 14.0),
                  child: Center(
                    child: InkWell(
                      onTap: _resetTheme,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: CodeLockColor.glassBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: CodeLockColor.glassBorder,
                            width: 1.2,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.restart_alt_rounded,
                              size: 16,
                              color: CodeLockColor.accentRose,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              'Reset',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: CodeLockColor.accentRose,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          body: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  CodeLockColor.bgGradientStart,
                  CodeLockColor.bgGradientEnd,
                ],
              ),
            ),
            child: SafeArea(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 40),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildLivePreviewCard(accent, onAccent),
                        if (_isRewardedGateEnabled)
                          _buildProThemeBanner(accent, onAccent),
                        _buildSectionTitle('Theme Mode'),
                        _focusable('theme_mode_setting',
                            _buildThemeModeSelector(accent, onAccent)),
                        _buildSectionTitle(
                          'Accent Color',
                          trailing: Text(
                            ThemeController.colorToHex(accent),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: CodeLockColor.infoText,
                            ),
                          ),
                        ),
                        _focusable('accent_color_setting',
                            _buildAccentColorCard(accent)),
                        _buildSectionTitle('Background & Card Surface'),
                        _buildSurfaceCustomizationCard(accent),
                        _buildSectionTitle(
                          'Text Size',
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 9, vertical: 3),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _tc.textScalePercentLabel,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: accent,
                              ),
                            ),
                          ),
                        ),
                        _focusable('text_size_setting',
                            _buildTextScaleCard(accent, onAccent)),
                        _buildSectionTitle('Font Style'),
                        _buildFontStyleGrid(accent),
                        _buildSectionTitle('Text Color & Readability'),
                        _buildTextColorCard(accent),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: OutlinedButton.icon(
                            onPressed: _resetTheme,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: CodeLockColor.accentRose,
                              side: BorderSide(
                                color: CodeLockColor.accentRose
                                    .withValues(alpha: 0.45),
                                width: 1.3,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon:
                                const Icon(Icons.restart_alt_rounded, size: 20),
                            label: const Text(
                              'Reset to Default Theme',
                              style: TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildLivePreviewCard(Color accent, Color onAccent) {
    final String? family = _tc.resolvedFontFamily;
    final List<String>? fallback = _tc.resolvedFontFallback;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            CodeLockColor.bgGradientStart,
            CodeLockColor.bgGradientEnd,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: accent.withValues(alpha: 0.35),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.visibility_rounded, size: 13, color: accent),
                    const SizedBox(width: 5),
                    Text(
                      'Live preview',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: accent,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${_tc.modeSummary} • ${_tc.fontLabel} • ${_tc.textScalePercentLabel}',
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: CodeLockColor.infoText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Simulated Vault Item Card inside Preview
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  CodeLockColor.cardGradientStart,
                  CodeLockColor.cardGradientEnd,
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: CodeLockColor.glassBorder,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        CodeLockColor.accentGradientStart,
                        CodeLockColor.accentGradientEnd,
                      ],
                    ),
                  ),
                  child: const Icon(
                    Icons.account_balance_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Personal Bank Vault',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: family,
                          fontFamilyFallback: fallback,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: CodeLockColor.white,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '4 records',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: family,
                          fontFamilyFallback: fallback,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: CodeLockColor.infoText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        CodeLockColor.accentGradientStart,
                        CodeLockColor.accentGradientEnd,
                      ],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Unlock',
                    style: TextStyle(
                      fontFamily: family,
                      fontFamilyFallback: fallback,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: _tc.onAccentGradientColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThemeModeSelector(Color accent, Color onAccent) {
    const options = [
      _ThemeModeItem(
        mode: AppThemeModeOption.light,
        label: 'Light',
        icon: Icons.light_mode_rounded,
      ),
      _ThemeModeItem(
        mode: AppThemeModeOption.dark,
        label: 'Dark',
        icon: Icons.dark_mode_rounded,
      ),
      _ThemeModeItem(
        mode: AppThemeModeOption.system,
        label: 'System',
        icon: Icons.brightness_auto_rounded,
      ),
    ];

    return _buildGlassCard(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: options.map((opt) {
          final bool selected = _tc.themeMode.value == opt.mode;
          return Expanded(
            child: GestureDetector(
              onTap: () {
                detectOnTap();
                HapticFeedback.selectionClick();
                _tc.setThemeMode(opt.mode);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  gradient: selected
                      ? LinearGradient(
                          colors: [
                            CodeLockColor.accentGradientStart,
                            CodeLockColor.accentGradientEnd,
                          ],
                        )
                      : null,
                  color: selected ? null : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      opt.icon,
                      size: 20,
                      color: selected
                          ? _tc.onAccentGradientColor
                          : CodeLockColor.white,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      opt.label,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
                        color: selected
                            ? _tc.onAccentGradientColor
                            : CodeLockColor.white,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildAccentColorCard(Color activeAccent) {
    final bool isPreset = ThemeController.accentPresets.any(
      (p) => p.color.toARGB32() == _tc.accentColor.value.toARGB32(),
    );

    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Highlights buttons, active icons & security badges',
            style: TextStyle(
              fontSize: 12.5,
              color: CodeLockColor.infoText,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              ...ThemeController.accentPresets.asMap().entries.map((entry) {
                final int idx = entry.key;
                final preset = entry.value;
                final bool locked =
                    _isRewardedGateEnabled && _tc.isAccentPresetLocked(idx);
                final bool selected =
                    preset.color.toARGB32() == _tc.accentColor.value.toARGB32();
                final checkColor =
                    ThemeData.estimateBrightnessForColor(preset.color) ==
                            Brightness.dark
                        ? Colors.white
                        : const Color(0xFF0F172A);
                return Tooltip(
                  message: locked ? '${preset.name} (Pro)' : preset.name,
                  child: GestureDetector(
                    onTap: () {
                      detectOnTap();
                      HapticFeedback.selectionClick();
                      if (locked) {
                        _promptProThemeUnlock(
                          afterUnlock: () => _tc.setAccentColor(preset.color),
                        );
                      } else {
                        _tc.setAccentColor(preset.color);
                      }
                    },
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: preset.color,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? CodeLockColor.white
                                  : Colors.transparent,
                              width: 2.5,
                            ),
                            boxShadow: selected
                                ? [
                                    BoxShadow(
                                      color:
                                          preset.color.withValues(alpha: 0.45),
                                      blurRadius: 10,
                                      offset: const Offset(0, 3),
                                    ),
                                  ]
                                : [],
                          ),
                          child: selected
                              ? Icon(Icons.check_rounded,
                                  color: checkColor, size: 20)
                              : null,
                        ),
                        if (locked)
                          Positioned(
                            key: Key('accent_lock_$idx'),
                            right: -2,
                            bottom: -2,
                            child: Container(
                              width: 17,
                              height: 17,
                              decoration: BoxDecoration(
                                color: CodeLockColor.isDark
                                    ? const Color(0xFF0F172A)
                                    : Colors.white,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: CodeLockColor.glassBorder,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                Icons.lock_rounded,
                                size: 10,
                                color: CodeLockColor.white,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              }),
              // Custom Spectrum Picker Button
              Tooltip(
                message: _isCustomPickerLocked
                    ? 'Custom Color Picker (Pro)'
                    : 'Custom Color Picker',
                child: GestureDetector(
                  onTap: () {
                    if (_isCustomPickerLocked) {
                      _promptProThemeUnlock(
                        afterUnlock: () => _openColorPicker(
                          title: 'Custom Accent Color',
                          initialColor: activeAccent,
                          swatches: ThemeController.accentPresets
                              .map((e) => e.color)
                              .toList(),
                          onPick: _tc.setAccentColor,
                        ),
                      );
                    } else {
                      _openColorPicker(
                        title: 'Custom Accent Color',
                        initialColor: activeAccent,
                        swatches: ThemeController.accentPresets
                            .map((e) => e.color)
                            .toList(),
                        onPick: _tc.setAccentColor,
                      );
                    }
                  },
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const SweepGradient(
                            colors: [
                              Color(0xFFFF0000),
                              Color(0xFFFFFF00),
                              Color(0xFF00FF00),
                              Color(0xFF00FFFF),
                              Color(0xFF0000FF),
                              Color(0xFFFF00FF),
                              Color(0xFFFF0000),
                            ],
                          ),
                          border: Border.all(
                            color: !isPreset
                                ? CodeLockColor.white
                                : CodeLockColor.glassBorder,
                            width: !isPreset ? 2.5 : 1.5,
                          ),
                        ),
                        child: Center(
                          child: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: !isPreset
                                  ? activeAccent
                                  : (CodeLockColor.isDark
                                      ? const Color(0xFF131B2E)
                                      : Colors.white),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.colorize_rounded,
                              size: 14,
                              color: !isPreset
                                  ? _tc.onAccentColor
                                  : CodeLockColor.white,
                            ),
                          ),
                        ),
                      ),
                      if (_isCustomPickerLocked)
                        Positioned(
                          key: const Key('accent_custom_lock'),
                          right: -2,
                          bottom: -2,
                          child: Container(
                            width: 17,
                            height: 17,
                            decoration: BoxDecoration(
                              color: CodeLockColor.isDark
                                  ? const Color(0xFF0F172A)
                                  : Colors.white,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: CodeLockColor.glassBorder,
                                width: 1,
                              ),
                            ),
                            child: Icon(
                              Icons.lock_rounded,
                              size: 10,
                              color: CodeLockColor.white,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSurfaceCustomizationCard(Color accent) {
    final Color? activeBg = _tc.customBgColor.value;
    final Color? activeCard = _tc.customCardColor.value;

    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Background Color Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Screen Background',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.white,
                ),
              ),
              Text(
                activeBg == null
                    ? 'Auto (${_tc.modeSummary})'
                    : ThemeController.colorToHex(activeBg),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: CodeLockColor.infoText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildColorChip(
                  label: 'Auto',
                  color: null,
                  selected: activeBg == null,
                  accent: accent,
                  onTap: () => _tc.setCustomBgColor(null),
                ),
                ...ThemeController.backgroundPresets
                    .asMap()
                    .entries
                    .map((entry) {
                  final idx = entry.key;
                  final preset = entry.value;
                  final locked =
                      _isRewardedGateEnabled && _tc.isBgPresetLocked(idx);
                  return _buildColorChip(
                    label: preset.name,
                    color: preset.color,
                    locked: locked,
                    selected: activeBg?.toARGB32() == preset.color.toARGB32(),
                    accent: accent,
                    onTap: () {
                      if (locked) {
                        _promptProThemeUnlock(
                          afterUnlock: () => _tc.setCustomBgColor(preset.color),
                        );
                      } else {
                        _tc.setCustomBgColor(preset.color);
                      }
                    },
                  );
                }),
                _buildCustomPickerChip(
                  accent: accent,
                  locked: _isCustomPickerLocked,
                  selected: activeBg != null &&
                      !ThemeController.backgroundPresets.any(
                          (p) => p.color.toARGB32() == activeBg.toARGB32()),
                  onTap: () {
                    if (_isCustomPickerLocked) {
                      _promptProThemeUnlock(
                        afterUnlock: () => _openColorPicker(
                          title: 'Custom Background Color',
                          initialColor:
                              activeBg ?? CodeLockColor.bgGradientStart,
                          swatches: ThemeController.backgroundPresets
                              .map((e) => e.color)
                              .toList(),
                          onPick: _tc.setCustomBgColor,
                        ),
                      );
                    } else {
                      _openColorPicker(
                        title: 'Custom Background Color',
                        initialColor: activeBg ?? CodeLockColor.bgGradientStart,
                        swatches: ThemeController.backgroundPresets
                            .map((e) => e.color)
                            .toList(),
                        onPick: _tc.setCustomBgColor,
                      );
                    }
                  },
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Divider(
              color: CodeLockColor.glassBorder,
              height: 1,
            ),
          ),

          // Card Surface Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Card & Panel Surface',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.white,
                ),
              ),
              Text(
                activeCard == null
                    ? 'Auto (${_tc.modeSummary})'
                    : ThemeController.colorToHex(activeCard),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: CodeLockColor.infoText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildColorChip(
                  label: 'Auto',
                  color: null,
                  selected: activeCard == null,
                  accent: accent,
                  onTap: () => _tc.setCustomCardColor(null),
                ),
                ...ThemeController.cardPresets.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final preset = entry.value;
                  final locked =
                      _isRewardedGateEnabled && _tc.isCardPresetLocked(idx);
                  return _buildColorChip(
                    label: preset.name,
                    color: preset.color,
                    locked: locked,
                    selected: activeCard?.toARGB32() == preset.color.toARGB32(),
                    accent: accent,
                    onTap: () {
                      if (locked) {
                        _promptProThemeUnlock(
                          afterUnlock: () =>
                              _tc.setCustomCardColor(preset.color),
                        );
                      } else {
                        _tc.setCustomCardColor(preset.color);
                      }
                    },
                  );
                }),
                _buildCustomPickerChip(
                  accent: accent,
                  locked: _isCustomPickerLocked,
                  selected: activeCard != null &&
                      !ThemeController.cardPresets.any(
                          (p) => p.color.toARGB32() == activeCard.toARGB32()),
                  onTap: () {
                    if (_isCustomPickerLocked) {
                      _promptProThemeUnlock(
                        afterUnlock: () => _openColorPicker(
                          title: 'Custom Card Surface Color',
                          initialColor:
                              activeCard ?? CodeLockColor.cardGradientStart,
                          swatches: ThemeController.cardPresets
                              .map((e) => e.color)
                              .toList(),
                          onPick: _tc.setCustomCardColor,
                        ),
                      );
                    } else {
                      _openColorPicker(
                        title: 'Custom Card Surface Color',
                        initialColor:
                            activeCard ?? CodeLockColor.cardGradientStart,
                        swatches: ThemeController.cardPresets
                            .map((e) => e.color)
                            .toList(),
                        onPick: _tc.setCustomCardColor,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextScaleCard(Color accent, Color onAccent) {
    final double scale = _tc.textScale.value;
    const presets = [
      _TextScalePresetItem(label: 'Compact', scale: 0.85),
      _TextScalePresetItem(label: 'Normal', scale: 1.00),
      _TextScalePresetItem(label: 'Medium', scale: 1.15),
      _TextScalePresetItem(label: 'Large', scale: 1.30),
    ];

    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'A',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.infoText,
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: accent,
                    inactiveTrackColor:
                        CodeLockColor.white.withValues(alpha: 0.14),
                    thumbColor: accent,
                    overlayColor: accent.withValues(alpha: 0.2),
                    trackHeight: 4.5,
                  ),
                  child: Slider(
                    value: scale,
                    min: ThemeController.minTextScale,
                    max: ThemeController.maxTextScale,
                    divisions: 9,
                    onChanged: (val) {
                      _tc.setTextScale(val, persist: false);
                    },
                    onChangeEnd: (val) {
                      HapticFeedback.selectionClick();
                      _tc.setTextScale(val, persist: true);
                    },
                  ),
                ),
              ),
              Text(
                'A',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: CodeLockColor.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: presets.map((p) {
              final bool selected = (scale - p.scale).abs() < 0.025;
              return Expanded(
                child: GestureDetector(
                  onTap: () {
                    detectOnTap();
                    HapticFeedback.selectionClick();
                    _tc.setTextScale(p.scale);
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: selected ? accent : accent.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color:
                            selected ? accent : accent.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Column(
                      children: [
                        Text(
                          p.label,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: selected ? onAccent : CodeLockColor.white,
                          ),
                        ),
                        Text(
                          '${(p.scale * 100).round()}%',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: selected
                                ? onAccent.withValues(alpha: 0.85)
                                : CodeLockColor.infoText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFontStyleGrid(Color accent) {
    const options = AppFontStyleOption.values;

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 660
            ? 4
            : (constraints.maxWidth >= 460 ? 3 : 2);
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: options.length,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            mainAxisExtent: 104,
          ),
          itemBuilder: (context, index) {
            final option = options[index];
            final bool selected = _tc.fontStyle.value == option;
            final String? family = ThemeController.fontFamilyFor(option);
            final List<String>? fallback =
                ThemeController.fontFallbackFor(option);

            return GestureDetector(
              onTap: () {
                detectOnTap();
                HapticFeedback.selectionClick();
                _tc.setFontStyle(option);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      CodeLockColor.cardGradientStart,
                      CodeLockColor.cardGradientEnd,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: selected ? accent : CodeLockColor.glassBorder,
                    width: selected ? 1.8 : 1.2,
                  ),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: accent.withValues(alpha: 0.2),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : [],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              'Aa Bb 123',
                              style: TextStyle(
                                fontFamily: family,
                                fontFamilyFallback: fallback,
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: selected ? accent : CodeLockColor.white,
                              ),
                            ),
                          ),
                        ),
                        if (selected) ...[
                          const SizedBox(width: 4),
                          Icon(Icons.check_circle_rounded,
                              size: 18, color: accent),
                        ],
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ThemeController.fontStyleLabel(option),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: family,
                            fontFamilyFallback: fallback,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: CodeLockColor.white,
                          ),
                        ),
                        Text(
                          ThemeController.fontStyleSubtitle(option),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: CodeLockColor.infoText,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTextColorCard(Color accent) {
    final Color? activeText = _tc.customTextColor.value;
    final double contrast = _tc.minActiveTextContrast;
    final bool goodContrast = contrast >= 4.5;

    return _buildGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeText == null
                          ? 'Auto Contrast (Recommended)'
                          : 'Custom (${ThemeController.colorToHex(activeText)})',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: CodeLockColor.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Contrast ${contrast.toStringAsFixed(1)}:1 ${goodContrast ? "• Crisp & readable" : "• Low contrast warning"}',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: goodContrast
                            ? CodeLockColor.accentVibrant
                            : CodeLockColor.accentAmber,
                      ),
                    ),
                  ],
                ),
              ),
              if (!goodContrast && activeText != null)
                TextButton(
                  onPressed: () {
                    detectOnTap();
                    _tc.setCustomTextColor(null);
                  },
                  child: Text(
                    'Auto Fix',
                    style: TextStyle(
                      color: CodeLockColor.accentAmber,
                      fontWeight: FontWeight.w700,
                      fontSize: 12.5,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildColorChip(
                  label: 'Auto',
                  color: null,
                  selected: activeText == null,
                  accent: accent,
                  onTap: () => _tc.setCustomTextColor(null),
                ),
                ...ThemeController.textPresets.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final preset = entry.value;
                  final locked =
                      _isRewardedGateEnabled && _tc.isTextPresetLocked(idx);
                  return _buildColorChip(
                    label: preset.name,
                    color: preset.color,
                    locked: locked,
                    selected: activeText?.toARGB32() == preset.color.toARGB32(),
                    accent: accent,
                    onTap: () {
                      if (locked) {
                        _promptProThemeUnlock(
                          afterUnlock: () =>
                              _tc.setCustomTextColor(preset.color),
                        );
                      } else {
                        _tc.setCustomTextColor(preset.color);
                      }
                    },
                  );
                }),
                _buildCustomPickerChip(
                  accent: accent,
                  locked: _isCustomPickerLocked,
                  selected: activeText != null &&
                      !ThemeController.textPresets.any(
                          (p) => p.color.toARGB32() == activeText.toARGB32()),
                  onTap: () {
                    if (_isCustomPickerLocked) {
                      _promptProThemeUnlock(
                        afterUnlock: () => _openColorPicker(
                          title: 'Custom Text Color',
                          initialColor: activeText ?? CodeLockColor.white,
                          swatches: ThemeController.textPresets
                              .map((e) => e.color)
                              .toList(),
                          onPick: _tc.setCustomTextColor,
                        ),
                      );
                    } else {
                      _openColorPicker(
                        title: 'Custom Text Color',
                        initialColor: activeText ?? CodeLockColor.white,
                        swatches: ThemeController.textPresets
                            .map((e) => e.color)
                            .toList(),
                        onPick: _tc.setCustomTextColor,
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorChip({
    required String label,
    required Color? color,
    required bool selected,
    required Color accent,
    required VoidCallback onTap,
    bool locked = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          detectOnTap();
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.14)
                : (CodeLockColor.isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : const Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? accent : CodeLockColor.glassBorder,
              width: selected ? 1.5 : 1.1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (color != null)
                Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: CodeLockColor.glassBorder,
                      width: 1,
                    ),
                  ),
                )
              else
                Icon(Icons.auto_awesome_rounded, size: 15, color: accent),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: CodeLockColor.white,
                ),
              ),
              if (locked) ...[
                const SizedBox(width: 5),
                Icon(
                  Icons.lock_rounded,
                  size: 12,
                  color: CodeLockColor.infoText,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCustomPickerChip({
    required Color accent,
    required bool selected,
    required VoidCallback onTap,
    bool locked = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.14)
              : (CodeLockColor.isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : CodeLockColor.glassBorder,
            width: selected ? 1.5 : 1.1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.colorize_rounded, size: 15, color: accent),
            const SizedBox(width: 6),
            Text(
              'Custom',
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: CodeLockColor.white,
              ),
            ),
            if (locked) ...[
              const SizedBox(width: 5),
              Icon(
                Icons.lock_rounded,
                size: 12,
                color: CodeLockColor.infoText,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ThemeModeItem {
  final AppThemeModeOption mode;
  final String label;
  final IconData icon;

  const _ThemeModeItem({
    required this.mode,
    required this.label,
    required this.icon,
  });
}

class _TextScalePresetItem {
  final String label;
  final double scale;

  const _TextScalePresetItem({
    required this.label,
    required this.scale,
  });
}
