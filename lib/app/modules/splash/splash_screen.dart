import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/modules/policy/policy_screen.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/ads/app_open_manager.dart';
import 'package:code_lock/app/data/services/security/network_security_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/data/services/config/update_service.dart';
import 'package:code_lock/app/modules/splash/widgets/brand_launch_view.dart';
import 'package:code_lock/app/core/widgets/code_lock_force_update_dialog.dart';

/// First Flutter screen. Settles consent, updates and the optional cold-start
/// ad, then hands over to the loading step.
class SplashScreen extends StatefulWidget {
  const SplashScreen({Key? key}) : super(key: key);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _isNavigating = false;

  @override
  void initState() {
    super.initState();
    _startColdStartFlow();
  }

  void _startColdStartFlow() {
    // Long enough for the brand to register, short enough not to be a wait.
    Future.delayed(const Duration(milliseconds: 600), () async {
      if (!mounted) return;

      // Verify network connectivity
      await NetworkSecurityService.instance
          .ensureConnection(context);
      if (!mounted) return;

      // Consent, Remote Config and the ad SDK have to be settled before the
      // cold-start ad can be decided. A slow network must not hold the app up.
      if (Get.isRegistered<AdService>()) {
        await AdService.to.whenReady.timeout(
          const Duration(seconds: 3),
          onTimeout: () {},
        );
        if (!mounted) return;
      }

      // 1. Check for Force Update or Flexible Update from Firebase
      final updateDetails = await UpdateService.instance.checkForUpdate();
      if (!mounted) return;

      if (updateDetails.isMandatory) {
        // App version is below minimum required version: halt cold start ads and present non-dismissible dialog
        await CodeLockForceUpdateDialog.show(context, details: updateDetails);
        return;
      } else if (updateDetails.hasUpdate) {
        // Optional flexible update available: present update dialog with 'Maybe Later' option
        await CodeLockForceUpdateDialog.show(context, details: updateDetails);
        if (!mounted) return;
        _navigateToNextScreen();
        return;
      }

      // No ad before the privacy terms are accepted.
      if (!PolicyScreen.isAccepted) {
        _navigateToNextScreen();
        return;
      }

      // 2. Smart Timeout Buffer from Remote Config (Default 5s)
      final timeoutDuration = Duration(
        seconds: RemoteConfigService.instance.splashTimeoutSeconds,
      );

      // Trigger Cold-Start App Open Ad Flow
      AppOpenManager.instance.showSplashAdWithTimeout(
        timeout: timeoutDuration,
        onProceed: _navigateToNextScreen,
      );
    });
  }

  /// Clean navigation away from Splash Screen
  void _navigateToNextScreen() {
    if (!mounted || _isNavigating) return;
    _isNavigating = true;

    // Navigate to next screen (Loading / Main Screen)
    Get.offAndToNamed(AppRoutes.LoadingScreen);
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      ThemeController.instance.themeVersion.value;
      return const Scaffold(body: BrandLaunchView());
    });
  }
}
