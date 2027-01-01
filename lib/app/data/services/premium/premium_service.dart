import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:code_lock/app/core/values/app_urls.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/premium/premium_store.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/api_log.dart';
import 'package:code_lock/app/data/services/config/config_server.dart';
import 'package:code_lock/app/data/services/ads/install_source.dart';
import 'package:code_lock/app/data/services/config/network_log.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/data/services/config/update_service.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;

enum BuyResult { bought, waiting, cancelled, failed }

/// What this phone has, for the Premium screen.
class PremiumStatus {
  const PremiumStatus(this.plan, {this.renews = false, this.until, this.other});

  final PremiumPlan plan;

  /// Whether Google Play charges again on [until].
  final bool renews;

  /// The last day that is paid. Null for Lifetime, and while only Google Play
  /// on the phone has confirmed the purchase.
  final DateTime? until;

  /// A plan that still renews although Lifetime was bought.
  final PremiumPlan? other;

  Map<String, dynamic> toJson() => {
        'plan': plan.id,
        'renews': renews,
        'until': until?.toIso8601String(),
        'other': other?.id,
      };

  static PremiumStatus? read(String text) {
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      return PremiumStatus(
        PremiumPlan.of(json['plan'])!,
        renews: json['renews'] == true,
        until: DateTime.tryParse(json['until'] ?? ''),
        other: PremiumPlan.of(json['other'] ?? ''),
      );
    } catch (_) {
      return null;
    }
  }
}

/// Whether this phone has Premium.
///
/// There is no login. Google Play on the phone knows what its account owns,
/// also after a reinstall or on a new phone. CodeLock's server checks a new
/// purchase with Google, so that a made-up one does not count, and a plan that
/// renews again after each paid period.
class PremiumService {
  PremiumService._();
  static final PremiumService instance = PremiumService._();

  /// Turns ads off and limits away. Kept on the phone, so it works offline.
  final ValueNotifier<bool> isActive = ValueNotifier(false);

  /// Null for a free user.
  PremiumStatus? get status => isActive.value
      ? PremiumStatus.read(LocalData.getText(SharedKey.premiumStatus))
      : null;

  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  /// Not sold on iPhone yet, so nothing is limited there either.
  static bool get isSold => defaultTargetPlatform == TargetPlatform.android;

  /// Whether the app shows Premium: to anyone when the panel says so, and
  /// always to who has it.
  static bool get isShown =>
      isSold &&
      (instance.isActive.value ||
          RemoteConfigService.instance.isPremiumVisible);

  PremiumStore? _store;
  Future<PremiumStore>? _choosing;
  StreamSubscription<StorePurchase>? _updates;
  Completer<BuyResult>? _buying;

  @visibleForTesting
  static http.Client? clientForTesting;

  bool get isTestStore => _store is TestStore;

  @visibleForTesting
  void useForTesting(PremiumStore? store) {
    _updates?.cancel();
    _updates = null;
    _buying = null;
    _store = store;
    isActive.value = LocalData.getFlag(SharedKey.premiumActive);
  }

  /// At every start: shows what is known, then asks the store.
  Future<void> start() async {
    isActive.value = isSold && LocalData.getFlag(SharedKey.premiumActive);
    if (isSold) await restore();
  }

  Future<PremiumStore> _open() async {
    final store = _store ??= await (_choosing ??= _choose());
    _updates ??= store.updates.listen(_onUpdate);
    return store;
  }

  static Future<PremiumStore> _choose() async {
    final play = PlayStore();
    return kDebugMode && (await _pricesIn(play)).isEmpty ? TestStore() : play;
  }

  static Future<Map<PremiumPlan, String>> _pricesIn(PremiumStore store) async {
    try {
      return await store.prices().timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('[Premium] No price: $e');
      return {};
    }
  }

  /// What can be bought right now, and for how much.
  Future<Map<PremiumPlan, String>> prices() async => _pricesIn(await _open());

  /// Asks the store what its account owns. False when it did not answer; then
  /// everything stays as it was, but a plan not long after its last paid day.
  Future<bool> restore() async {
    try {
      final store = await _open();
      final owned = [
        for (final purchase
            in await store.owned().timeout(const Duration(seconds: 15)))
          if (purchase.state == StoreState.bought) purchase
      ]..sort((a, b) => b.plan.index - a.plan.index);
      final plans = owned.where((p) => p.plan.renews && p.renews != false);
      // With more than one, a refused purchase does not hide a good one.
      bool isAccepted = false;
      for (final purchase in owned) {
        isAccepted = await _accept(purchase,
            other: purchase.plan.renews || plans.isEmpty
                ? null
                : plans.first.plan);
        if (isAccepted) break;
      }
      if (!isAccepted) {
        // Never bought, not paid yet, ended, or the money went back.
        await _set(false);
      }
      return true;
    } catch (e) {
      debugPrint('[Premium] The store did not answer: $e');
      final until = status?.until;
      if (until != null &&
          now().isAfter(until.add(const Duration(days: 3)))) {
        await _set(false);
      }
      return false;
    }
  }

