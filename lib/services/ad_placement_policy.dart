/// Decides where ads may ever appear, independent of Remote Config.
///
/// Remote Config can switch an allowed placement off, but it can never switch
/// a blocked one on. Anything that authenticates the user, shows or edits a
/// secret, or moves vault data (backup, restore, export) stays ad free.
class AdPlacementPolicy {
  AdPlacementPolicy._();

  /// Screens that never show an ad of any format.
  static const Set<String> adFreeScreens = <String>{
    // First run and app exit
    'loading_screen',
    'onboarding_screen',
    'onboarding_screen_2',
    'onboarding_screen_3',
    'onboarding_screen_4',
    'exit_dialog',
    // Authentication
    'start_screen',
    'master_password_screen',
    'change_codelock_screen',
    // Viewing or editing secrets
    'description_screen',
    'info_add_value_screen',
    'field_screen',
    'edit_field_screen',
    // Moving vault data
    'restore_screen',
  };

  /// Leaving one of these screens is a natural break, so it may be followed by
  /// an interstitial.
  static const Set<String> interstitialScreens = <String>{
    'information_screen',
    'theme_screen',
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

  /// Records between two in-list native ads. Remote Config may raise this but
  /// not lower it.
  static const int minListInterval = 6;

  /// Most native ads in one list, whatever its length.
  static const int maxListAds = 2;

  /// Whether an ad follows the record at [index] in a list of [itemCount].
  /// Short lists get a single ad after the last record.
  static bool showsListAdAfter(int index, int itemCount, int interval) {
    if (itemCount <= 0 || index < 0 || index >= itemCount) return false;
    final step = interval < minListInterval ? minListInterval : interval;
    if (itemCount < step) return index == itemCount - 1;
    final position = index + 1;
    return position % step == 0 && position ~/ step <= maxListAds;
  }
}
