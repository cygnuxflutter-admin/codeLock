import 'dart:async';

import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';

/// What Google Play can sell, and sets the prices of. The app offers only
/// [offered]; the server also understands the plans that renew.
enum PremiumPlan {
  monthly('codelock_premium_monthly', 'Monthly', 'every month'),
  quarterly('codelock_premium_quarterly', 'Quarterly', 'every 3 months'),
  yearly('codelock_premium_yearly', 'Yearly', 'every year'),
  lifetime('codelock_premium_lifetime', 'Lifetime', 'once');

  const PremiumPlan(this.id, this.label, this.isPaid);

  static const List<PremiumPlan> offered = [lifetime];

  final String id;
  final String label;

  /// How often it is paid, for a sentence.
  final String isPaid;

  bool get renews => this != lifetime;

  static PremiumPlan? of(String id) {
    for (final plan in values) {
      if (plan.id == id) return plan;
    }
    return null;
  }
}

enum StoreState { bought, waiting, cancelled, failed }

/// What the store says about one purchase.
class StorePurchase {
  const StorePurchase(this.state,
      {this.plan = PremiumPlan.lifetime,
      this.renews,
      this.token = '',
      this.finish});

  final StoreState state;
  final PremiumPlan plan;

  /// False after the user cancelled a plan. Null when the store does not say.
  final bool? renews;

  /// Proves the purchase to CodeLock's server.
  final String token;

  /// Tells the store that the user got what they paid for. Without it Google
  /// gives the money back after 3 days.
  final Future<void> Function()? finish;
}

/// Where Premium is sold.
abstract class PremiumStore {
  Stream<StorePurchase> get updates;

  /// What can be bought now, with the price in the user's own money.
  Future<Map<PremiumPlan, String>> prices();

  /// What this phone's store account owns. Empty is a sure "nothing"; throws
  /// when the store did not answer.
  Future<List<StorePurchase>> owned();

  /// Opens the store's payment window. False when it could not open.
  Future<bool> buy(PremiumPlan plan);
}

class PlayStore implements PremiumStore {
  final InAppPurchase _play = InAppPurchase.instance;
  final Map<PremiumPlan, ProductDetails> _products = {};

  static StorePurchase _read(PurchaseDetails p) {
    const states = {
      PurchaseStatus.purchased: StoreState.bought,
      PurchaseStatus.restored: StoreState.bought,
      PurchaseStatus.pending: StoreState.waiting,
      PurchaseStatus.canceled: StoreState.cancelled,
      PurchaseStatus.error: StoreState.failed,
    };
    return StorePurchase(
      states[p.status]!,
      plan: PremiumPlan.of(p.productID) ?? PremiumPlan.lifetime,
      renews: p is GooglePlayPurchaseDetails
          ? p.billingClientPurchase.isAutoRenewing
          : null,
      token: p.verificationData.serverVerificationData,
      finish: p.pendingCompletePurchase
          ? () => InAppPurchase.instance.completePurchase(p)
          : null,
    );
  }

  @override
  Stream<StorePurchase> get updates => _play.purchaseStream
      .expand((purchases) => purchases)
      // A window that was closed names no product.
      .where((p) =>
          PremiumPlan.of(p.productID) != null ||
          p.status == PurchaseStatus.canceled ||
          p.status == PurchaseStatus.error)
      .map(_read);

  @override
  Future<Map<PremiumPlan, String>> prices() async {
    if (!await _play.isAvailable()) return {};
    final found = await _play
        .queryProductDetails({for (final plan in PremiumPlan.offered) plan.id});
    _products.clear();
    for (final product in found.productDetails) {
      final plan = PremiumPlan.of(product.id);
      if (plan != null && !_isOffer(product)) _products[plan] = product;
    }
    return {
      for (final plan in PremiumPlan.offered)
        if (_products[plan] != null) plan: _products[plan]!.price
    };
  }

  /// A trial or discount comes as a product of its own. Its first price is not
  /// what the plan costs, so it is not shown as that.
  static bool _isOffer(ProductDetails product) {
    if (product is! GooglePlayProductDetails) return false;
    final index = product.subscriptionIndex;
    return index != null &&
        product.productDetails.subscriptionOfferDetails![index].offerId != null;
  }

  @override
  Future<List<StorePurchase>> owned() async {
    if (!await _play.isAvailable()) throw StateError('Play is not available');
    final found = await _play
        .getPlatformAddition<InAppPurchaseAndroidPlatformAddition>()
        .queryPastPurchases();
    if (found.error != null) throw StateError(found.error!.message);
    return [
      for (final purchase in found.pastPurchases)
        if (PremiumPlan.of(purchase.productID) != null) _read(purchase)
    ];
  }

  @override
  Future<bool> buy(PremiumPlan plan) async {
    if (_products[plan] == null) await prices();
    final product = _products[plan];
    return product != null &&
        await _play.buyNonConsumable(
            purchaseParam: PurchaseParam(productDetails: product));
  }
}

/// Stands in for Google Play in a debug build until a product exists there.
/// Its made-up purchases work only with a server in test mode.
class TestStore implements PremiumStore {
  TestStore() : assert(kDebugMode);

  final StreamController<StorePurchase> _updates = StreamController.broadcast();

  static String get _token => LocalData.getText(SharedKey.testPurchase);

  @override
  Stream<StorePurchase> get updates => _updates.stream;

  @override
  Future<Map<PremiumPlan, String>> prices() async =>
      const {PremiumPlan.lifetime: '₹999'};

  /// The plan is in the token, which looks like "test-monthly-1".
  static StorePurchase _receipt() => StorePurchase(StoreState.bought,
      token: _token,
      plan: PremiumPlan.values.firstWhere(
          (plan) => plan.name == _token.split('-')[1],
          orElse: () => PremiumPlan.lifetime));

  @override
  Future<List<StorePurchase>> owned() async =>
      _token.isEmpty ? [] : [_receipt()];

  @override
  Future<bool> buy(PremiumPlan plan) async {
    final kind = plan == PremiumPlan.lifetime ? 'active' : plan.name;
    await LocalData.setText(SharedKey.testPurchase,
        'test-$kind-${DateTime.now().millisecondsSinceEpoch}');
    _updates.add(_receipt());
    return true;
  }

  /// As if Google had given the money back.
  static Future<void> forget() => LocalData.setText(SharedKey.testPurchase, '');
}
