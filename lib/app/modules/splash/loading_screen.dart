import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/enums.dart';
import 'package:code_lock/app/modules/policy/policy_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/security/network_security_service.dart';
import 'package:code_lock/app/modules/splash/widgets/brand_launch_view.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Decides where a launch goes: the first-time start, setup or the lock screen. It looks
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
        .ensureConnection(context);
    if (!mounted) return;

    if (LocalData.getIsLogin == true) {
      if (!PolicyScreen.isAccepted) {
        Get.offAndToNamed(AppRoutes.PolicyScreen);
        return;
      }
      dashBoardMenu.value = DashBoardMenu.masterPassword;
      Get.offAndToNamed(AppRoutes.MasterPassword);
      return;
    }
    dashBoardMenu.value = DashBoardMenu.startScreen;
    Get.offAndToNamed(AppRoutes.StartScreen);
  }

  @override
  Widget build(BuildContext context) {
    return const PopScope(
      canPop: false,
      child: Scaffold(body: BrandLaunchView(showProgress: true)),
    );
  }
}
