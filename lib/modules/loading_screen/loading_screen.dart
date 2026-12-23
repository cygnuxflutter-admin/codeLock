import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/enums.dart';
import 'package:code_lock/modules/policy/policy_screen.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/network_security_service.dart';
import 'package:code_lock/widget/brand_launch_view.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Decides where a launch goes: onboarding, setup or the lock screen. It looks
/// the same as the splash screen and adds no waiting time of its own.
class LoadingScreen extends StatefulWidget {
  const LoadingScreen({Key? key}) : super(key: key);

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

class _LoadingScreenState extends State<LoadingScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _continue());
  }

  Future<void> _continue() async {
    if (!mounted) return;
    await NetworkSecurityService.instance
        .ensureConnectionAndNoAdBlocker(context);
    if (!mounted) return;

    if (!PolicyScreen.isAccepted) {
      Get.offAndToNamed(AppRoutes.PolicyScreen);
      return;
    }

    if (LocalData.getIsLogin == true) {
      dashBoardMenu.value = DashBoardMenu.masterPassword;
      Get.offAndToNamed(AppRoutes.MasterPassword);
      return;
    }
    dashBoardMenu.value = DashBoardMenu.startScreen;
    Get.offAndToNamed(LocalData.getIsOnboardingDone
        ? AppRoutes.StartScreen
        : AppRoutes.OnboardingScreen);
  }

  @override
  Widget build(BuildContext context) {
    return const PopScope(
      canPop: false,
      child: Scaffold(body: BrandLaunchView(showProgress: true)),
    );
  }
}
