class AppRoutes {
  static String SplashScreen = '/';
  static String LoadingScreen = '/LoadingScreen';
  static String OnboardingScreen = '/OnboardingScreen';
  static String OnboardingScreen2 = '/OnboardingScreen2';
  static String OnboardingScreen3 = '/OnboardingScreen3';
  static String OnboardingScreen4 = '/OnboardingScreen4';

  static const List<String> onboardingRoutes = [
    '/OnboardingScreen',
    '/OnboardingScreen2',
    '/OnboardingScreen3',
    '/OnboardingScreen4',
  ];

  static bool isOnboardingRoute(String? routeName) {
    return routeName != null && onboardingRoutes.contains(routeName);
  }
  static String StartScreen = '/StartScreen';
  static String HomeScreen = '/Home_Screen';
  static String MasterPassword = '/MasterPassword';
  static String SettingScreen = '/SettingScreen';
  static String BackupSettingsScreen = '/BackupSettingsScreen';
  static String HelpAboutScreen = '/HelpAboutScreen';

  /// First-open step that has to be accepted. Comes before setup and unlock.
  static String PolicyScreen = '/PolicyScreen';

  /// The same text to read again from Help & About.
  static String PolicyInfoScreen = '/PolicyInfoScreen';
  static String VaultAssistantScreen = '/VaultAssistantScreen';
  static String SafetyToolsScreen = '/SafetyToolsScreen';
  static String ThemeScreen = '/ThemeScreen';
  static String LanguageScreen = '/LanguageScreen';
  static String FieldScreen = '/FieldScreen';
  static String InformationScreen = '/InformationScreen';
  static String Infoaddvalue = '/Infoaddvalue';
  static String ChangeCodeLockScreen = '/ChangeCodeLockScreen';
  static String DescriptionScreen = '/DescriptionScreen';
  static String DisclaimerScreen = '/DisclaimerScreen';
  static String restoreScreen = '/restoreScreen';
  static String EditFieldScreen = '/EditFieldScreen';
}