import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/modules/premium/premium_screen.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/ads/ad_block_guard.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/core/widgets/assistant_button.dart';
import 'package:flutter/material.dart';

/// Covers the vault while an ad blocker is on. It lies over the whole app
/// instead of being a dialog, so that Back or the lock screen cannot close it.
class AdBlockGate extends StatelessWidget {
  const AdBlockGate({Key? key, required this.observer, required this.child})
      : super(key: key);

  final AssistantButtonObserver observer;
  final Widget child;

  /// Before the vault is open, and where the user can buy a way out.
  static final Set<String> _free = {
    AppRoutes.SplashScreen,
    AppRoutes.LoadingScreen,
    AppRoutes.PolicyScreen,
    AppRoutes.PolicyInfoScreen,
    AppRoutes.StartScreen,
    AppRoutes.MasterPassword,
    AppRoutes.PremiumScreen,
    ...AppRoutes.onboardingRoutes,
  };

  @override
  Widget build(BuildContext context) {
    final guard = AdBlockGuard.instance;
    final premium = PremiumService.instance.isActive;
    return AnimatedBuilder(
      animation: Listenable.merge([guard.isBlocked, observer.changes, premium]),
      builder: (context, child) {
        final isClosed = guard.isBlocked.value &&
            !premium.value &&
            !_free.contains(observer.topScreen);
        return Stack(
          children: [
            ExcludeFocus(
              excluding: isClosed,
              child: ExcludeSemantics(excluding: isClosed, child: child),
            ),
            if (isClosed) const Positioned.fill(child: _Notice()),
          ],
        );
      },
      child: child,
    );
  }
}

class _Notice extends StatefulWidget {
  const _Notice();

  @override
  State<_Notice> createState() => _NoticeState();
}

class _NoticeState extends State<_Notice> {
  bool _isChecking = false;
  bool _isStillOn = false;

  @override
  void initState() {
    super.initState();
    AdBlockGuard.instance.noticeShown();
  }

  Future<void> _again() async {
    detectOnTap();
    setState(() => _isChecking = true);
    await AdBlockGuard.instance.check();
    if (!mounted) return;
    setState(() {
      _isChecking = false;
      _isStillOn = true;
    });
  }

  Widget _step(IconData icon, String text) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: CodeLockColor.accentVibrant),
            const SizedBox(width: 12),
            Expanded(
              child: Text(text,
                  style: TextStyle(
                      fontSize: 14.5, height: 1.4, color: CodeLockColor.white)),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.78),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              decoration: BoxDecoration(
                color: CodeLockColor.glassBg,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: CodeLockColor.glassBorder),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 32,
                    backgroundColor:
                        CodeLockColor.accentRose.withValues(alpha: 0.14),
                    child: Icon(Icons.block_rounded,
                        size: 34, color: CodeLockColor.accentRose),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Turn off your ad blocker',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                        color: CodeLockColor.white),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Ads keep CodeLock free. Your records are safe and open '
                    'again as soon as it is off.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14.5,
                        height: 1.45,
                        color: CodeLockColor.infoText),
                  ),
                  const SizedBox(height: 6),
                  _step(Icons.dns_outlined,
                      'Phone settings: search for "Private DNS" and choose Off or Automatic.'),
                  _step(Icons.vpn_lock_outlined,
                      'Stop any ad blocker app, or a VPN that blocks ads.'),
                  _step(Icons.wifi_rounded,
                      'Still blocked? This Wi-Fi may do it. Try mobile data.'),
                  if (_isStillOn && !_isChecking)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Text(
                        'Ads are still blocked.',
                        key: const Key('ad_block_still'),
                        style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: CodeLockColor.accentRose),
                      ),
                    ),
                  const SizedBox(height: 8),
                  SafetyButton(
                    _isChecking ? 'Checking...' : 'I turned it off',
                    key: const Key('ad_block_again'),
                    onPressed: _isChecking ? null : _again,
                  ),
                  if (PremiumService.isShown)
                    SafetyButton(
                      'Get Premium, without ads',
                      key: const Key('ad_block_premium'),
                      isPrimary: false,
                      onPressed: () {
                        detectOnTap();
                        AnalyticsService.instance
                            .logCustomEvent(name: 'ad_blocker_premium_tap');
                        PremiumScreen.open();
                      },
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
