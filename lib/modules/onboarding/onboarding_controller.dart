import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/enums.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

class _MountedOnboardingStep {
  final int stepIndex;
  final Object token;

  const _MountedOnboardingStep({
    required this.stepIndex,
    required this.token,
  });
}

class OnboardingController extends GetxController {
  static const int totalPages = 4;

  static const List<String> stepScreenNames = [
    'onboarding_screen',
    'onboarding_screen_2',
    'onboarding_screen_3',
    'onboarding_screen_4',
  ];

  final List<_MountedOnboardingStep> _mountedSteps = [];

  static OnboardingController get to =>
      Get.isRegistered<OnboardingController>()
          ? Get.find<OnboardingController>()
          : Get.put<OnboardingController>(OnboardingController());

  bool isFromSettings({dynamic arguments}) {
    if (arguments is Map && arguments['fromSettings'] == true) {
      return true;
    }
    final getArgs = Get.arguments;
    if (getArgs is Map && getArgs['fromSettings'] == true) {
      return true;
    }
    return LocalData.getIsLogin == true;
  }

  String routeForStep(int stepIndex) {
    final safeIndex = stepIndex.clamp(0, totalPages - 1);
    return AppRoutes.onboardingRoutes[safeIndex];
  }

  String screenNameForStep(int stepIndex) {
    final safeIndex = stepIndex.clamp(0, totalPages - 1);
    return stepScreenNames[safeIndex];
  }

  void registerMountedStep(int stepIndex, Object token) {
    _mountedSteps.add(_MountedOnboardingStep(stepIndex: stepIndex, token: token));
  }

  void unregisterMountedStep(Object token) {
    _mountedSteps.removeWhere((entry) => identical(entry.token, token));
  }

  bool _isStepMounted(int stepIndex) {
    return _mountedSteps.any((entry) => entry.stepIndex == stepIndex);
  }

  void _runWithInterstitial({
    required String screenName,
    required VoidCallback onProceed,
  }) {
    if (Get.isRegistered<AdService>()) {
      AdService.to.onActionClick(
        screenName: screenName,
        onProceed: onProceed,
      );
    } else {
      onProceed();
    }
  }

  void goToNextScreen(int currentStepIndex, {dynamic arguments}) {
    HapticFeedback.lightImpact();
    final screenName = screenNameForStep(currentStepIndex);
    final resolvedArgs = arguments ?? Get.arguments;

    if (currentStepIndex < totalPages - 1) {
      final nextRoute = routeForStep(currentStepIndex + 1);
      _runWithInterstitial(
        screenName: screenName,
        onProceed: () {
          Get.toNamed(nextRoute, arguments: resolvedArgs);
        },
      );
    } else {
      completeOnboarding(screenName: screenName, arguments: resolvedArgs);
    }
  }

  void previousScreen() {
    HapticFeedback.lightImpact();
    Get.back();
  }

  void goToStep(
    int targetStepIndex, {
    required int currentStepIndex,
    dynamic arguments,
  }) {
    if (targetStepIndex < 0 ||
        targetStepIndex >= totalPages ||
        targetStepIndex == currentStepIndex) {
      return;
    }

    HapticFeedback.selectionClick();
    final screenName = screenNameForStep(currentStepIndex);
    final resolvedArgs = arguments ?? Get.arguments;
    final targetRoute = routeForStep(targetStepIndex);

    _runWithInterstitial(
      screenName: screenName,
      onProceed: () {
        if (targetStepIndex < currentStepIndex &&
            _isStepMounted(targetStepIndex)) {
          Get.until((route) => route.settings.name == targetRoute);
        } else if (targetStepIndex < currentStepIndex) {
          Get.offNamed(targetRoute, arguments: resolvedArgs);
        } else {
          Get.toNamed(targetRoute, arguments: resolvedArgs);
        }
      },
    );
  }

  Future<void> completeOnboarding({
    String? screenName,
    dynamic arguments,
  }) async {
    HapticFeedback.mediumImpact();
    final fromSettings = isFromSettings(arguments: arguments);
    final resolvedScreenName = screenName ?? stepScreenNames.last;
    await LocalData.setIsOnboardingDone(true);

    _runWithInterstitial(
      screenName: resolvedScreenName,
      onProceed: () {
        if (fromSettings) {
          Get.until(
            (route) =>
                !AppRoutes.isOnboardingRoute(route.settings.name) ||
                route.isFirst,
          );
        } else {
          dashBoardMenu.value = DashBoardMenu.startScreen;
          Get.offAllNamed(AppRoutes.StartScreen);
        }
      },
    );
  }

  Future<void> skipOnboarding({
    String? screenName,
    dynamic arguments,
  }) async {
    HapticFeedback.lightImpact();
    final fromSettings = isFromSettings(arguments: arguments);
    await LocalData.setIsOnboardingDone(true);

    if (fromSettings) {
      Get.until(
        (route) =>
            !AppRoutes.isOnboardingRoute(route.settings.name) || route.isFirst,
      );
    } else {
      dashBoardMenu.value = DashBoardMenu.startScreen;
      Get.offAllNamed(AppRoutes.StartScreen);
    }
  }

  /// Launches the live interactive spotlight tour directly on [HomeScreen].
  Future<void> launchLiveHomeTour() async {
    HapticFeedback.mediumImpact();
    await LocalData.setIsOnboardingDone(true);
    await LocalData.setIsHomeCoachDone(false);
    await LocalData.setIsQuickGuideDismissed(false);
    Get.offAllNamed(AppRoutes.HomeScreen, arguments: {'startTour': true});
  }
}
