import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:local_auth/local_auth.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/security/security_service.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';

enum BiometricAuthStatus {
  success,
  cancelled,
  notAvailable,
  notEnrolled,
  lockedOut,
  permanentlyLockedOut,
  alreadyInProgress,
  failed,
}

class BiometricAuthResult {
  final BiometricAuthStatus status;
  final String? errorCode;
  final String? message;

  const BiometricAuthResult({
    required this.status,
    this.errorCode,
    this.message,
  });

  bool get isSuccess => status == BiometricAuthStatus.success;
}

class BiometricAvailability {
  final bool hasHardware;
  final bool isDeviceSupported;
  final bool isEnrolled;
  final List<BiometricType> enrolledTypes;

  /// The phone has face unlock, but does not offer it to this app now.
  final bool faceNotOffered;

  const BiometricAvailability({
    required this.hasHardware,
    required this.isDeviceSupported,
    required this.isEnrolled,
    required this.enrolledTypes,
    this.faceNotOffered = false,
  });

  bool get isAvailable => isEnrolled && (hasHardware || isDeviceSupported);

  String get label {
    final bool hasFace = enrolledTypes.contains(BiometricType.face);
    final bool hasFingerprint =
        enrolledTypes.contains(BiometricType.fingerprint);
    if (hasFace && !hasFingerprint) {
      return defaultTargetPlatform == TargetPlatform.iOS
          ? 'Face ID'
          : 'Face Unlock';
    }
    if (hasFingerprint && !hasFace) {
      return defaultTargetPlatform == TargetPlatform.iOS
          ? 'Touch ID'
          : 'Fingerprint';
    }
    if (hasFace && hasFingerprint) return 'Face or Fingerprint';
    return 'Biometrics';
  }

  /// The only word statistics get. Which kind a phone has stays on the phone.
  static const String statisticsType = 'Biometrics';

  bool get offersFace => enrolledTypes.contains(BiometricType.face);

  /// [label] with "Unlock" after it, once.
  String get unlockName => label.endsWith('Unlock') ? label : '$label Unlock';

  IconData get icon {
    final bool hasFace = enrolledTypes.contains(BiometricType.face);
    final bool hasFingerprint =
        enrolledTypes.contains(BiometricType.fingerprint);
    if (hasFace && !hasFingerprint) {
      return Icons.face_rounded;
    }
    return Icons.fingerprint_rounded;
  }
}

class BiometricService {
  BiometricService._internal();
  static final BiometricService instance = BiometricService._internal();

  final LocalAuthentication _auth = LocalAuthentication();
  bool _isAuthenticating = false;
  bool _hasPromptedSetupSuggestionThisSession = false;
  bool _pendingSetupAfterUnlock = false;
  DateTime? _lastAuthCompletedAt;
  Timer? _suppressionResetTimer;

  bool get isAuthenticating => _isAuthenticating;
  bool get hasPromptedSetupSuggestionThisSession =>
      _hasPromptedSetupSuggestionThisSession;
  bool get pendingSetupAfterUnlock => _pendingSetupAfterUnlock;

  void markSetupSuggestionPromptedThisSession() {
    _hasPromptedSetupSuggestionThisSession = true;
  }

  void requestSetupAfterUnlock() {
    _pendingSetupAfterUnlock = true;
  }

  bool consumeSetupAfterUnlock() {
    final bool pending = _pendingSetupAfterUnlock;
    _pendingSetupAfterUnlock = false;
    return pending;
  }

  /// True for a brief grace window after authentication completes so OS
  /// lifecycle `resumed` callbacks caused by dismissing the biometric sheet
  /// do not immediately re-lock the app.
  bool get wasRecentlyAuthenticating =>
      _lastAuthCompletedAt != null &&
      DateTime.now().difference(_lastAuthCompletedAt!).inMilliseconds < 2000;

