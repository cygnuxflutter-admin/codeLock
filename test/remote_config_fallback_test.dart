import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RemoteConfigService Fallback JSON Tests', () {
    final service = RemoteConfigService.instance;

    tearDown(() {
      service.clearFallbackForTesting();
    });

    test('When is_ads_enabled_android is "false" in template JSON, ads are disabled', () {
      const jsonTemplate = '''
{
  "parameters": {
    "is_ads_enabled_android": {
      "defaultValue": {
        "value": "false"
      }
    },
    "is_banner_enabled": {
      "defaultValue": {
        "value": "true"
      }
    },
    "is_native_enabled": {
      "defaultValue": {
        "value": "true"
      }
    },
    "is_interstitial_enabled": {
      "defaultValue": {
        "value": "true"
      }
    }
  }
}
''';
      service.setFallbackJsonForTesting(jsonTemplate);

      expect(service.isAdsEnabled, isFalse);
      expect(service.isBannerEnabled, isFalse);
      expect(service.isNativeEnabled, isFalse);
      expect(service.isInterstitialEnabled, isFalse);
      expect(service.isAppOpenEnabled, isFalse);
      expect(service.isRewardedEnabled, isFalse);
      expect(service.isScreenAdEnabled('home_screen', 'native'), isFalse);
      expect(service.isScreenAdEnabled('splash_screen', 'app_open'), isFalse);
    });

    test('When is_ads_enabled_android is "true" but is_banner_enabled is "false", banner is disabled', () {
      const jsonTemplate = '''
{
  "parameters": {
    "is_ads_enabled_android": {
      "defaultValue": {
        "value": "true"
      }
    },
    "is_banner_enabled": {
      "defaultValue": {
        "value": "false"
      }
    },
    "is_native_enabled": {
      "defaultValue": {
        "value": "true"
      }
    }
  }
}
''';
      service.setFallbackJsonForTesting(jsonTemplate);

      expect(service.isAdsEnabled, isTrue);
      expect(service.isBannerEnabled, isFalse);
      expect(service.isNativeEnabled, isTrue);
    });

    test('ad limits come from Remote Config, and 0 switches one off', () {
      service.setFallbackJsonForTesting(jsonEncode({
        'ad_new_user_days': '4',
        'ad_learning_user_days': '10',
        'interstitial_breaks': '5',
        'interstitial_daily_cap_learning': '0',
        'interstitial_daily_cap_regular': '6',
        'app_open_daily_cap_new': 'many',
      }));

      expect(service.newUserDays, 4);
      expect(service.learningUserDays, 10);
      expect(service.interstitialBreaks, 5);
      expect(service.interstitialCapLearning, 0);
      expect(service.interstitialCapRegular, 6);
      expect(service.appOpenCapNew, 1, reason: 'not a number');

      service.setFallbackJsonForTesting(jsonEncode({'interstitial_breaks': '1'}));
      expect(service.interstitialBreaks, 2, reason: 'AdMob guidance');
    });

    test('the template has the same ad rules as the app', () {
      service.clearFallbackForTesting();
      final limits = [
        service.newUserDays,
        service.learningUserDays,
        service.interstitialBreaks,
        service.interstitialCapLearning,
        service.interstitialCapRegular,
        service.appOpenCapNew,
        service.appOpenMinIntervalMinutes,
        service.interstitialMinIntervalSeconds,
        service.splashTimeoutSeconds,
      ];
      expect(limits, [2, 7, 2, 2, 3, 1, 120, 180, 4]);

      service.setFallbackJsonForTesting(
          File('firebase_remote_config_template.json').readAsStringSync());
      expect([
        service.newUserDays,
        service.learningUserDays,
        service.interstitialBreaks,
        service.interstitialCapLearning,
        service.interstitialCapRegular,
        service.appOpenCapNew,
        service.appOpenMinIntervalMinutes,
        service.interstitialMinIntervalSeconds,
        service.splashTimeoutSeconds,
      ], limits);
      expect(service.screenAdsConfig,
          RemoteConfigService.defaultScreenAdsConfig['screens']);
    });

    test('firebase_remote_config_template.json only offers rewarded video on the theme screen', () {
      final rawTemplate = File('firebase_remote_config_template.json').readAsStringSync();
      service.setFallbackJsonForTesting(rawTemplate);

      expect(service.isRewardedEnabled, isTrue);
      expect(service.isRewardedPlacementEnabled('theme_screen'), isTrue);
      expect(service.isRewardedPlacementEnabled('restore_screen'), isFalse);
      expect(
        service.isRewardedPlacementEnabled('setting_screen', placement: 'backup'),
        isFalse,
      );
      expect(
        service.isRewardedPlacementEnabled('setting_screen', placement: 'export_backup'),
        isFalse,
      );

      final parsed = jsonDecode(rawTemplate) as Map<String, dynamic>;
      final params = parsed['parameters'] as Map<String, dynamic>;
      expect(params.containsKey('is_rewarded_enabled'), isTrue);
      expect(params.containsKey('android_rewarded_id'), isTrue);
    });

    test('Remote Config cannot put rewarded ads on backup or restore', () {
      const jsonTemplate = '''
{
  "parameters": {
    "is_ads_enabled_android": { "defaultValue": { "value": "true" } },
    "is_rewarded_enabled": { "defaultValue": { "value": "true" } },
    "screen_ads_config": {
      "defaultValue": {
        "value": "{\\"screens\\":{\\"setting_screen\\":{\\"rewarded\\":{\\"show\\":true,\\"backup\\":true,\\"export_backup\\":false}},\\"theme_screen\\":{\\"rewarded\\":{\\"show\\":false}},\\"restore_screen\\":{\\"rewarded\\":{\\"show\\":true}}}}"
      }
    }
  }
}
''';
      service.setFallbackJsonForTesting(jsonTemplate);

      expect(service.isRewardedEnabled, isTrue);
      expect(service.isRewardedPlacementEnabled('theme_screen'), isFalse);
      expect(service.isRewardedPlacementEnabled('restore_screen'), isFalse);
      expect(
        service.isRewardedPlacementEnabled('setting_screen', placement: 'backup'),
        isFalse,
      );
      expect(
        service.isRewardedPlacementEnabled('setting_screen', placement: 'export_backup'),
        isFalse,
      );
    });

    test('Global is_rewarded_enabled false stops rewarded ads across all screens and placements', () {
      const jsonTemplate = '''
{
  "parameters": {
    "is_ads_enabled_android": { "defaultValue": { "value": "true" } },
    "is_rewarded_enabled": { "defaultValue": { "value": "false" } },
    "screen_ads_config": {
      "defaultValue": {
        "value": "{\\"screens\\":{\\"setting_screen\\":{\\"rewarded\\":{\\"show\\":true,\\"backup\\":true,\\"export_backup\\":true}},\\"theme_screen\\":{\\"rewarded\\":{\\"show\\":true}},\\"restore_screen\\":{\\"rewarded\\":{\\"show\\":true}}}}"
      }
    }
  }
}
''';
      service.setFallbackJsonForTesting(jsonTemplate);

      expect(service.isRewardedEnabled, isFalse);
      expect(service.isRewardedPlacementEnabled('theme_screen'), isFalse);
      expect(service.isRewardedPlacementEnabled('restore_screen'), isFalse);
      expect(
        service.isRewardedPlacementEnabled('setting_screen', placement: 'backup'),
        isFalse,
      );
      expect(
        service.isRewardedPlacementEnabled('setting_screen', placement: 'export_backup'),
        isFalse,
      );
    });
  });
}
