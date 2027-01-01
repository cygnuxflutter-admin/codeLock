import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/assistant/assistant_command.dart';
import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:code_lock/app/data/services/security/security_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';

/// Reads and changes settings for the assistant, the same way the settings
/// screens do. Nothing here asks the user: the assistant's screen does.
class AssistantSettings {
  static ThemeController get _theme => ThemeController.instance;

  /// As in Settings, so the user finds it there too.
  static String nameOf(AppSetting setting) => const {
        AppSetting.theme: 'Theme',
        AppSetting.color: 'Accent Color',
        AppSetting.textSize: 'Text Size',
        AppSetting.screenSecurity: 'Screen Security',
        AppSetting.autoLock: 'Application Lock Interval',
        AppSetting.clipboard: 'Auto-Clear Clipboard',
        AppSetting.fingerprint: 'Biometric Unlock',
        AppSetting.passcode: 'Change Codelock',
        AppSetting.language: 'Change Language',
        AppSetting.autofill: 'Autofill in Chrome & Apps',
      }[setting]!;

  static AssistantText? explanationOf(AppSetting setting) => const {
        AppSetting.theme: AssistantText.xTheme,
        AppSetting.color: AssistantText.xColor,
        AppSetting.textSize: AssistantText.xText,
        AppSetting.screenSecurity: AssistantText.xScreen,
        AppSetting.autoLock: AssistantText.xLock,
        AppSetting.clipboard: AssistantText.xClip,
        AppSetting.fingerprint: AssistantText.xFinger,
        AppSetting.autofill: AssistantText.xAutofill,
      }[setting];

  /// The screen where the user can change the setting by hand.
  static String screenOf(AppSetting setting) {
    switch (setting) {
      case AppSetting.theme:
      case AppSetting.color:
      case AppSetting.textSize:
        return AppRoutes.ThemeScreen;
      case AppSetting.passcode:
        return AppRoutes.ChangeCodeLockScreen;
      case AppSetting.language:
        return AppRoutes.LanguageScreen;
      default:
        return AppRoutes.SettingScreen;
    }
  }

  /// The row of that screen. Null when the whole screen is about the setting.
  static String? rowOf(AppSetting setting) => const {
        AppSetting.theme: 'theme_mode_setting',
        AppSetting.color: 'accent_color_setting',
        AppSetting.textSize: 'text_size_setting',
        AppSetting.fingerprint: 'biometric_unlock_setting',
        AppSetting.screenSecurity: 'screen_security_setting',
        AppSetting.autoLock: 'auto_lock_timer_setting',
        AppSetting.clipboard: 'auto_clear_clipboard_setting',
        AppSetting.autofill: 'autofill_service_setting',
      }[setting];

  static String screenNameOf(AppSetting setting) {
    switch (setting) {
      case AppSetting.theme:
      case AppSetting.color:
      case AppSetting.textSize:
        return 'Appearance & Theme';
      case AppSetting.passcode:
      case AppSetting.language:
        return nameOf(setting);
      default:
        return 'Settings';
    }
  }

  static const _sizes = {
    '0.85': 'Compact',
    '1.0': 'Normal',
    '1.15': 'Medium',
    '1.3': 'Large'
  };

  static String current(AppSetting setting) {
    String onOff(bool isOn) => isOn ? 'on' : 'off';
    switch (setting) {
      case AppSetting.theme:
        return _theme.themeMode.value.name;
      case AppSetting.color:
        final color = _theme.accentColor.value.toARGB32();
        return '${ThemeController.accentPresets.indexWhere((preset) => preset.color.toARGB32() == color)}';
      case AppSetting.textSize:
        return '${_theme.textScale.value}';
      case AppSetting.screenSecurity:
        return onOff(LocalData.getIsScreenSecurity);
      case AppSetting.autoLock:
        return LocalData.getIsAutoLockEnabled ? '$_lockSeconds' : 'off';
      case AppSetting.clipboard:
        return '${LocalData.getAutoClearSec}';
      case AppSetting.fingerprint:
        return onOff(LocalData.getIsBiometric);
      case AppSetting.passcode:
      case AppSetting.language:
      case AppSetting.autofill:
        return '';
    }
  }

  static int get _lockSeconds =>
      (LocalData.getIsSec as num).toInt().clamp(10, 60);

