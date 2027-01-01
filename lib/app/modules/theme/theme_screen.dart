import 'package:code_lock/app/modules/theme/pro_themes.dart';
import 'package:code_lock/app/modules/theme/widgets/accent_color_card.dart';
import 'package:code_lock/app/modules/theme/widgets/font_style_grid.dart';
import 'package:code_lock/app/modules/theme/widgets/pro_theme_banner.dart';
import 'package:code_lock/app/modules/theme/widgets/surface_color_card.dart';
import 'package:code_lock/app/modules/theme/widgets/text_color_card.dart';
import 'package:code_lock/app/modules/theme/widgets/text_scale_card.dart';
import 'package:code_lock/app/modules/theme/widgets/theme_card.dart';
import 'package:code_lock/app/modules/theme/widgets/theme_mode_selector.dart';
import 'package:code_lock/app/modules/theme/widgets/theme_preview.dart';
import 'package:code_lock/app/core/widgets/assistant_button.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_banner_ad.dart';
import 'package:code_lock/app/core/widgets/natural_break_scope.dart';
import 'package:code_lock/app/core/widgets/setting_focus.dart';
import 'package:code_lock/app/core/widgets/code_lock_message.dart';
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

  Future<void> _resetTheme() async {
    detectOnTap();
    HapticFeedback.mediumImpact();
    await _tc.resetToDefault();
    if (!mounted) return;
    showCodeLockToast(context, text: 'Theme reset to default');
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
                        ThemePreview(accent: accent),
                        if (ProThemes.isGated)
                          ProThemeBanner(accent: accent, onAccent: onAccent),
                        ThemeSectionTitle(title: 'Theme Mode'),
                        _focusable('theme_mode_setting', ThemeModeSelector()),
                        ThemeSectionTitle(
                          title: 'Accent Color',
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
                            AccentColorCard(activeAccent: accent)),
                        ThemeSectionTitle(title: 'Background & Card Surface'),
                        SurfaceColorCard(accent: accent),
                        ThemeSectionTitle(
                          title: 'Text Size',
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
                            TextScaleCard(accent: accent, onAccent: onAccent)),
                        ThemeSectionTitle(title: 'Font Style'),
                        FontStyleGrid(accent: accent),
                        ThemeSectionTitle(title: 'Text Color & Readability'),
                        TextColorCard(accent: accent),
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
}
