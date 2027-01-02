import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/modules/premium/paywall.dart';
import 'package:code_lock/app/modules/premium/premium_screen.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/premium/premium_store.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:flutter/material.dart';

/// The small offer on Home, in place of the whole Premium screen.
class PremiumPopup extends StatefulWidget {
  const PremiumPopup({Key? key}) : super(key: key);

  static Future<void> show(BuildContext context) async {
    await Paywall.markShown();
    if (!context.mounted) return;
    void report(String step) => AnalyticsService.instance
        .logCustomEvent(name: 'premium_popup_$step');
    report('shown');
    final isWanted = await showDialog<bool>(
        context: context, builder: (_) => const PremiumPopup());
    report(isWanted == true ? 'open' : 'not_now');
    if (isWanted == true) await PremiumScreen.open();
  }

  @override
  State<PremiumPopup> createState() => _PremiumPopupState();
}

class _PremiumPopupState extends State<PremiumPopup> {
  String? _price;

  @override
  void initState() {
    super.initState();
    _loadPrice();
  }

  Future<void> _loadPrice() async {
    final prices = await PremiumService.instance.prices();
    if (mounted) setState(() => _price = prices[PremiumPlan.lifetime]);
  }

  void _close(bool isWanted) {
    detectOnTap();
    Navigator.pop(context, isWanted);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: CodeLockColor.bgGradientStart,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SafetyHeading('CodeLock Premium',
                text: _price == null
                    ? 'Pay once. It never ends.'
                    : '$_price, paid once. It never ends.'),
            for (final benefit in PremiumScreen.benefits.entries.take(3))
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                child: Row(
                  children: [
                    Icon(benefit.key,
                        size: 21, color: CodeLockColor.accentVibrant),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(benefit.value,
                          style: TextStyle(
                              fontSize: 15,
                              height: 1.35,
                              color: CodeLockColor.white)),
                    ),
                  ],
                ),
              ),
            SafetyButton('See Premium',
                key: const Key('popup_premium'),
                onPressed: () => _close(true)),
            Center(
              child: TextButton(
                key: const Key('popup_not_now'),
                onPressed: () => _close(false),
                child: Text('Not now',
                    style: TextStyle(color: CodeLockColor.infoText)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
