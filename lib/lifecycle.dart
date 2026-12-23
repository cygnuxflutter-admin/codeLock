
import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/analytics_service.dart';
import 'package:code_lock/services/biometric_service.dart';
import 'package:code_lock/services/network_security_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'app_routes.dart';
import 'custom/enums.dart';

bool isAdShown = false;

class AppLifecycleObserver extends WidgetsBindingObserver {
  bool isFirstTime = true;

  bool get _shouldSuppressRelock {
    if (BiometricService.instance.isAuthenticating ||
        BiometricService.instance.wasRecentlyAuthenticating) {
      return true;
    }
    if (Get.isRegistered<AdService>() &&
        (AdService.to.isShowingAd ||
            AdService.to.wasAdRecentlyDismissed ||
            AdService.to.isIntentSuppressed)) {
      return true;
    }
    return false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // If an ad is currently open (e.g. Interstitial, App Open), was recently dismissed,
    // or an in-app biometric/external intent prompt is active, ignore transient
    // pause/resume so it does not trigger app re-lock.
    if (_shouldSuppressRelock) {
      if (state == AppLifecycleState.detached &&
          Get.isRegistered<AdService>() &&
          AdService.to.isShowingAd) {
        final adType = LocalData.getActiveAdType;
        final screen = LocalData.getActiveAdScreen;
        final unit = LocalData.getActiveAdUnitId;
        final startTime = LocalData.getActiveAdStartTime;
        int sec = 0;
        if (startTime > 0) {
          sec = ((DateTime.now().millisecondsSinceEpoch - startTime) / 1000).round();
        }
        AnalyticsService.instance.logAdAppExit(
          adType: adType.isNotEmpty ? adType : 'interstitial',
          screenName: screen.isNotEmpty ? screen : AnalyticsService.instance.currentScreen,
          unitId: unit,
          viewDurationSeconds: sec,
          exitReason: 'app_detached_lifecycle',
        );
      }
      return;
    }

    switch (state) {
      case AppLifecycleState.inactive:
        break;
      case AppLifecycleState.paused:
        isAdShown = false;
        isFirstTime = false;
        AnalyticsService.instance.onScreenExited(
          screenName: AnalyticsService.instance.currentScreen,
          exitAction: 'app_paused',
        );
        break;
      case AppLifecycleState.resumed:
        AnalyticsService.instance.onScreenEntered(
          AnalyticsService.instance.currentScreen,
          previousScreen: 'app_resumed',
        );
        onResume();
        break;
      case AppLifecycleState.detached:
        AnalyticsService.instance.onScreenExited(
          screenName: AnalyticsService.instance.currentScreen,
          exitAction: 'app_detached',
        );
        break;
      default:
        break;
    }
  }

  void onResume() {
    if (Get.context != null) {
      NetworkSecurityService.instance.ensureConnectionAndNoAdBlocker(Get.context!);
    }

    if (isFirstTime == true) {
      isFirstTime = false;
    } else {
      // Do not interrupt Splash Screen, Loading Screen, or if already on MasterPassword
      final currentRoute = Get.currentRoute;
      if (currentRoute == AppRoutes.SplashScreen ||
          currentRoute == AppRoutes.LoadingScreen ||
          currentRoute == AppRoutes.PolicyScreen ||
          currentRoute == AppRoutes.MasterPassword ||
          MasterPassword.isLockVisible) {
        return;
      }

      if (!isAdShown) {
        SingletonTimer().stopTimer();
        if (LocalData.getIsLogin == false || LocalData.getIsLogin == null) {
          if (currentRoute != AppRoutes.StartScreen &&
              !AppRoutes.isOnboardingRoute(currentRoute) &&
              currentRoute != AppRoutes.LanguageScreen) {
            Get.offAllNamed(AppRoutes.StartScreen);
          }
          dashBoardMenu.value = DashBoardMenu.startScreen;
        } else {
          dashBoardMenu.value = DashBoardMenu.masterPassword;
          Get.toNamed(
            AppRoutes.MasterPassword,
            arguments: const {'returnOnUnlock': true},
          );
        }
      }
      isAdShown = true;
    }
  }
}