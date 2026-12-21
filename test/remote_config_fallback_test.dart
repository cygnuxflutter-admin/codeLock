import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:code_lock/services/remote_config_service.dart';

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

    test('Parses click targets for user tiers correctly from fallback JSON', () {
      const jsonTemplate = '''
{
  "parameters": {
    "interstitial_clicks_first_time_user": {
      "defaultValue": {
        "value": "12"
      }
    },
    "interstitial_clicks_second_time_user": {
      "defaultValue": {
        "value": "7"
      }
    },
    "interstitial_clicks_third_time_user": {
      "defaultValue": {
        "value": "4"
      }
    }
  }
}
''';
      service.setFallbackJsonForTesting(jsonTemplate);

      expect(service.interstitialTargetTier1, equals(12));
      expect(service.interstitialTargetTier2, equals(7));
      expect(service.interstitialTargetTier3, equals(4));
    });

    test('firebase_remote_config_template.json exposes rewarded controls for all screens and placements', () {
      final rawTemplate = File('firebase_remote_config_template.json').readAsStringSync();
      service.setFallbackJsonForTesting(rawTemplate);

      expect(service.isRewardedEnabled, isTrue);
      expect(service.isRewardedPlacementEnabled('theme_screen'), isTrue);
      expect(service.isRewardedPlacementEnabled('restore_screen'), isTrue);
      expect(
        service.isRewardedPlacementEnabled('setting_screen', placement: 'backup'),
        isTrue,
      );
      expect(
        service.isRewardedPlacementEnabled('setting_screen', placement: 'export_backup'),
        isTrue,
      );

      final parsed = jsonDecode(rawTemplate) as Map<String, dynamic>;
      final params = parsed['parameters'] as Map<String, dynamic>;
      expect(params.containsKey('is_rewarded_enabled'), isTrue);
      expect(params.containsKey('android_rewarded_id'), isTrue);
    });

    test('Supports per-screen and per-placement start/stop of rewarded ads from JSON', () {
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
      expect(service.isRewardedPlacementEnabled('restore_screen'), isTrue);
      expect(
        service.isRewardedPlacementEnabled('setting_screen', placement: 'backup'),
        isTrue,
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