  Future<BuyResult> buy(PremiumPlan plan) async {
    // Google Play never answered an earlier try.
    _buying?.complete(BuyResult.cancelled);
    final result = _buying = Completer<BuyResult>();
    // The payment window is not a reason to lock the vault.
    _keepUnlocked(true);
    try {
      if (!await (await _open()).buy(plan)) return BuyResult.failed;
      return await result.future;
    } catch (e) {
      debugPrint('[Premium] Could not buy: $e');
      return BuyResult.failed;
    } finally {
      if (_buying == result) _buying = null;
      Future.delayed(
          const Duration(seconds: 2), () => _keepUnlocked(false));
    }
  }

  void _keepUnlocked(bool isOn) {
    if (Get.isRegistered<AdService>()) AdService.to.isIntentSuppressed = isOn;
  }

  /// Also called without [buy], for example when a late payment arrives.
  Future<void> _onUpdate(StorePurchase purchase) async {
    var result = BuyResult.failed;
    if (purchase.state == StoreState.bought) {
      final old = status;
      // A renewal, or a late payment for a plan, does not replace Lifetime.
      if (purchase.plan.renews && old?.plan == PremiumPlan.lifetime) {
        await restore();
        result = BuyResult.bought;
      } else if (await _accept(purchase,
          other: purchase.plan.renews || old == null || !old.renews
              ? null
              : old.plan)) {
        result = BuyResult.bought;
      }
    } else if (purchase.state == StoreState.waiting) {
      result = BuyResult.waiting;
    } else if (purchase.state == StoreState.cancelled) {
      result = BuyResult.cancelled;
    } else if (await restore() && isActive.value) {
      // "You already own this" also comes as an error.
      result = BuyResult.bought;
    }
    _buying?.complete(result);
    _buying = null;
  }

  Future<bool> _accept(StorePurchase purchase, {PremiumPlan? other}) async {
    final isKnown =
        LocalData.getText(SharedKey.premiumReported) == purchase.token;
    DateTime? until = isKnown
        ? PremiumStatus.read(LocalData.getText(SharedKey.premiumStatus))?.until
        : null;
    bool? renews = purchase.renews;
    // The test store cannot know what "npm run notify" changed on the server.
    if (!isKnown || isTestStore || (until != null && now().isAfter(until))) {
      final answer = await _ask(purchase);
      if (answer != null) {
        if (answer['active'] != true) {
          await _set(false);
          return false;
        }
        until = DateTime.tryParse('${answer['expiry_date']}')?.toLocal();
        renews ??= answer['auto_renew'] == true;
        await LocalData.setText(SharedKey.premiumReported, purchase.token);
      }
      // No answer: whoever paid gets it now, and the next start reports it.
    }
    await LocalData.setText(
        SharedKey.premiumStatus,
        jsonEncode(PremiumStatus(purchase.plan,
            renews: purchase.plan.renews && (renews ?? true),
            until: until,
            other: other)));
    await _set(true);
    try {
      await purchase.finish?.call();
    } catch (e) {
      debugPrint('[Premium] Will be confirmed at the next start: $e');
    }
    return true;
  }

  Future<void> _set(bool isOn) async {
    await LocalData.setFlag(SharedKey.premiumActive, isOn);
    isActive.value = isOn;
  }

  /// Has the server check a purchase with Google. Null when it cannot now.
  static Future<Map<String, dynamic>?> _ask(StorePurchase purchase) async {
    final uri = ConfigServer.addressOf(AppUrls.verifyPurchase);
    if (uri == null) return null;
    final client = clientForTesting ?? http.Client();
    try {
      NetworkLog.record(NetworkUse.premium);
      final version = await UpdateService.instance.getCurrentAppVersion();
      final body = {
        'install_id': await _installId(),
        'purchase_token': purchase.token,
        'product_id': purchase.plan.id,
        'source':
            InstallSource.isPaid ? InstallSource.paid : InstallSource.organic,
        'app_version': version,
      };
      ApiLog.request('POST', uri, body);
      final response = await client
          .post(uri,
              headers: {'content-type': 'application/json'},
              body: jsonEncode(body))
          .timeout(const Duration(seconds: 15));
      ApiLog.response('POST', uri, response);
      if (response.statusCode == 400) return {'active': false};
      if (response.statusCode != 200) return null;
      return jsonDecode(response.body)['premium'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('[Premium] The server did not answer: $e');
      return null;
    } finally {
      if (clientForTesting == null) client.close();
    }
  }

  /// A random number for this install. Only buyers get one.
  static Future<String> _installId() async {
    final saved = LocalData.getText(SharedKey.installId);
    if (saved.isNotEmpty) return saved;
    final random = Random.secure();
    final bytes = List.generate(16, (_) => random.nextInt(256));
    bytes[6] = bytes[6] & 0x0f | 0x40;
    bytes[8] = bytes[8] & 0x3f | 0x80;
    final hex =
        bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    final id = [
      hex.substring(0, 8),
      hex.substring(8, 12),
      hex.substring(12, 16),
      hex.substring(16, 20),
      hex.substring(20),
    ].join('-');
    await LocalData.setText(SharedKey.installId, id);
    return id;
  }
}
