import 'package:code_lock/app/modules/home/home_dashboard.dart';
import 'package:code_lock/app/modules/home/widgets/home_tour_steps.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/modules/premium/module_gate.dart';
import 'package:code_lock/app/modules/premium/premium_art.dart';
import 'package:code_lock/app/data/services/ads/ad_block_guard.dart';
import 'package:code_lock/app/modules/premium/paywall.dart';
import 'package:code_lock/app/modules/premium/premium_popup.dart';
import 'package:code_lock/app/modules/premium/premium_screen.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_nav_bar.dart';
import 'dart:async';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/widgets/code_lock_app_title.dart';
import 'package:code_lock/app/core/widgets/code_lock_message.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/first_time_guide.dart';
import 'package:flutter/material.dart';

import 'package:code_lock/app/core/widgets/code_lock_exit_dialog.dart';
import 'package:code_lock/app/modules/safety/simple_mode.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:code_lock/app/data/services/rating/rating_service.dart';
import 'package:code_lock/app/data/services/vault/shortcut_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:code_lock/app/data/services/vault/vault_share_helper.dart';
import 'package:code_lock/app/modules/home/widgets/biometric_suggestion_sheet.dart';
import 'package:code_lock/app/modules/home/widgets/live_totp_widgets.dart';
import 'package:code_lock/app/core/widgets/password_generator_dialog.dart';
import 'package:code_lock/app/modules/home/widgets/vault_insights_widgets.dart';

