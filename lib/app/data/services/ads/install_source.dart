import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/security/native_security.dart';

/// Whether the user came from a paid campaign or found the app by themself.
/// It has nothing to do with buying something in the app.
class InstallSource {
  InstallSource._();

  static const String paid = 'paid';
  static const String organic = 'organic';

  /// Until Play has answered, a user counts as organic.
  static bool get isPaid => LocalData.getInstallSource == paid;

  /// Asks Play until it answers once. The answer never changes after that.
  /// Empty when it is still not known.
  static Future<String> load() async {
    final saved = LocalData.getInstallSource;
    if (saved.isNotEmpty) return saved;
    final referrer = await NativeSecurity.call<String>('installReferrer')
        .timeout(const Duration(seconds: 10), onTimeout: () => null);
    if (referrer == null) return '';
    final source = isPaidReferrer(referrer) ? paid : organic;
    await LocalData.setInstallSource(source);
    return source;
  }

  static const _adClickIds = {'gclid', 'gbraid', 'wbraid', 'gad_source'};
  static const _adSources = {
    'google-ads',
    'googleads',
    'google_ads',
    'adwords',
    // Meta sends these for installs from its ads.
    'apps.facebook.com',
    'apps.instagram.com',
  };
  static final _adMediums =
      RegExp(r'^(cp[acimv]|ppc|ads?|display|paid([ _-]?(social|search))?)$');

  /// Reads the referrer of Play, such as `utm_source=google&utm_medium=cpc`.
  static bool isPaidReferrer(String referrer) {
    final Map<String, String> values;
    try {
      values = {
        for (final entry in Uri.splitQueryString(referrer.trim()).entries)
          entry.key.toLowerCase(): entry.value.trim().toLowerCase(),
      };
    } catch (_) {
      return false;
    }
    return _adClickIds.any((id) => (values[id] ?? '').isNotEmpty) ||
        _adSources.contains(values['utm_source']) ||
        _adMediums.hasMatch(values['utm_medium'] ?? '');
  }
}
