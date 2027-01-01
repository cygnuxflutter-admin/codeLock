import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/theme/theme_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/modules/theme/widgets/code_lock_color_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await ThemeController.instance.resetToDefault();
  });

  tearDown(() async {
    SingletonTimer().stopTimer();
    await ThemeController.instance.resetToDefault();
    await Get.deleteAll(force: true);
  });

  group('ThemeController persistence and dynamic palette', () {
    test('defaults to Light mode, Cyber Emerald accent, 1.0x text scale, and system font', () {
      final tc = ThemeController.instance;
      expect(tc.themeMode.value, AppThemeModeOption.light);
      expect(tc.isDark, isFalse);
      expect(CodeLockColor.isDark, isFalse);
      expect(CodeLockColor.accentVibrant, CodeLockColor.brandGreenOnLight);
      expect(tc.textScale.value, 1.0);
      expect(tc.fontStyle.value, AppFontStyleOption.systemDefault);
      expect(tc.hasCustomOverrides, isFalse);
    });

    test('switches between Light, Dark, and System modes and updates CodeLockColor', () async {
      final tc = ThemeController.instance;

      await tc.setThemeMode(AppThemeModeOption.dark);
      expect(tc.isDark, isTrue);
      expect(CodeLockColor.isDark, isTrue);
      expect(LocalData.getThemeMode, 'dark');
      expect(LocalData.getIsDarkMode, isTrue);
      expect(CodeLockColor.white, const Color(0xFFF8FAFC));

      await tc.setThemeMode(AppThemeModeOption.system);
      expect(tc.flutterThemeMode, ThemeMode.system);
      expect(LocalData.getThemeMode, 'system');

      await tc.setThemeMode(AppThemeModeOption.light);
      expect(tc.isDark, isFalse);
      expect(CodeLockColor.white, const Color(0xFF0F172A));
    });

    test('applies custom accent, background, card, text colors and clamps text scale', () async {
      final tc = ThemeController.instance;

      const customAccent = Color(0xFF4F46E5);
      const customBg = Color(0xFF071A15);
      const customCard = Color(0xFF112922);
      const customText = Color(0xFFFDE68A);

      await tc.setAccentColor(customAccent);
      await tc.setCustomBgColor(customBg);
      await tc.setCustomCardColor(customCard);
      await tc.setCustomTextColor(customText);
      await tc.setTextScale(2.0); // Clamped to 1.30
      await tc.setFontStyle(AppFontStyleOption.monospace);

      expect(CodeLockColor.accentVibrant, customAccent);
      expect(tc.buildThemeData().progressIndicatorTheme.color, customAccent);
      expect(CodeLockColor.bgGradientStart, customBg);
      expect(CodeLockColor.cardGradientStart, customCard);
      expect(CodeLockColor.white, customText);
      expect(tc.isDark, isTrue); // Derived from dark customBg
      expect(tc.textScale.value, ThemeController.maxTextScale);
      expect(tc.resolvedFontFamily, 'monospace');
      expect(tc.hasCustomOverrides, isTrue);

      await tc.resetToDefault();
      expect(tc.themeMode.value, AppThemeModeOption.light);
      expect(CodeLockColor.accentVibrant, CodeLockColor.brandGreenOnLight);
      expect(
        tc.buildThemeData().progressIndicatorTheme.color,
        CodeLockColor.brandGreenOnLight,
      );
      expect(tc.customBgColor.value, isNull);
      expect(tc.customCardColor.value, isNull);
      expect(tc.customTextColor.value, isNull);
      expect(tc.textScale.value, 1.0);
      expect(tc.fontStyle.value, AppFontStyleOption.systemDefault);
      expect(tc.hasCustomOverrides, isFalse);
    });
  });

  group('ThemeScreen & Color Picker widget tests', () {
    testWidgets('ThemeScreen updates live preview and settings across sections',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const GetMaterialApp(
          home: ThemeScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Appearance & Theme'), findsOneWidget);
      expect(find.text('Live preview'), findsOneWidget);
      expect(find.text('Personal Bank Vault'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);

      // Switch to Dark mode
      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();
      expect(ThemeController.instance.isDark, isTrue);

      // Select Large text preset (130%)
      await tester.ensureVisible(find.text('Large'));
      await tester.tap(find.text('Large'));
      await tester.pumpAndSettle();
      expect(ThemeController.instance.textScale.value, 1.30);

      // Select Vault Mono font
      await tester.ensureVisible(find.text('Vault Mono'));
      await tester.tap(find.text('Vault Mono'));
      await tester.pumpAndSettle();
      expect(ThemeController.instance.fontStyle.value,
          AppFontStyleOption.monospace);

      // Reset to default via bottom button
      final resetBtn = find.text('Reset to Default Theme');
      await tester.ensureVisible(resetBtn);
      await tester.tap(resetBtn);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 4));
      await tester.pumpAndSettle();
      SingletonTimer().stopTimer();

      expect(ThemeController.instance.isDark, isFalse);
      expect(ThemeController.instance.textScale.value, 1.0);
      expect(ThemeController.instance.fontStyle.value,
          AppFontStyleOption.systemDefault);
    });

    testWidgets('CodeLockColorPickerSheet parses hex input and returns color on Apply',
        (WidgetTester tester) async {
      Color? selected;

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selected = await CodeLockColorPickerSheet.show(
                    context,
                    title: 'Pick Color',
                    initialColor: const Color(0xFF00D285),
                  );
                },
                child: const Text('Open Picker'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Picker'));
      await tester.pumpAndSettle();

      expect(find.text('Pick Color'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '4F46E5');
      await tester.pump();
      await tester.tap(find.text('Apply'));
      await tester.pumpAndSettle();

      expect(selected, const Color(0xFF4F46E5));
    });
  });
}