  /// Values to choose from. Empty when the assistant only opens the screen.
  static List<String> optionsOf(AppSetting setting) {
    switch (setting) {
      case AppSetting.theme:
        return [for (final mode in AppThemeModeOption.values) mode.name];
      case AppSetting.color:
        return [
          for (var i = 0; i < ThemeController.accentPresets.length; i++)
            if (!_theme.isAccentPresetLocked(i)) '$i',
        ];
      case AppSetting.textSize:
        return _sizes.keys.toList();
      case AppSetting.screenSecurity:
      case AppSetting.fingerprint:
        return const ['on', 'off'];
      case AppSetting.autoLock:
        return const ['10', '20', '30', '60', 'off'];
      case AppSetting.clipboard:
        return const ['15', '30', '60'];
      case AppSetting.passcode:
      case AppSetting.language:
      case AppSetting.autofill:
        return const [];
    }
  }

  /// The value that [asked] stands for, such as "bigger" or "on".
  static String resolve(AppSetting setting, String asked) {
    if (setting == AppSetting.textSize) {
      final sizes = _sizes.keys.map(double.parse).toList();
      final now = _theme.textScale.value;
      switch (asked) {
        case 'normal':
          return '1.0';
        case 'bigger':
          return '${sizes.firstWhere((size) => size > now + 0.01, orElse: () => now)}';
        case 'smaller':
          return '${sizes.lastWhere((size) => size < now - 0.01, orElse: () => now)}';
      }
    }
    if (setting == AppSetting.autoLock && asked == 'on') {
      return '$_lockSeconds';
    }
    return asked;
  }

  /// A color that has to be unlocked first.
  static bool isLocked(AppSetting setting, String value) =>
      setting == AppSetting.color &&
      _theme.isAccentPresetLocked(int.parse(value));

  static String show(
      AppSetting setting, String value, AssistantLanguage language) {
    if (value == 'on') return language.text(AssistantText.on);
    if (value == 'off') return language.text(AssistantText.off);
    switch (setting) {
      case AppSetting.theme:
        return '${value[0].toUpperCase()}${value.substring(1)}';
      case AppSetting.color:
        final index = int.parse(value);
        return index < 0 ? 'Custom' : ThemeController.accentPresets[index].name;
      case AppSetting.textSize:
        return _sizes[value] ?? '${(double.parse(value) * 100).round()}%';
      case AppSetting.autoLock:
      case AppSetting.clipboard:
        return '$value s';
      default:
        return value;
    }
  }

  /// Whether the change needs the passcode, because it protects less.
  static bool isWeaker(AppSetting setting, String from, String to) {
    switch (setting) {
      case AppSetting.screenSecurity:
      case AppSetting.fingerprint:
        return to == 'off';
      case AppSetting.autoLock:
        return to == 'off' || from != 'off' && int.parse(to) > int.parse(from);
      case AppSetting.clipboard:
        return int.parse(to) > int.parse(from);
      default:
        return false;
    }
  }

  /// Returns null when done, or a message in English that says what went wrong.
  static Future<String?> apply(AppSetting setting, String value) async {
    switch (setting) {
      case AppSetting.theme:
        await _theme.setThemeMode(
            AppThemeModeOption.values.firstWhere((mode) => mode.name == value));
        break;
      case AppSetting.color:
        await _theme.setAccentColor(
            ThemeController.accentPresets[int.parse(value)].color);
        break;
      case AppSetting.textSize:
        await _theme.setTextScale(double.parse(value));
        break;
      case AppSetting.screenSecurity:
        await SecurityService.instance.setSecureScreen(value == 'on');
        break;
      case AppSetting.autoLock:
        if (value != 'off') await LocalData.setIsSec(double.parse(value));
        await LocalData.setIsAutoLockEnabled(value != 'off');
        detectOnTap();
        break;
      case AppSetting.clipboard:
        await LocalData.setAutoClearSec(int.parse(value));
        break;
      case AppSetting.fingerprint:
        if (value == 'off') {
          await LocalData.setIsBiometric(false);
          break;
        }
        final result = await BiometricService.instance.enableBiometricUnlock(
          reason: 'Verify your identity to enable biometric unlock',
          source: 'settings',
        );
        detectOnTap();
        if (!result.isSuccess) {
          return BiometricService.errorMessageFor(result.status) ??
              'Biometric unlock was not turned on.';
        }
        break;
      case AppSetting.passcode:
      case AppSetting.language:
      case AppSetting.autofill:
        return 'This is changed on its own screen.';
    }
    return null;
  }
}