import 'package:get/get.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final LanguageScreenController languageScreenController;
  late final HomeScreenController homeScreen;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  String _searchQuery = "";
  bool _isGridView = LocalData.getIsGridView;
  bool _isQuickGuideDismissed = LocalData.getIsQuickGuideDismissed;

  final GlobalKey _lockButtonKey = GlobalKey();
  final GlobalKey _addButtonKey = GlobalKey();
  final GlobalKey _settingsButtonKey = GlobalKey();
  final GlobalKey _firstCategoryKey = GlobalKey();

  OverlayEntry? _activeTourEntry;
  Timer? _tourDelayTimer;
  Timer? _biometricSuggestionTimer;
  bool _tourAutoTriggered = false;
  bool _biometricSuggestionScheduled = false;
  bool _forceTourFromArgs = false;
  final HomeOffer? _offer = Paywall.takeOffer();

  @override
  void initState() {
    super.initState();
    languageScreenController = Get.isRegistered<LanguageScreenController>()
        ? Get.find<LanguageScreenController>()
        : Get.put(LanguageScreenController());
    homeScreen = Get.isRegistered<HomeScreenController>()
        ? Get.find<HomeScreenController>()
        : Get.put(HomeScreenController());
    homeScreen.openAdd = _openQuickAddSheet;
    // A new user accepted the privacy terms only just now.
    AdBlockGuard.instance.check();
    PremiumService.instance.isActive.addListener(_onPremiumChanged);
    _forceTourFromArgs =
        Get.arguments is Map && (Get.arguments as Map)['startTour'] == true;
    ShortcutService.instance.onPendingActionReceived = () {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _consumePendingShortcutIfReady();
      });
      // A still screen draws no frame by itself.
      WidgetsBinding.instance.ensureVisualUpdate();
    };
  }

  /// Locks and the Premium button depend on it.
  void _onPremiumChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    if (homeScreen.openAdd == _openQuickAddSheet) homeScreen.openAdd = null;
    PremiumService.instance.isActive.removeListener(_onPremiumChanged);
    if (ShortcutService.instance.onPendingActionReceived != null) {
      ShortcutService.instance.onPendingActionReceived = null;
    }
    _tourDelayTimer?.cancel();
    _biometricSuggestionTimer?.cancel();
    if (_activeTourEntry?.mounted == true) {
      _activeTourEntry?.remove();
    }
    _activeTourEntry = null;
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// The tour starts only when asked for: from the quick guide card or Help.
  void _startRequestedTour(bool hasCategories) {
    final bool willStartTour =
        !_tourAutoTriggered && _forceTourFromArgs && hasCategories;

    if (!willStartTour) {
      if (homeScreen.hasLoadedCategories && !_tourAutoTriggered) {
        if (ShortcutService.instance.pendingAction != null) {
          _biometricSuggestionScheduled = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _consumePendingShortcutIfReady();
          });
          return;
        }
        if (!_biometricSuggestionScheduled) {
          _biometricSuggestionScheduled = true;
          final delay = BiometricService.instance.pendingSetupAfterUnlock
              ? const Duration(milliseconds: 150)
              : const Duration(milliseconds: 450);
          _scheduleBiometricSuggestion(delay: delay);
        }
      }
      return;
    }

    _tourAutoTriggered = true;
    _biometricSuggestionScheduled = true;
    _biometricSuggestionTimer?.cancel();
    _forceTourFromArgs = false;
    _tourDelayTimer?.cancel();
    _tourDelayTimer = Timer(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      if (ModalRoute.of(context)?.isCurrent != true) return;
      _startSpotlightTour();
    });
  }

  void _scheduleBiometricSuggestion({required Duration delay}) {
    _biometricSuggestionTimer?.cancel();
    _biometricSuggestionTimer = Timer(delay, () {
      _showBiometricSuggestionIfEligible();
    });
  }

  Future<void> _showBiometricSuggestionIfEligible() async {
    if (!mounted ||
        _activeTourEntry != null ||
        _tourDelayTimer?.isActive == true) {
      return;
    }
    if (ModalRoute.of(context)?.isCurrent != true) return;

    // Only one of them at an opening, and a wanted fingerprint goes first.
    if (_offer != null &&
        homeScreen.titles.isNotEmpty &&
        !BiometricService.instance.pendingSetupAfterUnlock) {
      return _offer == HomeOffer.premium
          ? PremiumPopup.show(context)
          : RatingService.ask();
    }

    final bool requestedFromLockScreen =
        BiometricService.instance.consumeSetupAfterUnlock();
    final BiometricAvailability? availability;
    if (requestedFromLockScreen) {
      if (LocalData.getIsBiometric) return;
      final checked =
          await BiometricService.instance.checkBiometricAvailability();
      availability = checked.isAvailable ? checked : null;
    } else {
      availability =
          await BiometricService.instance.checkBiometricSetupSuggestion();
    }
    if (availability == null) return;
    if (!mounted ||
        _activeTourEntry != null ||
        _tourDelayTimer?.isActive == true) {
      return;
    }
    if (ModalRoute.of(context)?.isCurrent != true) return;

    BiometricService.instance.markSetupSuggestionPromptedThisSession();
    AnalyticsService.instance.logCustomEvent(
      name: 'biometric_suggestion_shown',
      parameters: {
        'biometric_type': BiometricAvailability.statisticsType,
        'source': requestedFromLockScreen
            ? 'lock_screen_hint'
            : 'home_entry_suggestion',
      },
    );

    await BiometricSuggestionSheet.show(
      context,
      availability: availability,
      source: requestedFromLockScreen
          ? 'lock_screen_hint'
          : 'home_entry_suggestion',
      onEnabled: homeScreen.refreshVaultInsights,
    );
    if (mounted) {
      homeScreen.refreshVaultInsights();
    }
  }

  Future<void> _startSpotlightTour() async {
    if (!mounted) return;
    if (_activeTourEntry?.mounted == true) {
      _activeTourEntry?.remove();
    }
    if (_firstCategoryKey.currentContext == null &&
        _scrollController.hasClients) {
      final targetOffset =
          (_scrollController.position.maxScrollExtent * 0.45).clamp(0.0, 280.0);
      await _scrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
      if (!mounted) return;
    }
    _activeTourEntry = HomeCoachTourOverlay.show(
      context,
      steps: homeTourSteps(
          category: _firstCategoryKey,
          add: _addButtonKey,
          lock: _lockButtonKey,
          settings: _settingsButtonKey),
      onComplete: () {
        _activeTourEntry = null;
        LocalData.setIsHomeCoachDone(true);
        if (mounted &&
            _scrollController.hasClients &&
            _scrollController.offset > 0) {
          _scrollController.animateTo(
            0,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
          );
        }
        if (mounted) {
          _scheduleBiometricSuggestion(
            delay: const Duration(milliseconds: 350),
          );
        }
      },
    );
  }

  void _openQuickAddForCategory(CatMainModel cat) {
    detectOnTap();
    openModule(context, AppModule.lockedCategory,
        scope: cat.catId ?? '',
        name: cat.catName ?? '',
        onAllowed: () => _addTo(cat));
  }

  Future<void> _addTo(CatMainModel cat) async {
    await Get.toNamed(
      AppRoutes.Infoaddvalue,
      arguments: {
        'catId': cat.catId,
        'catName': cat.catName,
        'imgId': cat.imgId,
      },
    );
    if (mounted) {
      homeScreen.reload();
    }
  }

  Future<void> _openQuickTemplate(QuickTemplatePreset preset) async {
    detectOnTap();
    final catId = await homeScreen.ensureCategoryForTemplate(preset);
    if (!mounted || catId == null) return;
    await openModule(context, AppModule.lockedCategory,
        scope: catId, name: preset.categoryName, onAllowed: () async {
      await Get.toNamed(
        AppRoutes.Infoaddvalue,
        arguments: {
          'catId': catId,
          'catName': preset.categoryName,
        },
      );
      if (mounted) {
        await homeScreen.reload();
      }
    });
  }

  void _consumePendingShortcutIfReady() {
    if (!mounted ||
        !homeScreen.hasLoadedCategories ||
        _activeTourEntry != null ||
        _tourDelayTimer?.isActive == true) {
      return;
    }
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final action = ShortcutService.instance.consumePendingAction();
    if (action == null) return;
    _executeShortcutAction(action);
  }

  void _executeShortcutAction(String action) {
    detectOnTap();
    final summary = homeScreen.insights.value;
    switch (action) {
      case ShortcutAction.quickAdd:
        _openQuickAddSheet();
        break;
      case ShortcutAction.live2fa:
        LiveTotpSheet.show(
          context,
          items: summary?.totpItems ?? const [],
          categoryNameFor: homeScreen.categoryNameFor,
          onSelectItem: (record) => _openShortcutRecord(record),
          onAddNew: _openQuickAddSheet,
        );
        break;
      case ShortcutAction.quickIds:
        final docs = summary?.documentTitles ?? const <TitleModel>[];
        if (docs.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            snackBar(
              context: context,
              msg: 'No Quick IDs saved yet — add a record with a photo first',
            ),
          );
        } else {
          QuickDocumentsSheet.show(
            context,
            documents: docs,
            categoryNameFor: homeScreen.categoryNameFor,
            onSelectDocument: (doc) => _openShortcutRecord(doc),
            fieldsForDocument: (doc) =>
                VaultShareHelper.entriesFromRawDescriptions(
              homeScreen.descriptions
                  .where((d) => d.titleId == doc.titleId)
                  .toList(),
              alreadyDecrypted: true,
            ),
          );
        }
        break;
      case ShortcutAction.passwordGen:
        PasswordGeneratorSheet.show(context);
        break;
    }
  }

  Future<void> _openShortcutRecord(TitleModel record) async {
    await Get.toNamed(
      AppRoutes.DescriptionScreen,
      arguments: {
        'titleId': record.titleId,
        'titleName': record.titleName,
        'catId': record.catId,
        'catName': homeScreen.categoryNameFor(record.catId),
        'imgId': homeScreen.categoryImgIdFor(record.catId),
        'isEditMode': false,
      },
    );
    await homeScreen.reload();
  }

  void _openQuickAddSheet() {
    detectOnTap();
    QuickAddActionSheet.show(
      context,
      categories: homeScreen.catMainTable,
      onSelectCategory: _openQuickAddForCategory,
      onSelectTemplate: _openQuickTemplate,
      onCreateCategory: () {
        detectOnTap();
        _createCategory();
      },
    );
  }

  void _createCategory() =>
      openModule(context, AppModule.newCategory, onAllowed: () async {
        await Get.toNamed(AppRoutes.FieldScreen);
        if (!mounted) return;
        await homeScreen.reload();
      });

  void _openHowItWorksSheet() {
    detectOnTap();
    HowItWorksSheet.show(
      context,
      onReplayTour: _startSpotlightTour,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      ThemeController.instance.themeVersion.value;
      return WillPopScope(
        onWillPop: () async {
          final shouldExit = await CodeLockExitDialog.show(context);
          return shouldExit ?? false;
        },
        child: SimpleMode.isOn
            ? const SimpleHomeScreen()
            : Scaffold(
                extendBodyBehindAppBar: true,
                bottomNavigationBar: CodeLockNavBar(
                  current: HomeTab.home,
                  addKey: _addButtonKey,
                  settingsKey: _settingsButtonKey,
                  settingsBadgeKey: homeScreen.shouldShowBiometricBadge
                      ? const Key('home_settings_biometric_badge')
                      : null,
                ),
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  toolbarHeight: 60,
                  centerTitle: false,
                  titleSpacing: 20,
                  title: const CodeLockAppTitle(
                    fontSize: 20,
                    badgeSize: 30,
                    badgeSpacing: 9,
                  ),
                  actions: [
                    IconButton(
                      key: _lockButtonKey,
                      tooltip: 'Lock vault',
                      onPressed: () {
                        homeScreen.time.stopTimer();
                        Get.offAllNamed(AppRoutes.MasterPassword,
                            arguments: const {'askFingerprint': false});
                      },
                      icon: Icon(Icons.lock_outline_rounded,
                          size: 23, color: CodeLockColor.white),
                    ),
                    if (PremiumService.isShown)
                      IconButton(
                        key: const Key('home_premium'),
                        tooltip: 'Premium',
                        onPressed: () {
                          detectOnTap();
                          PremiumScreen.open();
                        },
                        icon: const PremiumBadge(),
                      ),
                    const SizedBox(width: 8),
                  ],
                ),
                body: Container(
                  width: double.infinity,
                  height: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        CodeLockColor.bgGradientStart,
                        CodeLockColor.bgGradientEnd,
                      ],
                    ),
                  ),
                  child: SafeArea(
                    child: Column(
                      children: [
                        Expanded(
                          child: CatMainDashboard(
                            searchQuery: _searchQuery,
                            isGridView: _isGridView,
                            isQuickGuideDismissed: _isQuickGuideDismissed,
                            firstCategoryKey: _firstCategoryKey,
                            onSearchChanged: (val) {
                              setState(() {
                                _searchQuery = val.trim().toLowerCase();
                              });
                            },
                            onToggleView: (isGrid) {
                              setState(() {
                                _isGridView = isGrid;
                                LocalData.setIsGridView(isGrid);
                              });
                            },
                            onDismissQuickGuide: () {
                              detectOnTap();
                              LocalData.setIsQuickGuideDismissed(true);
                              setState(() {
                                _isQuickGuideDismissed = true;
                              });
                            },
                            onStartTour: _startSpotlightTour,
                            onOpenGuideSheet: _openHowItWorksSheet,
                            onQuickAction: _executeShortcutAction,
                            onQuickAddCategory: _openQuickAddForCategory,
                            onCreateCategory: () {
                              detectOnTap();
                              _createCategory();
                            },
                            onCategoriesShown: _startRequestedTour,
                            scrollController: _scrollController,
                            searchController: _searchController,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      );
    });
  }
}
