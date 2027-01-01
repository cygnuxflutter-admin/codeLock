import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_alertdialogbox.dart';
import 'package:code_lock/app/core/widgets/code_lock_message.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The Pro colors, which one video opens for seven days.
class ProThemes {
  ProThemes._();

  static ThemeController get _themes => ThemeController.instance;

  /// False when no video can be shown. Then nothing is locked.
  static bool get isGated => AdService.isRewardedAdActiveFor('theme_screen');

  static bool get isPickerLocked => isGated && _themes.isCustomPickerLocked;

  /// Runs [action], after the video when it is locked.
  static void use(
    BuildContext context, {
    required bool isLocked,
    required Future<void> Function() action,
  }) =>
      isLocked ? ask(context, afterUnlock: action) : action();

  /// Offers the video.
  static void ask(BuildContext context,
      {Future<void> Function()? afterUnlock}) {
    detectOnTap();
    CodeLockAlertDialogbox(
      context,
      titletext: 'Unlock Pro Themes?',
      text:
          'Watch 1 short rewarded video to unlock all Pro Accent Styles, Surface Themes & Custom Color Pickers free for 7 days.',
      first: allLanguages?.notNow ?? 'Not Now',
      second: 'Watch Ad',
      NoOnPressed: () {
        detectOnTap();
        Get.back();
      },
      YesOnPressed: () {
        detectOnTap();
        Get.back();
        if (Get.isRegistered<AdService>()) {
          AdService.to.showRewardedAd(
            screenName: 'theme_screen',
            context: context,
            loadingMessage: 'Loading rewarded ad to unlock Pro themes...',
            onRewardEarned: () => _unlock(context, afterUnlock),
            onFailed: () => _unlock(context, afterUnlock),
          );
        } else {
          _unlock(context, afterUnlock);
        }
      },
    );
  }

  /// Also when the video could not be loaded: that is not the user's fault.
  static Future<void> _unlock(
      BuildContext context, Future<void> Function()? afterUnlock) async {
    await _themes.unlockProThemes();
    await afterUnlock?.call();
    if (!context.mounted) return;
    showCodeLockToast(
      context,
      text: 'Pro Themes & Custom Colors unlocked for 7 days!',
    );
  }
}
