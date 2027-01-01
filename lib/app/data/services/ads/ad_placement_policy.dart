/// Decides where ads may ever appear, independent of Remote Config.
///
/// Remote Config can switch an allowed placement off, but it can never switch
/// a blocked one on. Anything that authenticates the user, moves vault data
/// (restore) or asks for typing stays ad free.
class AdPlacementPolicy {
  AdPlacementPolicy._();

  /// Screens that never show an ad of any format.
  static const Set<String> adFreeScreens = <String>{
    // App start and exit
    'loading_screen',
    'exit_dialog',
    // Authentication
    'start_screen',
    'onboarding_screen',
    'master_password_screen',
    'change_codelock_screen',
    // Moving vault data
    'restore_screen',
    // Forms. The keyboard hides a banner here, so it would earn little and
    // stand close to Save.
    'info_add_value_screen',
    'field_screen',
    'edit_field_screen',
    'business_add_screen',
    // Changes many records at once
    'number_update_screen',
    // Someone may be on the phone with a scammer or have lost the phone. An ad
    // here could offer a false helpline.
    'scam_check_screen',
    'scam_stop_screen',
    'lost_phone_plan_screen',
    // Simple mode, for people who tap an ad by mistake
    'simple_home_screen',
    'simple_list_screen',
    'simple_record_screen',
  };

  /// Leaving one of these screens is a natural break, so it may be followed by
  /// an interstitial. A record itself is not one: the user may have just copied
  /// a password and be in a hurry. All but the record list are off until
  /// Remote Config turns them on. The Premium screen counts only when it came by itself after
  /// unlocking and the user closed it.
  static const Set<String> interstitialScreens = <String>{
    'information_screen',
    'theme_screen',
    'setting_screen',
    'safety_tools_screen',
    'help_about_screen',
    'language_screen',
    'premium_screen',
  };

  /// Rewarded video is only offered for optional extras.
  static const Set<String> rewardedScreens = <String>{'theme_screen'};

  static bool isAllowed(String? screenName, String adType) {
    final screen = (screenName ?? '').trim().toLowerCase();
    if (adFreeScreens.contains(screen)) return false;
    switch (adType.trim().toLowerCase()) {
      case 'interstitial':
        return interstitialScreens.contains(screen);
      case 'interstitial_fallback':
        // AdMob does not allow interstitials on app load.
        return false;
      case 'rewarded':
        return rewardedScreens.contains(screen);
      default:
        return true;
    }
  }

  /// Records above the first in-list native ad. The admin panel may raise this
  /// but not lower it.
  static const int minListFirst = 2;

  /// Records between two in-list native ads. The admin panel may raise this but
  /// not lower it: with fewer, two ads would fill one screen.
  static const int minListInterval = 6;

  /// Most native ads in one list, whatever its length.
  static const int maxListAds = 2;

  /// Whether an ad follows the record at [index] in a list of [itemCount]: the
  /// first one after [first] records, the next one [interval] records later.
  /// Shorter lists get a single ad after the last record.
  static bool showsListAdAfter(int index, int itemCount,
      {required int first, required int interval}) {
    if (itemCount <= 0 || index < 0 || index >= itemCount) return false;
    final start = first < minListFirst ? minListFirst : first;
    final step = interval < minListInterval ? minListInterval : interval;
    if (itemCount < start) return index == itemCount - 1;
    final past = index + 1 - start;
    return past >= 0 && past % step == 0 && past ~/ step < maxListAds;
  }
}
