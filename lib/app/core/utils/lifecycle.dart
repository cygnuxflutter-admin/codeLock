
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_block_guard.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:code_lock/app/data/services/security/network_security_service.dart';
import 'package:code_lock/app/data/services/security/security_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/enums.dart';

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

  /// Time the user may spend in a sign-in, file or fingerprint window that
  /// CodeLock opened itself.
  static const Duration _promptLimit = Duration(minutes: 2);

  /// Whether to lock after [away] although an ad or prompt was open. An ad is
  /// part of the app, so any time away means the user left.
  static bool mustLockAfter(Duration? away, {required bool isPrompt}) =>
      away != null &&
      away > (isPrompt ? _promptLimit : const Duration(seconds: 1));

  Future<void> _lockIfUserLeft({required bool isPrompt}) async {
    final away = await SecurityService.instance.takeTimeAway();
    if (!mustLockAfter(away, isPrompt: isPrompt)) return;
    isAdShown = false;
    isFirstTime = false;
    onResume();
  }

  /// The phone may have been left while an ad or prompt was open, and come back
  /// after it closed. Then nothing reset the flags below, so the time away decides.
  Future<void> _resume() async {
    final timeAway = SecurityService.instance.takeTimeAway();
    if ((isAdShown || isFirstTime) &&
        mustLockAfter(await timeAway, isPrompt: false)) {
      isAdShown = false;
      isFirstTime = false;
    }
    onResume();
  }

  bool get _isPromptOpen =>
      BiometricService.instance.isAuthenticating ||
      BiometricService.instance.wasRecentlyAuthenticating ||
      (Get.isRegistered<AdService>() && AdService.to.isIntentSuppressed);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // If an ad is currently open (e.g. Interstitial, App Open), was recently dismissed,
    // or an in-app biometric/external intent prompt is active, ignore transient
    // pause/resume so it does not trigger app re-lock.
    if (_shouldSuppressRelock) {
      if (state == AppLifecycleState.resumed) {
        _lockIfUserLeft(isPrompt: _isPromptOpen);
      }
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
        _resume();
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
    AdBlockGuard.instance.check();
    if (Get.context != null) {
      NetworkSecurityService.instance.ensureConnection(Get.context!);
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