  bool get _useBiometricOnly =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<BiometricAvailability> checkBiometricAvailability() async {
    try {
      final bool hasHardware = await _auth.canCheckBiometrics;
      final bool deviceSupported = await _auth.isDeviceSupported();
      List<BiometricType> enrolled = await _auth.getAvailableBiometrics();
      bool faceNotOffered = false;
      if (enrolled.contains(BiometricType.weak) ||
          enrolled.contains(BiometricType.strong)) {
        // Android only says how strong it is, so the name is asked apart.
        final types = await SecurityService.instance.unlockTypes();
        enrolled = [
          ...enrolled,
          if (types.contains('face')) BiometricType.face,
          if (types.contains('fingerprint')) BiometricType.fingerprint,
        ];
        faceNotOffered = types.contains('faceMaybe');
      }
      return BiometricAvailability(
        hasHardware: hasHardware,
        isDeviceSupported: deviceSupported,
        isEnrolled: enrolled.isNotEmpty,
        enrolledTypes: enrolled,
        faceNotOffered: faceNotOffered,
      );
    } on PlatformException catch (e) {
      debugPrint(
          "BiometricService: checkBiometricAvailability PlatformException: $e");
      return const BiometricAvailability(
        hasHardware: false,
        isDeviceSupported: false,
        isEnrolled: false,
        enrolledTypes: [],
      );
    } catch (e) {
      debugPrint("BiometricService: checkBiometricAvailability error: $e");
      return const BiometricAvailability(
        hasHardware: false,
        isDeviceSupported: false,
        isEnrolled: false,
        enrolledTypes: [],
      );
    }
  }

