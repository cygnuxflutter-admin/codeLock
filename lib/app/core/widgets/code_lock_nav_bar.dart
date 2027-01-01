import 'dart:async';

import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/safety/simple_mode.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/ads/break_observer.dart';
import 'package:code_lock/app/data/services/ads/interstitial_ad_manager.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

enum HomeTab {
  home('Home', Icons.home_outlined, Icons.home_rounded),
  safety('Safety tools', Icons.health_and_safety_outlined,
      Icons.health_and_safety_rounded),
  backup('Backup', Icons.cloud_upload_outlined, Icons.cloud_upload_rounded),
  settings('Settings', Icons.settings_outlined, Icons.settings_rounded);

  const HomeTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;

  String get route =>
      {
        safety: AppRoutes.SafetyToolsScreen,
        backup: AppRoutes.BackupSettingsScreen,
        settings: AppRoutes.SettingScreen,
      }[this] ??
      AppRoutes.HomeScreen;
}

/// The bar at the bottom of the four main screens, with a button that adds a
/// record or a category. Home always stays below the other three, so Back leads
/// there.
class CodeLockNavBar extends StatefulWidget {
  const CodeLockNavBar(
      {Key? key,
      required this.current,
      this.addKey,
      this.settingsKey,
      this.settingsBadgeKey})
      : super(key: key);

  final HomeTab current;
  final Key? addKey;
  final Key? settingsKey;

  /// Puts a dot on Settings.
  final Key? settingsBadgeKey;

  @override
  State<CodeLockNavBar> createState() => _CodeLockNavBarState();
}

class _CodeLockNavBarState extends State<CodeLockNavBar> {
  @override
  void dispose() {
    // The other screens can change what Home shows.
    if (widget.current != HomeTab.home &&
        Get.isRegistered<HomeScreenController>()) {
      final home = Get.find<HomeScreenController>();
      scheduleMicrotask(() async {
        if (home.isClosed) return;
        await home.getCatMainData();
        await home.getTitleData();
      });
    }
    super.dispose();
  }

  static bool _isHome(Route route) =>
      route.settings.name == AppRoutes.HomeScreen || route.isFirst;

  void _add() {
    detectOnTap();
    AnalyticsService.instance.logCustomEvent(
        name: 'add_button_tap', parameters: {'tab': widget.current.name});
    if (widget.current != HomeTab.home) {
      BreakObserver.withoutCounting(() => Get.until(_isHome));
    }
    if (Get.isRegistered<HomeScreenController>()) {
      Get.find<HomeScreenController>().openAdd?.call();
    }
  }

  void _open(HomeTab tab) {
    detectOnTap();
    if (tab == widget.current) return;
    // Going to Home counts as going back.
    if (tab != HomeTab.home) InterstitialAdManager.instance.count();
    if (tab == HomeTab.home) {
      Get.until(_isHome);
    } else if (widget.current == HomeTab.home) {
      Get.toNamed(tab.route);
    } else {
      Get.offNamedUntil(tab.route, _isHome);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (SimpleMode.isOn) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: CodeLockColor.bgGradientEnd,
        border: Border(top: BorderSide(color: CodeLockColor.glassBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Material(
          type: MaterialType.transparency,
          child: Row(
            children: [
              for (final tab in HomeTab.values) ...[
                _item(tab),
                if (tab == HomeTab.safety) _addItem(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _addItem() => Expanded(
        child: Center(
          heightFactor: 1,
          child: Tooltip(
            message: 'Add',
            excludeFromSemantics: true,
            child: Material(
              key: widget.addKey,
              color: CodeLockColor.accentGradientEnd,
              shape: const CircleBorder(),
              elevation: 2,
              child: Semantics(
                button: true,
                child: InkWell(
                  key: const Key('nav_add'),
                  customBorder: const CircleBorder(),
                  onTap: _add,
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.add_rounded,
                        size: 28, color: Colors.white, semanticLabel: 'Add'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _item(HomeTab tab) {
    final isSelected = tab == widget.current;
    final color =
        isSelected ? CodeLockColor.accentVibrant : CodeLockColor.infoText;
    final hasBadge = tab == HomeTab.settings && widget.settingsBadgeKey != null;
    return Expanded(
      key: tab == HomeTab.settings ? widget.settingsKey : null,
      child: Semantics(
        selected: isSelected,
        button: true,
        child: InkWell(
          key: Key('nav_${tab.name}'),
          onTap: () => _open(tab),
          child: SizedBox(
            height: 62,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Badge(
                  key: hasBadge ? widget.settingsBadgeKey : null,
                  isLabelVisible: hasBadge,
                  smallSize: 9,
                  backgroundColor: CodeLockColor.accentAmber,
                  child: Icon(isSelected ? tab.selectedIcon : tab.icon,
                      size: 24, color: color),
                ),
                const SizedBox(height: 3),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      tab.label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: color,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
