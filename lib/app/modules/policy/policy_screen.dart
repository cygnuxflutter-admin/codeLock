import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_banner_ad.dart';
import 'package:code_lock/app/core/widgets/code_lock_exit_dialog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// The privacy and usage terms in plain words.
///
/// With [onAgree] it is the first-open step and must be accepted. Without it,
/// it is a page to read again from Help & About.
class PolicyScreen extends StatelessWidget {
  const PolicyScreen({Key? key, this.onAgree}) : super(key: key);

  final VoidCallback? onAgree;

  /// Raise this when the text changes in a way people must agree to again.
  static const int version = 1;

  static bool get isAccepted => LocalData.getAcceptedPolicyVersion >= version;

  /// Every line describes what the code does. Change both together.
  static const List<_PolicyPoint> _points = [
    _PolicyPoint(
      Icons.lock_outline_rounded,
      'Your vault stays on this phone',
      'Values you save, such as passwords, are encrypted on this phone. Record '
          'names and photos are kept in the app\'s private storage. We have no '
          'server that stores your vault.',
    ),
    _PolicyPoint(
      Icons.cloud_outlined,
      'Backups happen only when you start one',
      'A backup goes to your own Google Drive or to a file you choose. Keep '
          'backup files private, as you would your passwords.',
    ),
    _PolicyPoint(
      Icons.chat_bubble_outline_rounded,
      'The assistant works offline',
      'It reads your records on this phone to answer you, and changes a record '
          'or setting only after you confirm it. Your questions and its answers '
          'are not saved or sent.',
    ),
    _PolicyPoint(
      Icons.campaign_outlined,
      'Ads and app statistics use the internet',
      'Google AdMob shows ads, and Google Firebase collects app usage, whether '
          'an ad led you to the app, and crash reports. They can receive your advertising ID, IP address and device '
          'details. We do not send them your saved records.',
    ),
    _PolicyPoint(
      Icons.workspace_premium_outlined,
      'Premium is paid through Google Play',
      'We never see your card or bank details. If you buy it, our server gets '
          'the receipt from Google Play, a random number for this install, the '
          'app version and whether an ad led you to the app.',
    ),
    _PolicyPoint(
      Icons.key_outlined,
      'Remember your passcode',
      'We cannot recover a forgotten passcode or records that were never backed '
          'up.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final mustAgree = onAgree != null;
    return Obx(() {
      ThemeController.instance.themeVersion.value;
      return PopScope(
        canPop: !mustAgree,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) CodeLockExitDialog.show(context);
        },
        child: Scaffold(
          backgroundColor: CodeLockColor.bgGradientStart,
          appBar: mustAgree
              ? null
              : AppBar(
                  elevation: 0,
                  scrolledUnderElevation: 0,
                  backgroundColor: CodeLockColor.bgGradientStart,
                  leading: IconButton(
                    tooltip: 'Back',
                    onPressed: Get.back,
                    icon: Icon(Icons.arrow_back_ios_new_rounded,
                        size: 18, color: CodeLockColor.white),
                  ),
                ),
          // No ad on the first-run agreement, only when opened from Help.
          bottomNavigationBar: mustAgree
              ? null
              : const SafeArea(
                  top: false,
                  child: CodeLockBannerAd(screenName: 'policy_screen'),
                ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
                        children: [
                          Text(
                            'Privacy and terms',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              color: CodeLockColor.white,
                            ),
                          ),
                          const SizedBox(height: 20),
                          for (final point in _points) _buildPoint(point),
                          Text(
                            'Questions? Write to support@cygnux.in.',
                            style: TextStyle(
                                fontSize: 13, color: CodeLockColor.infoText),
                          ),
                        ],
                      ),
                    ),
                    if (mustAgree)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton(
                            key: const Key('policy_agree_button'),
                            onPressed: onAgree,
                            style: FilledButton.styleFrom(
                              backgroundColor: CodeLockColor.accentGradientEnd,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: const Text(
                              'Agree and continue',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildPoint(_PolicyPoint point) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(point.icon, size: 22, color: CodeLockColor.accentVibrant),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  point.title,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w700,
                    color: CodeLockColor.white,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  point.text,
                  style: TextStyle(
                    fontSize: 13.5,
                    height: 1.4,
                    color: CodeLockColor.infoText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PolicyPoint {
  const _PolicyPoint(this.icon, this.title, this.text);

  final IconData icon;
  final String title;
  final String text;
}
