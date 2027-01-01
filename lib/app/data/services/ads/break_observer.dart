import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/modules/safety/simple_mode.dart';
import 'package:code_lock/app/data/services/ads/interstitial_ad_manager.dart';
import 'package:flutter/material.dart';

/// Counts going back from a screen towards the next interstitial, and shows it
/// where the ad rules and the admin panel allow one. The record list and the
/// theme screen do this themselves, in NaturalBreakScope.
class BreakObserver extends NavigatorObserver {
  /// Not counted: adding or reading a record, and what is not a step of the
  /// user in the app.
  static final Set<String> _notCounted = {
    // These two count themselves.
    AppRoutes.InformationScreen,
    AppRoutes.ThemeScreen,
    AppRoutes.Infoaddvalue,
    AppRoutes.DescriptionScreen,
    AppRoutes.FieldScreen,
    AppRoutes.EditFieldScreen,
    '/BusinessAddScreen',
    '/FullScreenImageViewer',
    AppRoutes.MasterPassword,
    AppRoutes.ChangeCodeLockScreen,
    AppRoutes.PolicyScreen,
    AppRoutes.StartScreen,
    AppRoutes.SplashScreen,
    AppRoutes.LoadingScreen,
    ...AppRoutes.onboardingRoutes,
  };

  /// The names the admin panel uses.
  static final Map<String, String> _adScreens = {
    AppRoutes.SettingScreen: 'setting_screen',
    AppRoutes.SafetyToolsScreen: 'safety_tools_screen',
    AppRoutes.HelpAboutScreen: 'help_about_screen',
    AppRoutes.LanguageScreen: 'language_screen',
  };

  static bool _isPaused = false;

  /// Goes back in [work] without counting, because the user wants to add
  /// something.
  static void withoutCounting(VoidCallback work) {
    _isPaused = true;
    try {
      work();
    } finally {
      _isPaused = false;
    }
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    if (_isPaused || route is! PageRoute || SimpleMode.isOn) return;
    final name = route.settings.name;
    if (name == null || _notCounted.contains(name)) return;
    final screen = MasterPassword.isLockVisible ? null : _adScreens[name];
    if (screen == null) {
      InterstitialAdManager.instance.count();
    } else {
      InterstitialAdManager.instance
          .onNaturalBreak(screenName: screen, onProceed: () {});
    }
  }
}
