import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:code_lock/app/data/services/ads/ad_logger.dart';

/// Google UMP consent (GDPR and similar). No ad is requested until this
/// resolves, and the form only appears where Google says it is required.
class AdConsentService {
  AdConsentService._();
  static final AdConsentService instance = AdConsentService._();

  /// False while consent is being resolved, or when the user's choice means no
  /// ads may be requested. True by default so code that runs without
  /// [AdService] is unaffected.
  final ValueNotifier<bool> canRequestAds = ValueNotifier<bool>(true);

  /// Completes when the consent step is over, including any visible form.
  Future<void> gather() async {
    canRequestAds.value = false;
    bool allowed = true;
    try {
      final updateError = await _requestUpdate();
      if (updateError != null) {
        // Offline, or no consent message set up in the AdMob account. Keep any
        // earlier refusal, otherwise serve as before.
        AdLogger.logWarning('CONSENT',
            'Consent info unavailable (${updateError.errorCode}): ${updateError.message}');
        final status = await ConsentInformation.instance.getConsentStatus();
        allowed = status != ConsentStatus.required ||
            await ConsentInformation.instance.canRequestAds();
      } else {
        await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
          if (formError != null) {
            AdLogger.logWarning('CONSENT', 'Form error: ${formError.message}');
          }
        });
        allowed = await ConsentInformation.instance.canRequestAds();
      }
    } catch (e) {
      AdLogger.logWarning('CONSENT', 'Consent step failed: $e');
    }
    canRequestAds.value = allowed;
  }

  Future<FormError?> _requestUpdate() {
    final completer = Completer<FormError?>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () {
        if (!completer.isCompleted) completer.complete(null);
      },
      (error) {
        if (!completer.isCompleted) completer.complete(error);
      },
    );
    return completer.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () => FormError(errorCode: -1, message: 'Timed out'),
    );
  }

  /// Whether Settings must offer a way to change the ad privacy choice.
  Future<bool> isPrivacyOptionsRequired() async {
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  Future<void> showPrivacyOptions() async {
    try {
      await ConsentForm.showPrivacyOptionsForm((_) {});
      canRequestAds.value = await ConsentInformation.instance.canRequestAds();
    } catch (e) {
      AdLogger.logWarning('CONSENT', 'Privacy options failed: $e');
    }
  }
}
