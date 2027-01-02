import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/modules/safety/simple_mode.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/data/services/rating/rating_service.dart';
import 'package:code_lock/app/data/services/vault/shortcut_service.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

/// What Home may ask for by itself after an unlock. Never two at once.
enum HomeOffer { premium, rating }

/// The Premium screen between the passcode and Home: once after the first
/// passcode, then again after the days set in the admin panel. With the screen
/// turned off there, a popup on Home can take its place.
class Paywall {
  Paywall._();

  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  static HomeOffer? _offer;

  static bool get isDue =>
      RemoteConfigService.instance.isPaywallEnabled && _isTime;

  static bool get _isTime {
    final config = RemoteConfigService.instance;
    if (!PremiumService.isSold ||
        PremiumService.instance.isActive.value ||
        !config.isPremiumVisible ||
        SimpleMode.isOn ||
        // A shortcut on the phone's home screen goes straight to its place.
        ShortcutService.instance.pendingAction != null) {
      return false;
    }
    final last = int.tryParse(LocalData.getText(SharedKey.paywallShownAt));
    if (last == null) return true;
    final age = now().difference(DateTime.fromMillisecondsSinceEpoch(last));
    return age.isNegative || age.inDays >= config.paywallEveryDays;
  }

  static Future<void> markShown() => LocalData.setText(
      SharedKey.paywallShownAt, '${now().millisecondsSinceEpoch}');

  /// What this opening of Home may show. Given out once per unlock.
  static HomeOffer? takeOffer() {
    final offer = _offer;
    _offer = null;
    return offer;
  }

  static HomeOffer? get _dueOffer {
    if (RemoteConfigService.instance.isPremiumPopupEnabled && _isTime) {
      return HomeOffer.premium;
    }
    return RatingService.isDue ? HomeOffer.rating : null;
  }

  /// Goes on after the passcode. A new user, who has just chosen it, sees the
  /// app before any offer.
  static Future<void> openHome({bool isNewUser = false}) async {
    await RatingService.countVisit();
    _offer = isNewUser || isDue ? null : _dueOffer;
    if (!isDue) {
      Get.offAllNamed(AppRoutes.HomeScreen);
      return;
    }
    await markShown();
    Get.offAllNamed(AppRoutes.PremiumScreen);
  }

  /// A buyer goes to Home without an ad.
  static void close() {
    if (PremiumService.instance.isActive.value) return _goHome();
    AdService.onPaywallClosed(onProceed: _goHome);
  }

  /// The vault may have locked itself meanwhile. Then the lock stays on top.
  static void _goHome() {
    if (!MasterPassword.isLockVisible) Get.offAllNamed(AppRoutes.HomeScreen);
  }
}
