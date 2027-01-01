import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/data/services/config/update_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_force_update_dialog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UpdateService Version Comparison Tests', () {
    test('Identical versions return 0', () {
      expect(UpdateService.compareVersions('1.0.0', '1.0.0'), equals(0));
      expect(UpdateService.compareVersions('2.3.4', '2.3.4'), equals(0));
    });

    test('Older version returns negative value', () {
      expect(UpdateService.compareVersions('1.0.0', '1.0.1'), lessThan(0));
      expect(UpdateService.compareVersions('1.0.0', '1.1.0'), lessThan(0));
      expect(UpdateService.compareVersions('1.9.9', '2.0.0'), lessThan(0));
      expect(UpdateService.compareVersions('0.9.1', '1.0.0'), lessThan(0));
    });

    test('Newer version returns positive value', () {
      expect(UpdateService.compareVersions('1.0.1', '1.0.0'), greaterThan(0));
      expect(UpdateService.compareVersions('2.0.0', '1.9.9'), greaterThan(0));
      expect(UpdateService.compareVersions('1.1.0', '1.0.9'), greaterThan(0));
    });

    test('Handles build numbers and suffixes cleanly', () {
      expect(UpdateService.compareVersions('1.0.0+3', '1.0.0+5'), equals(0));
      expect(UpdateService.compareVersions('1.0.0+3', '1.0.1+1'), lessThan(0));
      expect(UpdateService.compareVersions('1.0.2-beta', '1.0.1'), greaterThan(0));
    });

    test('Handles unequal version segment lengths', () {
      expect(UpdateService.compareVersions('1.0', '1.0.0'), equals(0));
      expect(UpdateService.compareVersions('1.0', '1.0.1'), lessThan(0));
      expect(UpdateService.compareVersions('1.0.0.1', '1.0.0'), greaterThan(0));
    });
  });

  group('RemoteConfigService Force Update Parsing Tests', () {
    final service = RemoteConfigService.instance;

    tearDown(() {
      service.clearFallbackForTesting();
    });

    test('Parses full force_update_config JSON properly', () {
      const jsonTemplate = '''
{
  "parameters": {
    "force_update_config": {
      "defaultValue": {
        "value": "{\\"min_required_version\\":\\"1.2.0\\",\\"latest_version\\":\\"1.3.0\\",\\"is_force_update\\":true,\\"update_title\\":\\"Urgent Security Update\\",\\"update_message\\":\\"A critical security update is mandatory.\\",\\"release_notes\\":[\\"AES-256 fix\\",\\"Cloud sync improvements\\"],\\"play_store_url\\":\\"https://play.google.com/store/apps/details?id=com.neev.codelock\\",\\"app_store_url\\":\\"\\"}"
      }
    }
  }
}
''';
      service.setFallbackJsonForTesting(jsonTemplate);

      expect(service.minRequiredVersion, equals('1.2.0'));
      expect(service.latestVersion, equals('1.3.0'));
      expect(service.isForceUpdateEnabled, isTrue);
      expect(service.updateTitle, equals('Urgent Security Update'));
      expect(service.updateMessage, equals('A critical security update is mandatory.'));
      expect(service.updateReleaseNotes, containsAll(['AES-256 fix', 'Cloud sync improvements']));
      expect(service.updateStoreUrl, contains('com.neev.codelock'));
    });

    test('Parses individual flat keys in Remote Config properly', () {
      const jsonTemplate = '''
{
  "parameters": {
    "min_required_version": {
      "defaultValue": {
        "value": "2.0.0"
      }
    },
    "latest_version": {
      "defaultValue": {
        "value": "2.1.0"
      }
    },
    "is_force_update": {
      "defaultValue": {
        "value": "true"
      }
    },
    "update_title": {
      "defaultValue": {
        "value": "New Vault Generation Available"
      }
    },
    "update_message": {
      "defaultValue": {
        "value": "Please update to enjoy new cryptographic algorithms."
      }
    },
    "update_release_notes": {
      "defaultValue": {
        "value": "• Argon2 Key Derivation\\n• Quantum-resistant vault format"
      }
    }
  }
}
''';
      service.setFallbackJsonForTesting(jsonTemplate);

      expect(service.minRequiredVersion, equals('2.0.0'));
      expect(service.latestVersion, equals('2.1.0'));
      expect(service.isForceUpdateEnabled, isTrue);
      expect(service.updateTitle, equals('New Vault Generation Available'));
      expect(service.updateMessage, equals('Please update to enjoy new cryptographic algorithms.'));
      expect(service.updateReleaseNotes, containsAll(['Argon2 Key Derivation', 'Quantum-resistant vault format']));
    });

    test('Falls back to sensible defaults when no keys are defined', () {
      service.clearFallbackForTesting();

      expect(service.minRequiredVersion, equals('1.0.0'));
      expect(service.latestVersion, equals('1.0.0'));
      expect(service.isForceUpdateEnabled, isFalse);
      expect(service.updateTitle, equals('Update Available'));
      expect(service.updateReleaseNotes, isNotEmpty);
      expect(service.updateStoreUrl, contains('com.neev.codelock'));
    });
  });

  group('UpdateService Update Requirement Check Tests', () {
    final updateService = UpdateService.instance;
    final rcService = RemoteConfigService.instance;

    tearDown(() {
      rcService.clearFallbackForTesting();
      updateService.mockCurrentVersion = null;
      updateService.mockUrlLauncher = null;
    });

    test('Returns mandatory when current is below min_required_version and is_force_update is true', () async {
      const jsonTemplate = '''
{
  "parameters": {
    "force_update_config": {
      "defaultValue": {
        "value": "{\\"min_required_version\\":\\"1.2.0\\",\\"latest_version\\":\\"1.2.0\\",\\"is_force_update\\":true}"
      }
    }
  }
}
''';
      rcService.setFallbackJsonForTesting(jsonTemplate);
      updateService.mockCurrentVersion = '1.0.0';

      final details = await updateService.checkForUpdate();

      expect(details.requirement, equals(UpdateRequirement.mandatory));
      expect(details.isMandatory, isTrue);
      expect(details.hasUpdate, isTrue);
      expect(details.currentVersion, equals('1.0.0'));
      expect(details.minVersion, equals('1.2.0'));
    });

    test('Returns flexible when current is below latest_version but is_force_update is false', () async {
      const jsonTemplate = '''
{
  "parameters": {
    "force_update_config": {
      "defaultValue": {
        "value": "{\\"min_required_version\\":\\"1.0.0\\",\\"latest_version\\":\\"1.2.0\\",\\"is_force_update\\":false}"
      }
    }
  }
}
''';
      rcService.setFallbackJsonForTesting(jsonTemplate);
      updateService.mockCurrentVersion = '1.0.0';

      final details = await updateService.checkForUpdate();

      expect(details.requirement, equals(UpdateRequirement.flexible));
      expect(details.isMandatory, isFalse);
      expect(details.hasUpdate, isTrue);
      expect(details.latestVersion, equals('1.2.0'));
    });

    test('Returns none when app version is up to date', () async {
      const jsonTemplate = '''
{
  "parameters": {
    "force_update_config": {
      "defaultValue": {
        "value": "{\\"min_required_version\\":\\"1.0.0\\",\\"latest_version\\":\\"1.0.0\\",\\"is_force_update\\":true}"
      }
    }
  }
}
''';
      rcService.setFallbackJsonForTesting(jsonTemplate);
      updateService.mockCurrentVersion = '1.0.0';

      final details = await updateService.checkForUpdate();

      expect(details.requirement, equals(UpdateRequirement.none));
      expect(details.isMandatory, isFalse);
      expect(details.hasUpdate, isFalse);
    });

    test('launchStoreUrl invokes launcher with expected URL', () async {
      Uri? launchedUri;
      updateService.mockUrlLauncher = (uri, mode) async {
        launchedUri = uri;
        return true;
      };

      final result = await updateService.launchStoreUrl(
        url: 'https://play.google.com/store/apps/details?id=com.neev.codelock',
      );

      expect(result, isTrue);
      expect(launchedUri.toString(), equals('https://play.google.com/store/apps/details?id=com.neev.codelock'));
    });
  });

  group('CodeLockForceUpdateDialog Widget Tests', () {
    testWidgets('Mandatory update dialog renders properly with no "Maybe Later" button', (tester) async {
      const details = AppUpdateDetails(
        currentVersion: '1.0.0',
        minVersion: '1.1.0',
        latestVersion: '1.2.0',
        isForced: true,
        title: 'Mandatory Security Upgrade',
        message: 'Please update immediately to protect your encrypted credentials.',
        releaseNotes: ['Zero-day vulnerability patch', 'Optimized PBKDF2 iterations'],
        storeUrl: 'https://play.google.com/store/apps/details?id=com.neev.codelock',
        requirement: UpdateRequirement.mandatory,
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => CodeLockForceUpdateDialog.show(context, details: details),
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      // Verify title & version text
      expect(find.text('Mandatory Security Upgrade'), findsOneWidget);
      expect(find.text('v1.0.0'), findsOneWidget);
      expect(find.text('v1.2.0'), findsOneWidget);

      // Verify release notes
      expect(find.text('Zero-day vulnerability patch'), findsOneWidget);
      expect(find.text('Optimized PBKDF2 iterations'), findsOneWidget);

      // Verify Primary Action
      expect(find.text('Update Now'), findsOneWidget);

      // "Maybe Later" should NOT exist for mandatory update
      expect(find.text('Maybe Later'), findsNothing);
      expect(find.text('This update is required to keep your vault secure.'), findsOneWidget);
    });

    testWidgets('Flexible update dialog renders with "Maybe Later" button and dismisses on tap', (tester) async {
      const details = AppUpdateDetails(
        currentVersion: '1.0.0',
        minVersion: '1.0.0',
        latestVersion: '1.0.5',
        isForced: false,
        title: 'New Features Available',
        message: 'A fresh update is ready with quality of life improvements.',
        releaseNotes: ['Faster search', 'Dark mode refinements'],
        storeUrl: 'https://play.google.com/store/apps/details?id=com.neev.codelock',
        requirement: UpdateRequirement.flexible,
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => CodeLockForceUpdateDialog.show(context, details: details),
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      expect(find.text('New Features Available'), findsOneWidget);
      expect(find.text('Update Now'), findsOneWidget);
      expect(find.text('Maybe Later'), findsOneWidget);

      // Tapping "Maybe Later" dismisses dialog
      await tester.tap(find.text('Maybe Later'));
      await tester.pumpAndSettle();

      expect(find.text('New Features Available'), findsNothing);
    });

    testWidgets('Tapping "Update Now" triggers store launch', (tester) async {
      bool launchCalled = false;
      UpdateService.instance.mockUrlLauncher = (uri, mode) async {
        launchCalled = true;
        return true;
      };

      const details = AppUpdateDetails(
        currentVersion: '1.0.0',
        minVersion: '1.1.0',
        latestVersion: '1.1.0',
        isForced: true,
        title: 'Update Required',
        message: 'Security update needed.',
        releaseNotes: [],
        storeUrl: 'https://play.google.com/store/apps/details?id=com.neev.codelock',
        requirement: UpdateRequirement.mandatory,
      );

      await tester.pumpWidget(
        GetMaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => CodeLockForceUpdateDialog.show(context, details: details),
                child: const Text('Open Dialog'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Dialog'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Update Now'));
      await tester.pumpAndSettle();

      expect(launchCalled, isTrue);
    });
  });
}
