import 'package:code_lock/app/core/values/app_urls.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/data/services/ads/ad_consent_service.dart';
import 'package:code_lock/app/data/services/config/network_log.dart';
import 'package:code_lock/app/data/services/security/security_service.dart';
import 'package:code_lock/app/core/widgets/settings_group.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// What used the internet in the last week. The total comes from Android, the
/// counts from CodeLock's own log.
class PrivacyProofScreen extends StatefulWidget {
  const PrivacyProofScreen({Key? key}) : super(key: key);

  /// "820 KB" or "3.2 MB".
  static String sizeLabel(int bytes) {
    if (bytes < 1024 * 1024) return '${(bytes / 1024).ceil()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  State<PrivacyProofScreen> createState() => _PrivacyProofScreenState();
}

class _PrivacyProofScreenState extends State<PrivacyProofScreen> {
  int? _bytes;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    SecurityService.instance.ownDataUsage().then((bytes) {
      if (!mounted) return;
      setState(() {
        _bytes = bytes;
        _isLoaded = true;
      });
    });
  }

  static String _times(int count) => count == 0
      ? 'Not in the last 7 days'
      : count == 1
          ? 'Once'
          : '$count times';

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: 'Privacy proof',
      onBack: safetyBack,
      bottomBar: const SafetyBanner('privacy_proof_screen'),
      children: [
        SafetyHeading(
          _bytes != null
              ? '${PrivacyProofScreen.sizeLabel(_bytes!)} in the last 7 days'
              : _isLoaded
                  ? 'This phone does not report a total'
                  : 'Reading...',
          text: 'Internet used by CodeLock, measured by Android. It can be '
              'about two hours behind.',
        ),
        SettingsGroup(
          title: 'What CodeLock asked for',
          children: [
            SafetyRow(
              icon: Icons.campaign_outlined,
              title: 'Ads, by Google',
              subtitle: _times(NetworkLog.count(NetworkUse.ads)),
              trailing: Icon(Icons.chevron_right_rounded,
                  color: CodeLockColor.infoText),
              onTap: () {
                detectOnTap();
                Get.to(() => const PrivacyAdsScreen());
              },
            ),
            SafetyRow(
              icon: Icons.cloud_outlined,
              title: 'Your Google Drive backups',
              subtitle: '${_times(NetworkLog.count(NetworkUse.drive))}. '
                  'Only when you use a Drive option.',
            ),
            SafetyRow(
              icon: Icons.tune_rounded,
              title: 'App settings, such as where ads show',
              subtitle: _times(NetworkLog.count(NetworkUse.appSettings)),
            ),
            if (NetworkLog.count(NetworkUse.premium) > 0)
              SafetyRow(
                icon: Icons.workspace_premium_outlined,
                title: 'Checking your Premium purchase',
                subtitle: '${_times(NetworkLog.count(NetworkUse.premium))}. '
                    'Sends the receipt from Google Play and a random number, '
                    'never your records.',
              ),
            if (NetworkLog.count(NetworkUse.adBlocker) > 0)
              SafetyRow(
                icon: Icons.block_rounded,
                title: 'Looking for an ad blocker',
                subtitle: '${_times(NetworkLog.count(NetworkUse.adBlocker))}. '
                    'Only tries whether Google\'s ad addresses answer.',
              ),
            const SafetyRow(
              icon: Icons.insights_rounded,
              title: 'App statistics and crash reports, by Firebase',
              subtitle: 'Sent by Google\'s software. CodeLock cannot count it.',
            ),
          ],
        ),
        const SafetyNote(
          'Your records leave this phone only when you make a backup or share '
          'one yourself. CodeLock does not put records in ad requests.',
          icon: Icons.lock_outline_rounded,
        ),
        const SafetyNote('Counting started when this feature was added to '
            'your phone. The log stays here and holds no records.'),
        SafetyButton(
          'Test it yourself, offline',
          onPressed: () {
            detectOnTap();
            Get.to(() => const PrivacyTestScreen());
          },
        ),
      ],
    );
  }
}