  Future<bool> isBiometricAvailable() async {
    final availability = await checkBiometricAvailability();
    return availability.isAvailable;
  }

  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      return await _auth.getAvailableBiometrics();
    } on PlatformException catch (e) {
      debugPrint(
          "BiometricService: getAvailableBiometrics PlatformException: $e");
      return [];
    } catch (e) {
      debugPrint("BiometricService: getAvailableBiometrics error: $e");
      return [];
    }
  }

  Future<String> getBiometricLabel() async {
    final availability = await checkBiometricAvailability();
    return availability.label;
  }

  /// Returns the device's [BiometricAvailability] when the user has entered
  /// the app with device biometrics enrolled/ON, has not yet enabled biometric
  /// unlock in the app, and has not dismissed or already seen the suggestion
  /// in the current session. Returns `null` otherwise.
  Future<BiometricAvailability?> checkBiometricSetupSuggestion() async {
    if (_hasPromptedSetupSuggestionThisSession) return null;
    if (LocalData.getIsLogin != true) return null;
    if (LocalData.getIsBiometric) return null;
    if (LocalData.getIsBiometricSuggestionDismissed) return null;

    final availability = await checkBiometricAvailability();
    if (!availability.isAvailable) return null;
    return availability;
  }

  /// Verifies device biometrics and enables biometric unlock in [LocalData]
  /// when verification succeeds.
  Future<BiometricAuthResult> enableBiometricUnlock({
    String reason = 'Verify your identity to enable biometric unlock',
    String source = 'settings',
  }) async {
    final availability = await checkBiometricAvailability();
    if (!availability.hasHardware && !availability.isDeviceSupported) {
      return const BiometricAuthResult(
        status: BiometricAuthStatus.notAvailable,
        message: 'Biometric authentication is not available on this device.',
      );
    }
    if (!availability.isEnrolled) {
      return const BiometricAuthResult(
        status: BiometricAuthStatus.notEnrolled,
        message:
            'No biometrics enrolled. Please add a fingerprint or face unlock in device settings.',
      );
    }

    final result = await authenticateWithStatus(reason: reason);
    if (result.isSuccess) {
      _pendingSetupAfterUnlock = false;
      await LocalData.setIsBiometric(true);
      AnalyticsService.instance.logCustomEvent(
        name: 'biometric_unlock_toggled',
        parameters: {'enabled': 1, 'source': source},
      );
    }
    return result;
  }

  /// Maps non-success [BiometricAuthStatus] values to user-facing messages.
  /// Returns `null` for silent statuses like user cancellation.
  static String? errorMessageFor(BiometricAuthStatus status) {
    switch (status) {
      case BiometricAuthStatus.success:
      case BiometricAuthStatus.cancelled:
      case BiometricAuthStatus.alreadyInProgress:
        return null;
      case BiometricAuthStatus.lockedOut:
      case BiometricAuthStatus.permanentlyLockedOut:
        return 'Biometrics temporarily locked. Please try again later.';
      case BiometricAuthStatus.notEnrolled:
        return 'No biometrics enrolled. Please set up fingerprint or face unlock in device settings.';
      case BiometricAuthStatus.notAvailable:
        return 'Biometric authentication is not available on this device.';
      case BiometricAuthStatus.failed:
        return 'Biometric verification failed. Please try again.';
    }
  }

  Future<BiometricAuthResult> authenticateWithStatus({
    String reason = 'Authenticate to unlock CodeLock',
  }) async {
    if (_isAuthenticating) {
      debugPrint(
          "BiometricService: Authentication already in progress, skipping.");
      return const BiometricAuthResult(
        status: BiometricAuthStatus.alreadyInProgress,
      );
    }

    final availability = await checkBiometricAvailability();
    if (!availability.hasHardware && !availability.isDeviceSupported) {
      return const BiometricAuthResult(
        status: BiometricAuthStatus.notAvailable,
        message: 'Biometric authentication is not available on this device.',
      );
    }
    if (!availability.isEnrolled) {
      return const BiometricAuthResult(
        status: BiometricAuthStatus.notEnrolled,
        message:
            'No biometrics enrolled on this device. Please set up fingerprint or face unlock in device settings.',
      );
    }

    _isAuthenticating = true;
    _suppressionResetTimer?.cancel();
    _setExternalIntentSuppression(true);

    try {
      final bool authenticated = await _auth.authenticate(
        localizedReason: reason,
        options: AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: _useBiometricOnly,
          useErrorDialogs: false,
        ),
      );
      if (authenticated) {
        return const BiometricAuthResult(status: BiometricAuthStatus.success);
      }
      return const BiometricAuthResult(status: BiometricAuthStatus.cancelled);
    } on PlatformException catch (e) {
      debugPrint(
          "BiometricService: authenticate PlatformException: ${e.code} - ${e.message}");
      return BiometricAuthResult(
        status: _mapPlatformExceptionCode(e.code),
        errorCode: e.code,
        message: e.message,
      );
    } catch (e) {
      debugPrint("BiometricService: authenticate error: $e");
      return BiometricAuthResult(
        status: BiometricAuthStatus.failed,
        message: e.toString(),
      );
    } finally {
      _isAuthenticating = false;
      _lastAuthCompletedAt = DateTime.now();
      _scheduleSuppressionReset();
    }
  }

  Future<bool> authenticate({
    String reason = 'Authenticate to unlock CodeLock',
  }) async {
    final result = await authenticateWithStatus(reason: reason);
    return result.isSuccess;
  }

  BiometricAuthStatus _mapPlatformExceptionCode(String code) {
    switch (code) {
      case auth_error.notEnrolled:
      case auth_error.passcodeNotSet:
        return BiometricAuthStatus.notEnrolled;
      case auth_error.notAvailable:
      case auth_error.otherOperatingSystem:
      case auth_error.biometricOnlyNotSupported:
        return BiometricAuthStatus.notAvailable;
      case auth_error.lockedOut:
        return BiometricAuthStatus.lockedOut;
      case auth_error.permanentlyLockedOut:
        return BiometricAuthStatus.permanentlyLockedOut;
      case 'auth_in_progress':
        return BiometricAuthStatus.alreadyInProgress;
      default:
        return BiometricAuthStatus.failed;
    }
  }

  void _setExternalIntentSuppression(bool suppressed) {
    if (Get.isRegistered<AdService>()) {
      AdService.to.isIntentSuppressed = suppressed;
    }
  }

  void _scheduleSuppressionReset() {
    _suppressionResetTimer?.cancel();
    if (!Get.isRegistered<AdService>()) return;
    _suppressionResetTimer = Timer(const Duration(seconds: 2), () {
      if (!_isAuthenticating) {
        _setExternalIntentSuppression(false);
      }
    });
  }

  Future<void> cancelAuthentication() async {
    try {
      await _auth.stopAuthentication();
    } catch (e) {
      debugPrint("BiometricService: cancelAuthentication error: $e");
    } finally {
      _isAuthenticating = false;
      _suppressionResetTimer?.cancel();
      _setExternalIntentSuppression(false);
    }
  }

  @visibleForTesting
  void resetForTesting() {
    _suppressionResetTimer?.cancel();
    _suppressionResetTimer = null;
    _isAuthenticating = false;
    _hasPromptedSetupSuggestionThisSession = false;
    _pendingSetupAfterUnlock = false;
    _lastAuthCompletedAt = null;
    _setExternalIntentSuppression(false);
  }
}
