import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:in_app_review/in_app_review.dart';

/// Asks the store for its own rating box at the visit set in the admin panel.
/// The store decides whether it appears, and never tells the app. So nothing
/// may depend on it, and no question such as "Do you like it?" comes before.
class RatingService {
  RatingService._();

  /// The store shows the box rarely, and a second request soon is wasted.
  static const Duration _pause = Duration(days: 30);

  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  @visibleForTesting
  static InAppReview store = InAppReview.instance;

  static int get _visits =>
      int.tryParse(LocalData.getText(SharedKey.ratingVisits)) ?? 0;

  /// One fresh start of the app with the passcode.
  static Future<void> countVisit() =>
      LocalData.setText(SharedKey.ratingVisits, '${_visits + 1}');

  static bool get isDue {
    final config = RemoteConfigService.instance;
    if (!config.isRatingEnabled || _visits < config.ratingAfterVisits) {
      return false;
    }
    final last = int.tryParse(LocalData.getText(SharedKey.ratingAskedAt));
    if (last == null) return true;
    final age = now().difference(DateTime.fromMillisecondsSinceEpoch(last));
    return age.isNegative || age >= _pause;
  }

  static Future<void> ask() async {
    try {
      // Also without a store, or it would be tried at each visit.
      await LocalData.setText(
          SharedKey.ratingAskedAt, '${now().millisecondsSinceEpoch}');
      if (!await store.isAvailable()) return;
      AnalyticsService.instance.logCustomEvent(name: 'rating_asked');
      // The box lies over the app, which must not lock itself for that.
      _keepUnlocked(true);
      await store.requestReview();
    } catch (e) {
      debugPrint('[Rating] The store did not answer: $e');
    } finally {
      // The app comes back a moment after the box closed.
      Future.delayed(const Duration(seconds: 1), () => _keepUnlocked(false));
    }
  }

  static void _keepUnlocked(bool isOn) {
    if (Get.isRegistered<AdService>()) AdService.to.isIntentSuppressed = isOn;
  }
}
