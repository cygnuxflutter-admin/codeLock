import 'dart:async';
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/biometric_service.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

class SingletonTimer {
  static final SingletonTimer _singleton = SingletonTimer._internal();

  factory SingletonTimer() {
    return _singleton;
  }

  SingletonTimer._internal();

  Timer? _timer;

  /// How long an open ad may hold off the lock. After this the phone was
  /// probably put down.
  static const Duration _adLimit = Duration(minutes: 2);

  /// Watching a full-screen ad takes no taps, but the user is still there.
  bool get _isWatchingAd {
    if (!Get.isRegistered<AdService>() || !AdService.to.isShowingAd) {
      return false;
    }
    final shown = DateTime.now().difference(
        DateTime.fromMillisecondsSinceEpoch(LocalData.getActiveAdStartTime));
    return !shown.isNegative && shown < _adLimit;
  }

  void _lockAppIfNeeded() {
    // Before the first passcode there is nothing to unlock with.
    if (LocalData.getIsLogin != true) return;
    if (!LocalData.getIsAutoLockEnabled) {
      stopTimer();
      return;
    }
    if (BiometricService.instance.isAuthenticating || _isWatchingAd) {
      resetTimer(LocalData.getIsSec.toInt());
      return;
    }
    if (MasterPassword.isLockVisible ||
        Get.currentRoute == AppRoutes.MasterPassword ||
        Get.currentRoute == AppRoutes.StartScreen ||
        Get.currentRoute == AppRoutes.SplashScreen ||
        Get.currentRoute == AppRoutes.LoadingScreen ||
        Get.currentRoute == AppRoutes.PolicyScreen ||
        AppRoutes.isOnboardingRoute(Get.currentRoute)) {
      return;
    }
    // The time can also run out after the user has left the app.
    final isInApp = WidgetsBinding.instance.lifecycleState !=
            AppLifecycleState.paused &&
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.hidden;
    Get.toNamed(
      AppRoutes.MasterPassword,
      arguments: isInApp
          ? MasterPassword.whileInApp
          : const {'returnOnUnlock': true},
    );
  }

  void startTimer() {
    _timer?.cancel();
    if (!LocalData.getIsAutoLockEnabled) return;
    _timer =
        Timer(Duration(seconds: LocalData.getIsSec.toInt()), _lockAppIfNeeded);
  }

  void resetTimer(int value) {
    _timer?.cancel();
    if (!LocalData.getIsAutoLockEnabled) return;
    _timer = Timer(Duration(seconds: value), _lockAppIfNeeded);
  }

  /// Gives the full time again once an ad closes, unless the app is locked.
  void restartAfterAd() {
    if (_timer?.isActive ?? false) startTimer();
  }

  void stopTimer() {
    _timer?.cancel();
  }
}
