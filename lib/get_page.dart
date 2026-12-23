import 'package:code_lock/modules/onboarding/onboarding_binding.dart';
import 'package:code_lock/modules/onboarding/onboarding_screen.dart';
import 'package:code_lock/modules/onboarding/onboarding_screen_2.dart';
import 'package:code_lock/modules/onboarding/onboarding_screen_3.dart';
import 'package:code_lock/modules/onboarding/onboarding_screen_4.dart';
import 'package:code_lock/modules/setting_screen/sub_screen/backup_settings_screen.dart';
import 'package:code_lock/modules/setting_screen/sub_screen/help_about_screen.dart';
import 'package:code_lock/modules/setting_screen/sub_screen/restore_screen.dart';
import 'package:code_lock/modules/policy/policy_screen.dart';
import 'package:code_lock/modules/safety/safety_tools_screen.dart';
import 'package:code_lock/modules/splash_screen.dart';
import 'package:code_lock/modules/vault_assistant/vault_assistant_screen.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/modules/loading_screen/loading_screen.dart';
import 'package:get/get.dart';
import 'app_routes.dart';
import 'modules/description_detail/Description_screen.dart';
import 'modules/description_detail/Description_screen_binding.dart';
import 'modules/Disclaimer_screen/disclaimer_screen.dart';
import 'modules/Disclaimer_screen/disclaimer_screen_binding.dart';
import 'modules/add_field_screen/field_screen.dart';
import 'modules/add_field_screen/field_screen_binding.dart';
import 'modules/edit_field_screen/edit_field_screen.dart';
import 'modules/edit_field_screen/edit_field_screen_binding.dart';
import 'modules/change_codelock_screen/change_codelock.dart';
import 'modules/change_codelock_screen/change_codelock_binding.dart';
import 'modules/language_select/language_screen.dart';
import 'modules/home_screen/home_screen.dart';
import 'modules/home_screen/home_screen_binding.dart';
import 'modules/info_add_value_screen/Info_add_value_screen.dart';
import 'modules/info_add_value_screen/Info_add_value_screen_binding.dart';
import 'modules/information_screen/Information_screen.dart';
import 'modules/information_screen/Information_screen_binding.dart';
import 'modules/language_select/language_screen_binding.dart';
import 'modules/master_password/master_passsword_screen_binding.dart';
import 'modules/master_password/master_password_screen.dart';
import 'modules/setting_screen/Setting_screen.dart';
import 'modules/setting_screen/setting_screen_binding.dart';
import 'modules/theme_screen/theme_screen.dart';
import 'modules/start_screen/Start_Screen.dart';
import 'modules/start_screen/start_screen_binding.dart';

List<GetPage> getpages = [
  GetPage(
    name: AppRoutes.SplashScreen,
    page: () => const SplashScreen(),
  ),
  GetPage(
    name: AppRoutes.LoadingScreen,
    page: () => const LoadingScreen(),
  ),
  GetPage(
    name: AppRoutes.OnboardingScreen,
    page: () => const OnboardingScreen(),
    binding: OnboardingBinding(),
  ),
  GetPage(
    name: AppRoutes.OnboardingScreen2,
    page: () => const OnboardingScreen2(),
    transition: Transition.rightToLeft,
  ),
  GetPage(
    name: AppRoutes.OnboardingScreen3,
    page: () => const OnboardingScreen3(),
    transition: Transition.rightToLeft,
  ),
  GetPage(
    name: AppRoutes.OnboardingScreen4,
    page: () => const OnboardingScreen4(),
    transition: Transition.rightToLeft,
  ),
  GetPage(
    name: AppRoutes.HomeScreen,
    page: () => const HomeScreen(),
    binding: HomeScreenBinding(),
  ),
  GetPage(
    name: AppRoutes.MasterPassword,
    page: () => MasterPassword(),
    binding: MasterPasswordScreenBinding(),
  ),
  GetPage(
    name: AppRoutes.StartScreen,
    page: () => const StartScreen(),
    binding: StartScreenBinding(),
  ),
  GetPage(
    name: AppRoutes.SettingScreen,
    page: () => Settingscreen(),
    binding: SettingScreenBinding(),
  ),
  GetPage(
    name: AppRoutes.BackupSettingsScreen,
    page: () => BackupSettingsScreen(),
  ),
  GetPage(
    name: AppRoutes.PolicyScreen,
    page: () => PolicyScreen(
      onAgree: () async {
        await LocalData.setAcceptedPolicyVersion(PolicyScreen.version);
        Get.offAllNamed(AppRoutes.LoadingScreen);
      },
    ),
  ),
  GetPage(
    name: AppRoutes.PolicyInfoScreen,
    page: () => const PolicyScreen(),
  ),
  GetPage(
    name: AppRoutes.VaultAssistantScreen,
    page: () => const VaultAssistantScreen(),
  ),
  GetPage(
    name: AppRoutes.SafetyToolsScreen,
    page: () => const SafetyToolsScreen(),
  ),
  GetPage(
    name: AppRoutes.HelpAboutScreen,
    page: () => const HelpAboutScreen(),
  ),
  GetPage(
    name: AppRoutes.ThemeScreen,
    page: () => const ThemeScreen(),
  ),
  GetPage(
    name: AppRoutes.LanguageScreen,
    page: () => const Languagescreen(),
    binding: LanguageScreenBiding(),
  ),
  GetPage(
    name: AppRoutes.FieldScreen,
    page: () => const FieldScreen(),
    binding: FieldScreenBiding(),
  ),
  GetPage(
    name: AppRoutes.InformationScreen,
    page: () => InformationScreen(),
    binding: InformationScreenBinding(),
  ),
  GetPage(
    name: AppRoutes.Infoaddvalue,
    page: () => Infoaddvalue(),
    binding: InfoAddValueScreenBinding(),
  ),
  GetPage(
    name: AppRoutes.ChangeCodeLockScreen,
    page: () => const ChangeCodeLockScreen(),
    binding: ChangeCodeLockScreenBinding(),
  ),
  GetPage(
    name: AppRoutes.DescriptionScreen,
    page: () => DescriptionScreen(),
    binding: DescriptionScreenBinding(),
  ),
  GetPage(
    name: AppRoutes.DisclaimerScreen,
    page: () => const DisclaimerScreen(),
    binding: DisclaimerScreenBinding(),
  ),
  GetPage(
    name: AppRoutes.restoreScreen,
    page: () => const RestoreScreen(),
  ),
  GetPage(
    name: AppRoutes.EditFieldScreen,
    page: () => const EditFieldScreen(),
    binding: EditFieldScreenBiding(),
  ),
];
