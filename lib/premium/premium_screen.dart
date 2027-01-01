import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:code_lock/premium/module_access.dart';
import 'package:code_lock/premium/paywall.dart';
import 'package:code_lock/premium/premium_art.dart';
import 'package:code_lock/premium/premium_service.dart';
import 'package:code_lock/premium/premium_store.dart';
import 'package:code_lock/services/analytics_service.dart';
import 'package:code_lock/services/interstitial_ad_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

/// What Premium gives, what it costs, and buying or restoring it.
class PremiumScreen extends StatefulWidget {
  const PremiumScreen({Key? key, this.isAtStart = false}) : super(key: key);

  /// Shown by itself after the passcode. Closing it leads to Home.
  final bool isAtStart;

  /// On top of the current screen. Ends when the user is back.
  static Future<void> open() async {
    InterstitialAdManager.instance.count();
    await Get.to(() => const PremiumScreen(),
        routeName: AppRoutes.PremiumScreen);
  }

  @override
  State<PremiumScreen> createState() => _PremiumScreenState();
}

class _PremiumScreenState extends State<PremiumScreen> {
  static const PremiumPlan _plan = PremiumPlan.lifetime;

  final PremiumService _premium = PremiumService.instance;
  String? _price;
  bool _isBusy = true;
  bool _isComparing = false;

  @override
  void initState() {
    super.initState();
    _loadPrice();
    if (widget.isAtStart) InterstitialAdManager.instance.preloadForPaywall();
    // A plan may have renewed, or been cancelled in the Play Store.
    if (_premium.status?.plan.renews ?? false) _refresh();
  }

  Future<void> _refresh() async {
    await _premium.restore();
    if (mounted) setState(() {});
  }

  Future<void> _loadPrice() async {
    final prices = await _premium.prices();
    if (!mounted) return;
    setState(() {
      _price = prices[_plan];
      _isBusy = false;
    });
  }

  Future<void> _run(Future<String> Function() work) async {
    detectOnTap();
    setState(() => _isBusy = true);
    final message = await work();
    if (!mounted) return;
    setState(() => _isBusy = false);
    if (message.isNotEmpty) showSafetyMessage(context, message);
    if (widget.isAtStart && _premium.isActive.value) Paywall.close();
  }

  void _report(String step) {
    // A made-up purchase of a debug build is not a sale.
    if (_premium.isTestStore) return;
    AnalyticsService.instance.logCustomEvent(
        name: 'premium_buy_$step',
        parameters: {'at_start': widget.isAtStart ? 1 : 0});
  }

  Future<String> _buy() async {
    _report('tap');
    final result = await _premium.buy(_plan);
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

  Future<String> _restore() async {
    if (!await _premium.restore()) {
      return 'Google Play did not answer. Check your internet and try again.';
    }
    return _premium.isActive.value
        ? 'Premium is active again.'
        : 'No purchase was found. Open the Play Store and check that you use '
            'the Google account you paid with.';
  }

  void _close() {
    detectOnTap();
    widget.isAtStart ? Paywall.close() : Navigator.maybePop(context);
  }

  static String _day(DateTime date) => DateFormat('d MMM yyyy').format(date);

  static String _statusText(PremiumStatus? status) {
    if (status == null || !status.plan.renews) {
      return 'Lifetime: paid once, it never ends. On a new phone, use the same '
          'Google account in the Play Store.';
    }
    final until = status.until;
    final when = until == null
        ? (status.renews ? 'It renews ${status.plan.isPaid}.' : 'Cancelled.')
        : '${status.renews ? 'It renews' : 'Cancelled. It ends'} on '
            '${_day(until)}.';
    return '${status.plan.label} plan. $when On a new phone, use the same '
        'Google account in the Play Store.';
  }

  /// The column for free users.
  static String _freeText(AppModule module) {
    final rule = ModuleRule.of(module);
    final hasVideos = rule.unlockWith != UnlockWith.premium;
    if (module == AppModule.lockedCategory) {
      return hasVideos ? 'Locked, open with a video' : 'Locked';
    }
    final free = rule.free!;
    final days = rule.resetDays;
    final every = days == null
        ? ''
        : days == 1
            ? ' a day'
            : ' in $days days';
    if (free == 0) return hasVideos ? 'With videos' : 'No';
    return hasVideos ? '$free$every, more with videos' : '$free$every';
  }

  static bool _isLimited(AppModule module) =>
      ModuleRule.of(module).free != null;

  /// What Premium adds now. The panel can make any of it free for everybody.
  static Map<IconData, String> get _benefits => {
        Icons.block_rounded: 'No ads anywhere',
        if (_isLimited(AppModule.lockedCategory))
          Icons.lock_open_rounded: 'Every locked category opens',
        if (_isLimited(AppModule.newCategory) || _isLimited(AppModule.newField))
          Icons.all_inclusive_rounded: 'No limit on new categories and fields',
        if (_isLimited(AppModule.restore))
          Icons.settings_backup_restore_rounded: 'Restore backups at any time',
        if (_isLimited(AppModule.numberChange))
          Icons.sim_card_outlined: 'Change a phone number in all records',
      };

  Widget _title(bool isActive) => Column(
        children: [
          Text(
            isActive ? 'You have Premium' : 'CodeLock Premium',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 27,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: CodeLockColor.white),
          ),
          const SizedBox(height: 6),
          Text(
            isActive
                ? _statusText(_premium.status)
                : 'Pay once. No ads, no limits.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 15, height: 1.4, color: CodeLockColor.infoText),
          ),
        ],
      );

