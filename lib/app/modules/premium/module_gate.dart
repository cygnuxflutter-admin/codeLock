import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/modules/premium/premium_screen.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/ads/ad_unit_validator.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

enum _Choice { video, premium }

/// Runs [onAllowed] if a free user may use [module] once more. Otherwise offers
/// what the panel chose, a video, Premium or both, and runs it after that.
/// [name] is what a locked thing is called.
Future<void> openModule(
  BuildContext context,
  AppModule module, {
  required VoidCallback onAllowed,
  String scope = '',
  String name = '',
  int pending = 0,
  Iterable<String> removed = const [],
}) async {
  Future<ModuleCheck> check() => ModuleAccess.check(module,
      scope: scope, pending: pending, removed: removed);
  final now = await check();
  if (now.isAllowed && module == AppModule.lockedCategory) {
    await ModuleAccess.categoryOpened(scope);
  }
  if (!context.mounted) return;
  if (now.isAllowed) return onAllowed();

  final canShowAd = now.adsLeft > 0 && _hasRewardedAds;
  // Without videos, Premium is offered also where a video should open it.
  final canBuy = RemoteConfigService.instance.isPremiumVisible &&
      (!canShowAd || ModuleRule.of(module).unlockWith != UnlockWith.ad);
  // Nothing could ever open it, or only money the user's own records.
  if (!canShowAd && (!canBuy || now.hasRecords)) return onAllowed();

  // Never which category: its name is the user's own.
  void report(String step) {
    if (module != AppModule.lockedCategory) return;
    AnalyticsService.instance.logCustomEvent(name: 'locked_category_$step');
  }

  report('prompt');
  final choice = await showModalBottomSheet<_Choice>(
    context: context,
    isScrollControlled: true,
    backgroundColor: CodeLockColor.bgGradientStart,
    builder: (_) => _LimitSheet(
        module: module,
        name: name,
        check: now,
        showAd: canShowAd,
        showPremium: canBuy),
  );
  report(choice?.name ?? 'not_now');
  if (!context.mounted) return;
  if (choice == _Choice.premium) {
    await PremiumScreen.open();
    if (context.mounted && PremiumService.instance.isActive.value) onAllowed();
  } else if (choice == _Choice.video) {
    AdService.to.showRewardedAd(
      context: context,
      onRewardEarned: () async {
        await ModuleAccess.adWatched(module, scope: scope);
        if (!context.mounted) return;
        // Asks again while more videos are needed.
        await openModule(context, module,
            onAllowed: onAllowed,
            scope: scope,
            name: name,
            pending: pending,
            removed: removed);
      },
      onFailed: () {
        if (!context.mounted) return;
        // Without internet the user still needs the records saved in it.
        if (now.hasRecords) return onAllowed();
        showSafetyMessage(context,
            'No video could be loaded. Check your internet and try again.');
      },
    );
  }
}

/// Without this check a video that cannot play would count as watched.
bool get _hasRewardedAds =>
    Get.isRegistered<AdService>() &&
    AdService.to.isRewardedEnabled &&
    AdUnitValidator.isAllowedAdUnitIdForBuild(AdService.to.rewardedAdUnitId);

class _LimitSheet extends StatelessWidget {
  const _LimitSheet(
      {required this.module,
      required this.name,
      required this.check,
      required this.showAd,
      required this.showPremium});

  final AppModule module;
  final String name;
  final ModuleCheck check;
  final bool showAd;
  final bool showPremium;

  @override
  Widget build(BuildContext context) {
    final rule = ModuleRule.of(module);
    final isLock = module == AppModule.lockedCategory;
    final days = rule.free == 0 ? null : check.freeAgainInDays;
    final needed = rule.adsNeeded;
    final watched = needed - check.adsLeft;
    final videos = needed == 1 ? 'a short video' : '$needed short videos';
    final gives = rule.isEveryTime
        ? 'each time you open it'
        : isLock
            ? 'to open it${rule.resetDays == null ? '' : ' for ${rule.resetDays} ${rule.resetDays == 1 ? 'day' : 'days'}'}'
            : 'to get ${module.count(rule.perAd, more: rule.free! > 0)}';
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SafetyHeading(
              isLock
                  ? '$name is locked'
                  : rule.free! > 0
                      ? 'You have used your free ${module.many}'
                      : showAd
                          ? module.label
                          : '${module.label}: only in Premium',
              text: [
                if (showAd && watched > 0)
                  '$watched of $needed videos watched.',
                if (showAd)
                  'Watch $videos $gives${showPremium ? ', or get Premium for no limits and no ads' : ''}.'
                else
                  'Premium has no limits and no ads.',
                if (days != null)
                  'Your free '
                      '${rule.free == 1 ? module.one : module.count(rule.free!)} '
                      '${rule.free == 1 ? 'comes' : 'come'} back in '
                      '$days ${days == 1 ? 'day' : 'days'}.',
                rule.isEveryTime
                    ? 'What you save in it stays yours and safe.'
                    : 'Everything you already saved stays open.',
              ].join('\n\n'),
            ),
            if (showAd)
              SafetyButton(
                  needed == 1
                      ? 'Watch a video'
                      : 'Watch video ${watched + 1} of $needed',
                  key: const Key('gate_watch_ad'),
                  onPressed: () => _close(context, _Choice.video)),
            if (showPremium)
              SafetyButton('Get Premium',
                  key: const Key('gate_premium'),
                  isPrimary: !showAd,
                  onPressed: () => _close(context, _Choice.premium)),
            Center(
              child: TextButton(
                key: const Key('gate_not_now'),
                onPressed: () => _close(context, null),
                child: Text('Not now',
                    style: TextStyle(color: CodeLockColor.infoText)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _close(BuildContext context, _Choice? choice) {
    detectOnTap();
    Navigator.pop(context, choice);
  }
}
