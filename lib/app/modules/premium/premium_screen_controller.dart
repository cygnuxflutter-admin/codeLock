import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/premium/premium_store.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/ads/interstitial_ad_manager.dart';
import 'package:get/get.dart';

/// Price, buying and restoring for the Premium screen.
class PremiumScreenController extends GetxController {
  PremiumScreenController({required this.isAtStart});

  final bool isAtStart;

  static const PremiumPlan plan = PremiumPlan.lifetime;

  final PremiumService premium = PremiumService.instance;
  String? price;
  bool isBusy = true;
  bool isComparing = false;

  @override
  void onInit() {
    super.onInit();
    loadPrice();
    if (isAtStart) InterstitialAdManager.instance.preloadForPaywall();
    // A plan may have renewed, or been cancelled in the Play Store.
    if (premium.status?.plan.renews ?? false) _refresh();
  }

  Future<void> _refresh() async {
    await premium.restore();
    update();
  }

  Future<void> loadPrice() async {
    final prices = await premium.prices();
    price = prices[plan];
    isBusy = false;
    update();
  }

  void toggleComparison() {
    isComparing = !isComparing;
    update();
  }

  /// Blocks the buttons during [work], and gives back its message for the user.
  Future<String> run(Future<String> Function() work) async {
    detectOnTap();
    isBusy = true;
    update();
    final message = await work();
    isBusy = false;
    update();
    return message;
  }

  void _report(String step) {
    // A made-up purchase of a debug build is not a sale.
    if (premium.isTestStore) return;
    AnalyticsService.instance.logCustomEvent(
        name: 'premium_buy_$step', parameters: {'at_start': isAtStart ? 1 : 0});
  }

  Future<String> buy() async {
    _report('tap');
    final result = await premium.buy(plan);
    _report(result.name);
    switch (result) {
      case BuyResult.bought:
        return 'Premium is active. Thank you.';
      case BuyResult.waiting:
        return 'Google Play is waiting for your payment. Premium starts by '
            'itself when it arrives.';
      case BuyResult.cancelled:
        return '';
      case BuyResult.failed:
        return 'Premium did not start. If you were charged, tap "Restore '
            'purchase" in a few minutes.';
    }
  }

  Future<String> restore() async {
    if (!await premium.restore()) {
      return 'Google Play did not answer. Check your internet and try again.';
    }
    return premium.isActive.value
        ? 'Premium is active again.'
        : 'No purchase was found. Open the Play Store and check that you use '
            'the Google account you paid with.';
  }
}