  Widget _benefitList() => Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Column(
          children: [
            for (final benefit in _benefits.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Icon(benefit.key,
                        size: 21, color: CodeLockColor.accentVibrant),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(benefit.value,
                          style: TextStyle(
                              fontSize: 15.5,
                              height: 1.3,
                              fontWeight: FontWeight.w500,
                              color: CodeLockColor.white)),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );

  Widget _planCard() => Container(
        margin: const EdgeInsets.only(top: 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: CodeLockColor.accentVibrant.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CodeLockColor.accentVibrant, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_plan.label,
                      style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: CodeLockColor.white)),
                  const SizedBox(height: 2),
                  Text('One payment, it never renews',
                      style: TextStyle(
                          fontSize: 13.5,
                          height: 1.3,
                          color: CodeLockColor.infoText)),
                ],
              ),
            ),
            if (_price != null) ...[
              const SizedBox(width: 10),
              Text(_price!,
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: CodeLockColor.white)),
            ],
          ],
        ),
      );

  /// Free next to Premium, with the limits that count now.
  Widget _comparison() {
    TextStyle style(Color color, {bool isBold = false}) => TextStyle(
        fontSize: 13.5,
        height: 1.3,
        color: color,
        fontWeight: isBold ? FontWeight.w700 : FontWeight.w500);
    final rows = [
      ['Ads', 'Yes', 'None'],
      for (final module in AppModule.values)
        if (_isLimited(module))
          [
            module.label,
            _freeText(module),
            module == AppModule.lockedCategory ? 'All open' : 'No limit'
          ],
      ['Extra themes', 'With videos', 'All open'],
    ];
    Widget cell(String text, TextStyle style) => Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Text(text, style: style),
        );
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.25),
        1: FlexColumnWidth(1.1),
        2: FlexColumnWidth(),
      },
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      border: TableBorder(
          horizontalInside: BorderSide(color: CodeLockColor.glassBorder)),
      children: [
        TableRow(children: [
          cell('', style(CodeLockColor.white)),
          cell('Free', style(CodeLockColor.infoText, isBold: true)),
          cell('Premium', style(CodeLockColor.accentVibrant, isBold: true)),
        ]),
        for (final row in rows)
          TableRow(children: [
            cell(row[0], style(CodeLockColor.white, isBold: true)),
            cell(row[1], style(CodeLockColor.infoText)),
            cell(row[2], style(CodeLockColor.accentVibrant, isBold: true)),
          ]),
      ],
    );
  }

  Widget _link(String label, VoidCallback? onPressed,
          {Key? key, IconData? icon}) =>
      TextButton(
        key: key,
        onPressed: onPressed,
        style: TextButton.styleFrom(
          foregroundColor: CodeLockColor.white,
          disabledForegroundColor: CodeLockColor.infoText,
          textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: Text(label, textAlign: TextAlign.center)),
            if (icon != null) Icon(icon, size: 20),
          ],
        ),
      );

  Widget _note(String text) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(text,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 13, height: 1.45, color: CodeLockColor.infoText)),
      );

  Widget _buyBar() {
    final price = _price;
    final onPressed = _isBusy
        ? null
        : price != null
            ? () => _run(_buy)
            : () => _run(() async {
                  await _loadPrice();
                  return '';
                });
    final label = price != null
        ? 'Get ${_plan.label} for $price'
        : _isBusy
            ? 'Asking Google Play...'
            : 'Not available now. Try again';
    return ColoredBox(
      color: CodeLockColor.bgGradientEnd,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
          child: Material(
            type: MaterialType.transparency,
            child: Ink(
              decoration: BoxDecoration(
                gradient: onPressed == null ? null : PremiumColor.accent,
                color: onPressed == null ? CodeLockColor.glassBorder : null,
                borderRadius: BorderRadius.circular(28),
              ),
              child: InkWell(
                key: const Key('premium_buy'),
                borderRadius: BorderRadius.circular(28),
                onTap: onPressed,
                child: Semantics(
                  button: true,
                  child: Container(
                    width: double.infinity,
                    constraints: const BoxConstraints(minHeight: 56),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                    child: Center(
                      heightFactor: 1,
                      child: Text(label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: onPressed == null
                                  ? CodeLockColor.infoText
                                  : PremiumColor.onAccent)),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _closeButton() => Align(
        alignment: widget.isAtStart ? Alignment.topRight : Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: IconButton(
            key: const Key('premium_close'),
            tooltip: widget.isAtStart ? 'Close' : 'Back',
            onPressed: _close,
            style: IconButton.styleFrom(
              backgroundColor: CodeLockColor.glassBg,
              side: BorderSide(color: CodeLockColor.glassBorder),
            ),
            icon: Icon(
                widget.isAtStart
                    ? Icons.close_rounded
                    : Icons.arrow_back_ios_new_rounded,
                size: widget.isAtStart ? 24 : 18,
                color: CodeLockColor.white),
          ),
        ),
      );

  Widget _panel(bool isActive) {
    final status = _premium.status;
    final renewing =
        status?.other ?? (status?.plan.renews == true ? status!.plan : null);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(22, 26, 22, 12),
      decoration: BoxDecoration(
        color: CodeLockColor.bgGradientEnd,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      ),
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Column(
            children: [
              _title(isActive),
              if (status?.other != null)
                _note('Your ${status!.other!.label} plan still renews. Cancel '
                    'it in the Play Store, or you keep paying for both.'),
              if (renewing != null)
                _link(
                  'Manage in the Play Store',
                  () => openOutside(
                      context,
                      'https://play.google.com/store/account/'
                      'subscriptions?sku=${renewing.id}'
                      '&package=com.neev.codelock'),
                  key: const Key('premium_manage'),
                ),
              _benefitList(),
              if (!isActive) _planCard(),
              const SizedBox(height: 6),
              _link(
                _isComparing ? 'Hide comparison' : 'Compare Free and Premium',
                () {
                  detectOnTap();
                  setState(() => _isComparing = !_isComparing);
                },
                key: const Key('premium_compare'),
                icon: _isComparing
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded,
              ),
              if (_isComparing) _comparison(),
              if (!isActive)
                _note('Premium belongs to the Google account in your Play '
                    'Store. Your saved records stay open without it.'),
              if (_premium.isTestStore) _note('Test build. No money is taken.'),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 8,
                children: [
                  if (!isActive)
                    _link('Restore purchase',
                        _isBusy ? null : () => _run(_restore),
                        key: const Key('premium_restore')),
                  _link('Privacy policy', () {
                    detectOnTap();
                    Get.toNamed(AppRoutes.PolicyInfoScreen);
                  }, key: const Key('premium_privacy')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final heroHeight =
        (MediaQuery.of(context).size.height * 0.24).clamp(130.0, 210.0);
    final statusBar = MediaQuery.of(context).padding.top;
    final isLightOnAccent = PremiumColor.onAccent == Colors.white;
    return PopScope(
      canPop: !widget.isAtStart,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Paywall.close();
      },
      child: ValueListenableBuilder<bool>(
        valueListenable: _premium.isActive,
        builder: (context, isActive, _) =>
            AnnotatedRegion<SystemUiOverlayStyle>(
          value: CodeLockColor.currentSystemUiOverlayStyle.copyWith(
            // The status bar lies on the accent colour here.
            statusBarIconBrightness:
                isLightOnAccent ? Brightness.light : Brightness.dark,
            statusBarBrightness:
                isLightOnAccent ? Brightness.dark : Brightness.light,
          ),
          child: Scaffold(
            backgroundColor: CodeLockColor.bgGradientEnd,
            bottomNavigationBar: isActive ? null : _buyBar(),
            body: Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: statusBar + heroHeight + 40,
                  child: DecoratedBox(
                      decoration: BoxDecoration(gradient: PremiumColor.accent)),
                ),
                SafeArea(
                  bottom: false,
                  child: Stack(
                    children: [
                      LayoutBuilder(
                        builder: (context, box) => SingleChildScrollView(
                          child: Column(
                            children: [
                              PremiumHero(height: heroHeight),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                    minHeight: box.maxHeight - heroHeight),
                                child: _panel(isActive),
                              ),
                            ],
                          ),
                        ),
                      ),
                      _closeButton(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
