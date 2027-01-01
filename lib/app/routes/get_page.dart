import 'package:code_lock/app/modules/onboarding/onboarding_binding.dart';
import 'package:code_lock/app/modules/onboarding/onboarding_screen.dart';
import 'package:code_lock/app/modules/settings/backup_settings_screen.dart';
import 'package:code_lock/app/modules/settings/help_about_screen.dart';
import 'package:code_lock/app/modules/settings/restore_screen.dart';
import 'package:code_lock/app/modules/policy/policy_screen.dart';
import 'package:code_lock/app/modules/safety/safety_tools_screen.dart';
import 'package:code_lock/app/modules/premium/premium_screen.dart';
import 'package:code_lock/app/modules/splash/splash_screen.dart';
import 'package:code_lock/app/modules/assistant/vault_assistant_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/modules/splash/loading_screen.dart';
import 'package:get/get.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/modules/record_detail/description_screen.dart';
import 'package:code_lock/app/modules/record_detail/description_screen_binding.dart';
import 'package:code_lock/app/modules/disclaimer/disclaimer_screen.dart';
import 'package:code_lock/app/modules/disclaimer/disclaimer_screen_binding.dart';
import 'package:code_lock/app/modules/add_field/field_screen.dart';
import 'package:code_lock/app/modules/add_field/field_screen_binding.dart';
import 'package:code_lock/app/modules/edit_field/edit_field_screen.dart';
import 'package:code_lock/app/modules/edit_field/edit_field_screen_binding.dart';
import 'package:code_lock/app/modules/change_passcode/change_codelock.dart';
import 'package:code_lock/app/modules/change_passcode/change_codelock_binding.dart';
import 'package:code_lock/app/modules/language/language_screen.dart';
import 'package:code_lock/app/modules/home/home_screen.dart';
import 'package:code_lock/app/modules/home/home_screen_binding.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen.dart';
import 'package:code_lock/app/modules/add_record/info_add_value_screen_binding.dart';
import 'package:code_lock/app/modules/record_list/information_screen.dart';
import 'package:code_lock/app/modules/record_list/information_screen_binding.dart';
import 'package:code_lock/app/modules/language/language_screen_binding.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_binding.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/modules/settings/setting_screen.dart';
import 'package:code_lock/app/modules/settings/setting_screen_binding.dart';
import 'package:code_lock/app/modules/theme/theme_screen.dart';
import 'package:code_lock/app/modules/start/start_screen.dart';
import 'package:code_lock/app/modules/start/start_screen_binding.dart';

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
    name: AppRoutes.PremiumScreen,
    page: () => const PremiumScreen(isAtStart: true),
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
    page: () => Infoaddvalue(tag: InfoAddValueScreenBinding.put()),
  ),
  GetPage(
    name: AppRoutes.ChangeCodeLockScreen,
    page: () => const ChangeCodeLockScreen(),
    binding: ChangeCodeLockScreenBinding(),
  ),
  GetPage(
    name: AppRoutes.DescriptionScreen,
    page: () => DescriptionScreen(tag: DescriptionScreenBinding.put()),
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