class PrivacyAdsScreen extends StatefulWidget {
  const PrivacyAdsScreen({Key? key}) : super(key: key);

  @override
  State<PrivacyAdsScreen> createState() => _PrivacyAdsScreenState();
}

class _PrivacyAdsScreenState extends State<PrivacyAdsScreen> {
  bool _hasChoices = false;

  @override
  void initState() {
    super.initState();
    AdConsentService.instance.isPrivacyOptionsRequired().then((required) {
      if (mounted) setState(() => _hasChoices = required);
    });
  }

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: 'Ads, by Google',
      onBack: safetyBack,
      bottomBar: const SafetyBanner('privacy_ads_screen'),
      children: [
        const SafetyHeading(
          'Ads pay for CodeLock',
          text: 'To show them, Google\'s ad software collects some data from '
              'this phone.',
        ),
        const SettingsGroup(
          title: 'What Google says it collects',
          children: [
            SafetyRow(
                icon: Icons.public_rounded,
                title: 'IP address',
                subtitle: 'Can show your rough location'),
            SafetyRow(
                icon: Icons.smartphone_rounded,
                title: 'Device and advertising IDs'),
            SafetyRow(
                icon: Icons.touch_app_outlined,
                title: 'Taps and ad views in the app'),
            SafetyRow(
                icon: Icons.speed_rounded,
                title: 'Speed and crash information'),
          ],
        ),
        const SettingsGroup(
          title: 'What CodeLock does not give it',
          children: [
            SafetyRow(
                icon: Icons.password_rounded,
                title: 'Passwords, PINs and record names'),
            SafetyRow(
                icon: Icons.search_rounded, title: 'What you type in search'),
          ],
        ),
        const SafetyNote(
          'CodeLock counts these requests itself. It cannot see inside the '
          'data Google\'s software sends.',
        ),
        if (_hasChoices)
          SafetyButton(
            'Ad privacy choices',
            onPressed: () {
              detectOnTap();
              AdConsentService.instance.showPrivacyOptions();
            },
          )
        else
          SafetyButton(
            'How Google uses this data',
            isPrimary: false,
            onPressed: () => openOutside(context, AppUrls.googleAdData),
          ),
      ],
    );
  }
}

class PrivacyTestScreen extends StatefulWidget {
  const PrivacyTestScreen({Key? key}) : super(key: key);

  @override
  State<PrivacyTestScreen> createState() => _PrivacyTestScreenState();
}

class _PrivacyTestScreenState extends State<PrivacyTestScreen> {
  static const List<List<String?>> _steps = [
    ['Turn on airplane mode', 'Turn Wi-Fi off too'],
    ['Close CodeLock and open it again', null],
    ['Unlock and open any record', null],
    ['Add a test record, then delete it', null],
  ];

  final Set<int> _done = {};

  @override
  Widget build(BuildContext context) {
    return SettingsScaffold(
      title: 'Test it yourself',
      onBack: safetyBack,
      children: [
        const SafetyHeading(
          'Your vault works with no internet',
          text: 'You do not have to take our word for it. Try these with the '
              'internet off.',
        ),
        SettingsGroup(
          children: [
            for (int i = 0; i < _steps.length; i++)
              SafetyRow(
                title: _steps[i][0]!,
                subtitle: _steps[i][1],
                isTicked: _done.contains(i),
                onTap: () {
                  detectOnTap();
                  setState(
                      () => _done.contains(i) ? _done.remove(i) : _done.add(i));
                },
              ),
          ],
        ),
        const SafetyNote(
          'Ads and Drive backup will not work while you are offline. '
          'Everything in your vault should.',
        ),
        const SafetyButton('Done', onPressed: safetyBack),
        const SafetyNativeAd('privacy_test_screen'),
      ],
    );
  }
}
