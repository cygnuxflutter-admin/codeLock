import 'dart:io';
import 'dart:math' as math;
import 'package:code_lock/app/core/values/app_urls.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

enum UpdateRequirement {
  /// App is up to date with the latest version.
  none,

  /// A newer version is available, but updating is optional (can be dismissed).
  flexible,

  /// Current version is below the minimum required version; updating is mandatory.
  mandatory,
}

class AppUpdateDetails {
  final String currentVersion;
  final String minVersion;
  final String latestVersion;
  final bool isForced;
  final String title;
  final String message;
  final List<String> releaseNotes;
  final String storeUrl;
  final UpdateRequirement requirement;

  const AppUpdateDetails({
    required this.currentVersion,
    required this.minVersion,
    required this.latestVersion,
    required this.isForced,
    required this.title,
    required this.message,
    required this.releaseNotes,
    required this.storeUrl,
    required this.requirement,
  });

  bool get isMandatory => requirement == UpdateRequirement.mandatory;
  bool get hasUpdate => requirement != UpdateRequirement.none;
}

class UpdateService {
  UpdateService._internal();
  static final UpdateService instance = UpdateService._internal();

  String? _mockCurrentVersion;
  @visibleForTesting
  set mockCurrentVersion(String? v) => _mockCurrentVersion = v;

  Future<bool> Function(Uri uri, LaunchMode mode)? _mockUrlLauncher;
  @visibleForTesting
  set mockUrlLauncher(Future<bool> Function(Uri uri, LaunchMode mode)? mock) =>
      _mockUrlLauncher = mock;

  /// Compares two semantic version strings (e.g. "1.0.0", "1.0.2+3", "2.1.0-beta").
  /// Returns:
  ///   < 0 if v1 < v2
  ///   0   if v1 == v2
  ///   > 0 if v1 > v2
  static int compareVersions(String v1, String v2) {
    List<int> parse(String v) {
      final clean = v.split('+').first.split('-').first.trim();
      final parts = clean.split('.');
      return parts.map((p) => int.tryParse(p) ?? 0).toList();
    }

    final p1 = parse(v1);
    final p2 = parse(v2);

    final maxLen = math.max(p1.length, p2.length);
    for (int i = 0; i < maxLen; i++) {
      final part1 = i < p1.length ? p1[i] : 0;
      final part2 = i < p2.length ? p2[i] : 0;
      if (part1 != part2) {
        return part1.compareTo(part2);
      }
    }
    return 0;
  }

  /// Retrieves the current app version from `PackageInfo` or test mock.
  Future<String> getCurrentAppVersion() async {
    if (_mockCurrentVersion != null) {
      return _mockCurrentVersion!;
    }
    try {
      final info = await PackageInfo.fromPlatform();
      return info.version.isNotEmpty ? info.version : '1.0.0';
    } catch (e) {
      AdLogger.logWarning('UPDATE', 'Failed to get PackageInfo: $e');
      return '1.0.0';
    }
  }

  /// Checks whether an update is available or mandatory based on Firebase Remote Config.
  Future<AppUpdateDetails> checkForUpdate() async {
    if (!RemoteConfigService.instance.isInitialized) {
      try {
        await RemoteConfigService.instance.init();
      } catch (_) {}
    }
    final current = await getCurrentAppVersion();
    final rc = RemoteConfigService.instance;

    final minVer = rc.minRequiredVersion;
    final latestVer = rc.latestVersion;
    final isForced = rc.isForceUpdateEnabled;
    final title = rc.updateTitle;
    final message = rc.updateMessage;
    final notes = rc.updateReleaseNotes;
    final storeUrl = rc.updateStoreUrl;

    UpdateRequirement requirement = UpdateRequirement.none;

    final isBelowMin = compareVersions(current, minVer) < 0;
    final isBelowLatest = compareVersions(current, latestVer) < 0;

    if (isBelowMin && isForced) {
      requirement = UpdateRequirement.mandatory;
    } else if (isBelowMin || isBelowLatest) {
      requirement = UpdateRequirement.flexible;
    } else {
      requirement = UpdateRequirement.none;
    }

    AdLogger.logInfo(
      '[UpdateService] Check: Current: $current | Min: $minVer | Latest: $latestVer | Forced: $isForced => $requirement',
    );

    return AppUpdateDetails(
      currentVersion: current,
      minVersion: minVer,
      latestVersion: latestVer,
      isForced: isForced,
      title: title,
      message: message,
      releaseNotes: notes,
      storeUrl: storeUrl,
      requirement: requirement,
    );
  }

  /// Opens the store page (Google Play Store or Apple App Store).
  Future<bool> launchStoreUrl({String? url}) async {
    String targetUrl = (url != null && url.isNotEmpty)
        ? url
        : RemoteConfigService.instance.updateStoreUrl;

    if (targetUrl.isEmpty) {
      if (Platform.isAndroid) {
        targetUrl = AppUrls.playStore;
      } else {
        AdLogger.logWarning('UPDATE', 'No store URL configured for this platform.');
        return false;
      }
    }

    try {
      final uri = Uri.parse(targetUrl);
      AdLogger.logInfo('[UpdateService] Launching store URL: $targetUrl');

      if (_mockUrlLauncher != null) {
        return await _mockUrlLauncher!(uri, LaunchMode.externalApplication);
      }

      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        // Fallback for Android market:// link to https://
        if (targetUrl.startsWith('market://details?id=')) {
          final pkg = targetUrl.replaceFirst('market://details?id=', '');
          final webUri = Uri.parse(AppUrls.playStoreOf(pkg));
          return await launchUrl(webUri, mode: LaunchMode.externalApplication);
        }
      }

      return launched;
    } catch (e) {
      AdLogger.logWarning('UPDATE', 'Error launching store URL: $e');
      return false;
    }
  }
}
