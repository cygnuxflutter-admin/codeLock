import 'dart:async';
import 'dart:math' as math;
import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/custom/extension/extension.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/widget/code_lock_app_title.dart';
import 'package:code_lock/widget/code_lock_toast.dart';
import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/custom/string/code_lock_string.dart';
import 'package:code_lock/models/get_database/get_catmain.dart';
import 'package:code_lock/models/get_database/get_titles.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/widget/code_lock_container.dart';
import 'package:code_lock/widget/first_time_guide.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:code_lock/widget/code_lock_empty_state.dart';
import 'package:code_lock/widget/code_lock_alertdialogbox.dart';
import 'package:code_lock/widget/code_lock_native_ad.dart';
import 'package:code_lock/widget/code_lock_exit_dialog.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/analytics_service.dart';
import 'package:code_lock/services/biometric_service.dart';
import 'package:code_lock/services/shortcut_service.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:code_lock/services/vault_share_helper.dart';
import 'package:code_lock/widget/biometric_suggestion_sheet.dart';
import 'package:code_lock/widget/live_totp_widgets.dart';
import 'package:code_lock/widget/password_generator_dialog.dart';
import 'package:code_lock/widget/vault_insights_widgets.dart';

import 'package:flutter_swipe_action_cell/core/cell.dart';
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

  @override
  void initState() {
    super.initState();
    languageScreenController = Get.isRegistered<LanguageScreenController>()
        ? Get.find<LanguageScreenController>()
        : Get.put(LanguageScreenController());
    homeScreen = Get.isRegistered<HomeScreenController>()
        ? Get.find<HomeScreenController>()
        : Get.put(HomeScreenController());
    _forceTourFromArgs =
        Get.arguments is Map && (Get.arguments as Map)['startTour'] == true;
    ShortcutService.instance.onPendingActionReceived = () {
      if (!mounted) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _consumePendingShortcutIfReady();
      });
    };
  }

  @override
  void dispose() {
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

  void _maybeAutoStartTour(int totalItems, bool hasCategories) {
    final bool shouldForceTour = _forceTourFromArgs;
    final bool willStartTour = !_tourAutoTriggered &&
        (shouldForceTour || (!LocalData.getIsHomeCoachDone && totalItems == 0)) &&
        hasCategories;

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
      if (!shouldForceTour && LocalData.getIsHomeCoachDone) return;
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
        'biometric_type': availability.label,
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
    if (_firstCategoryKey.currentContext == null && _scrollController.hasClients) {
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
      steps: [
        CoachStepData(
          targetKey: _firstCategoryKey,
          title: "1. Tap Any Category to Save Info",
          description:
              "Choose Bank Accounts, Web Logins, Credit Cards, or any category to view and store encrypted entries inside.",
          icon: Icons.folder_open_rounded,
          accentColor: CodeLockColor.accentVibrant,
          targetBorderRadius: 22,
        ),
        CoachStepData(
          targetKey: _addButtonKey,
          title: "2. Quick Add Records or Folders",
          description:
              "Tap + anytime to quickly save a new record in any category, or create a brand-new custom category.",
          icon: Icons.add_circle_outline_rounded,
          accentColor: CodeLockColor.accentSecondary,
          targetBorderRadius: 14,
        ),
        CoachStepData(
          targetKey: _lockButtonKey,
          title: "3. Instant Vault Lock",
          description:
              "Tap the Lock button anytime to immediately lock your screen whenever you step away.",
          icon: Icons.lock_outline_rounded,
          accentColor: CodeLockColor.accentAmber,
          targetBorderRadius: 14,
        ),
        CoachStepData(
          targetKey: _settingsButtonKey,
          title: "4. Password Tools & Safe Backup",
          description:
              "Open Settings to generate strong passwords, run a security audit, or back up your encrypted vault.",
          icon: Icons.settings_outlined,
          accentColor: CodeLockColor.accentPurple,
          targetBorderRadius: 14,
        ),
      ],
      onComplete: () {
        _activeTourEntry = null;
        LocalData.setIsHomeCoachDone(true);
        if (mounted && _scrollController.hasClients && _scrollController.offset > 0) {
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

  Future<void> _openQuickAddForCategory(CatMainModel cat) async {
    detectOnTap();
    await Get.toNamed(
      AppRoutes.Infoaddvalue,
      arguments: {
        'catId': cat.catId,
        'catName': cat.catName,
        'imgId': cat.imgId,
      },
    );
    if (mounted) {
      homeScreen.getCatMainData();
      homeScreen.getTitleData();
    }
  }

  Future<void> _openQuickTemplate(QuickTemplatePreset preset) async {
    detectOnTap();
    final catId = await homeScreen.ensureCategoryForTemplate(preset);
    if (!mounted || catId == null) return;
    await Get.toNamed(
      AppRoutes.Infoaddvalue,
      arguments: {
        'catId': catId,
        'catName': preset.categoryName,
      },
    );
    if (mounted) {
      await homeScreen.getCatMainData();
      await homeScreen.getTitleData();
    }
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
            fieldsForDocument: (doc) => VaultShareHelper.entriesFromRawDescriptions(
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
    await homeScreen.getCatMainData();
    await homeScreen.getTitleData();
  }

  void _openQuickAddSheet() {
    detectOnTap();
    QuickAddActionSheet.show(
      context,
      categories: homeScreen.catMainTable,
      onSelectCategory: _openQuickAddForCategory,
      onSelectTemplate: _openQuickTemplate,
      onCreateCategory: () async {
        detectOnTap();
        await Get.toNamed(AppRoutes.FieldScreen);
        if (mounted) {
          await homeScreen.getCatMainData();
          await homeScreen.getTitleData();
        }
      },
    );
  }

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
      child: Scaffold(
        extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        toolbarHeight: 60,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 14.0),
          child: Center(
            child: InkWell(
              key: _lockButtonKey,
              onTap: () {
                homeScreen.time.stopTimer();
                Get.offAllNamed(AppRoutes.MasterPassword);
              },
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: CodeLockColor.glassBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: CodeLockColor.glassBorder,
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  size: 19,
                  color: CodeLockColor.white,
                ),
              ),
            ),
          ),
        ),
        centerTitle: true,
        title: const CodeLockAppTitle(
          fontSize: 17,
          badgeSize: 22,
          letterSpacing: 1.0,
          badgeSpacing: 6,
        ),
        actions: [
          Center(
            child: InkWell(
              key: _addButtonKey,
              onTap: _openQuickAddSheet,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: CodeLockColor.glassBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: CodeLockColor.glassBorder,
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.add_rounded,
                  size: 20,
                  color: CodeLockColor.accentVibrant,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: InkWell(
                key: _settingsButtonKey,
                onTap: () async {
                  detectOnTap();
                  await Get.toNamed(AppRoutes.SettingScreen);
                  if (mounted) {
                    homeScreen.refreshVaultInsights();
                  }
                },
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: CodeLockColor.glassBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: CodeLockColor.glassBorder,
                          width: 1.2,
                        ),
                      ),
                      child: Icon(
                        Icons.settings_outlined,
                        size: 19,
                        color: CodeLockColor.white,
                      ),
                    ),
                    if (homeScreen.shouldShowBiometricBadge)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          key: const Key('home_settings_biometric_badge'),
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: CodeLockColor.accentAmber,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: CodeLockColor.bgGradientStart,
                              width: 1.6,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: CodeLockColor.accentAmber
                                    .withValues(alpha: 0.55),
                                blurRadius: 6,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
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
                  onQuickAddCategory: _openQuickAddForCategory,
                  onCreateCategory: () {
                    detectOnTap();
                    Get.toNamed(AppRoutes.FieldScreen);
                  },
                  onMaybeAutoStartTour: _maybeAutoStartTour,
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

class CatMainDashboard extends GetView<HomeScreenController> {
  final String searchQuery;
  final bool isGridView;
  final bool isQuickGuideDismissed;
  final GlobalKey firstCategoryKey;
  final Function(String) onSearchChanged;
  final Function(bool) onToggleView;
  final VoidCallback onDismissQuickGuide;
  final VoidCallback onStartTour;
  final VoidCallback onOpenGuideSheet;
  final ValueChanged<CatMainModel> onQuickAddCategory;
  final VoidCallback onCreateCategory;
  final void Function(int totalItems, bool hasCategories) onMaybeAutoStartTour;
  final ScrollController scrollController;
  final TextEditingController searchController;

  CatMainDashboard({
    required this.searchQuery,
    required this.isGridView,
    required this.isQuickGuideDismissed,
    required this.firstCategoryKey,
    required this.onSearchChanged,
    required this.onToggleView,
    required this.onDismissQuickGuide,
    required this.onStartTour,
    required this.onOpenGuideSheet,
    required this.onQuickAddCategory,
    required this.onCreateCategory,
    required this.onMaybeAutoStartTour,
    required this.scrollController,
    required this.searchController,
    Key? key,
  }) : super(key: key);

  final AppDataBase _appDataBase = AppDataBase();

  Future<void> _openCategory(CatMainModel catMain) async {
    detectOnTap();
    int openCount = int.tryParse(catMain.openedCount ?? '0') ?? 0;
    final updateCount = CatMainModel(
      catId: catMain.catId,
      catName: catMain.catName,
      openedCount: (openCount + 1).toString(),
      imgId: catMain.imgId,
    );
    _appDataBase.updateCount(
      updateCount.toMap(),
      Tables.catMain,
      catMain.catId.toString(),
    );

    await Get.toNamed(
      AppRoutes.InformationScreen,
      arguments: {
        'catId': catMain.catId,
        'catName': catMain.catName,
        'imgId': catMain.imgId,
      },
    );
    await controller.getCatMainData();
    await controller.getTitleData();
  }

  Future<void> _openTitleRecord(TitleModel record, {bool editMode = false}) async {
    detectOnTap();
    if (record.titleId != null) {
      final openCount = int.tryParse(record.openedCount ?? '0') ?? 0;
      final updateCount = TitleModel(
        catId: record.catId,
        titleId: record.titleId,
        titleName: record.titleName,
        openedCount: (openCount + 1).toString(),
      );
      _appDataBase.updateTitleCount(
        updateCount.toMap(),
        Tables.titles,
        record.titleId!,
      );
    }

    await Get.toNamed(
      AppRoutes.DescriptionScreen,
      arguments: {
        'titleId': record.titleId,
        'titleName': record.titleName,
        'catId': record.catId,
        'catName': controller.categoryNameFor(record.catId),
        'imgId': controller.categoryImgIdFor(record.catId),
        'isEditMode': editMode,
      },
    );
    await controller.getCatMainData();
    await controller.getTitleData();
  }

  Future<void> _handleChecklistAction(
      BuildContext context, VaultChecklistAction action) async {
    detectOnTap();
    if (action == VaultChecklistAction.biometrics &&
        !LocalData.getIsBiometric) {
      final availability =
          await BiometricService.instance.checkBiometricAvailability();
      if (!context.mounted) return;
      if (availability.isAvailable) {
        await BiometricSuggestionSheet.show(
          context,
          availability: availability,
          source: 'vault_health_checkup',
          onEnabled: controller.refreshVaultInsights,
        );
        controller.refreshVaultInsights();
        return;
      }
    }
    await Get.toNamed(AppRoutes.SettingScreen);
    controller.refreshVaultInsights();
  }

  void _confirmDeleteCategory(BuildContext context, CatMainModel catMain) {
    detectOnTap();
    HapticFeedback.lightImpact();

    CodeLockAlertDialogbox(
      context,
      titletext: "Delete Category?",
      text: "Are you sure you want to delete '${catMain.catName}' and all its stored records?",
      first: allLanguages!.cancel,
      second: allLanguages!.delete,
      NoOnPressed: () {
        detectOnTap();
        Get.back();
      },
      YesOnPressed: () async {
        detectOnTap();
        Get.back();
        String? catIdToDelete = catMain.catId;
        if (catIdToDelete != null) {
          await _appDataBase.deleteDatabase(catIdToDelete, Tables.catMain);
          await _appDataBase.deleteDatabase(catIdToDelete, Tables.subCat);
          await _appDataBase.deleteDatabase(catIdToDelete, Tables.titles);
          await _appDataBase.deleteDatabase(catIdToDelete, Tables.descriptions);
          controller.getCatMainData();
          controller.getTitleData();
          ScaffoldMessenger.of(context).showSnackBar(
            snackBar(
              context: context,
              msg: "Category Deleted Successfully",
            ),
          );
          AdService.to.onActionClick(screenName: 'home_screen', onProceed: () {});
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Obx(
      () {
        switch (controller.status.value) {
          case Status.loading:
            return Center(
              child: CircularProgressIndicator(color: CodeLockColor.accentVibrant),
            );

          case Status.error:
            return Center(
              child: Text(
                CodeLockString.error,
                style: TextStyle(color: CodeLockColor.white),
              ),
            );

          case Status.done:
            return StreamBuilder<List<CatMainModel>>(
              initialData: controller.catMainTable,
              stream: controller.catMainTableStreamController.stream,
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  List<CatMainModel> catMainList = snapshot.data!;
                  
                  // Filter by search query
                  List<CatMainModel> filteredList = searchQuery.isEmpty
                      ? catMainList
                      : catMainList
                          .where((c) =>
                              (c.catName ?? '').toLowerCase().contains(searchQuery))
                          .toList();

                  int totalItems = controller.titles.length;
                  final summary = controller.insights.value;
                  final matchedRecords = searchQuery.isEmpty
                      ? const <TitleModel>[]
                      : controller.searchTitles(searchQuery);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    onMaybeAutoStartTour(totalItems, filteredList.isNotEmpty);
                  });

                  return LayoutBuilder(
                    builder: (context, viewport) {
                      final horizontalPad =
                          ResponsiveLayout.contentHorizontalPadding(
                        viewport.maxWidth,
                        maxWidth: 1040.0,
                      );
                      final extraCenterPad = math.max(0.0, horizontalPad - 20.0);

                      return CustomScrollView(
                        controller: scrollController,
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          // Modern Vault Status Hero Banner
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.only(
                                  left: horizontalPad,
                                  right: horizontalPad,
                                  top: 12,
                                  bottom: 16),
                          child: Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  CodeLockColor.accentVibrant.withOpacity(0.14),
                                  CodeLockColor.accentSecondary.withOpacity(0.06),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: CodeLockColor.accentVibrant.withOpacity(0.25),
                                width: 1.2,
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        CodeLockColor.accentGradientStart,
                                        CodeLockColor.accentGradientEnd,
                                      ],
                                    ),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: CodeLockColor.accentVibrant
                                            .withOpacity(0.35),
                                        blurRadius: 10,
                                        offset: const Offset(0, 3),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.shield_rounded,
                                    color: Colors.white,
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Container(
                                            width: 7,
                                            height: 7,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: CodeLockColor.accentVibrant,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              "VAULT SECURED",
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                letterSpacing: 1.0,
                                                color:
                                                    CodeLockColor.accentVibrant,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        "All Records Encrypted",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700,
                                          color: CodeLockColor.white,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      InkWell(
                                        onTap: onOpenGuideSheet,
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 9, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: CodeLockColor.glassBg
                                                .withOpacity(0.85),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: CodeLockColor.accentSecondary
                                                  .withOpacity(0.35),
                                              width: 1,
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.help_outline_rounded,
                                                size: 13,
                                                color:
                                                    CodeLockColor.accentSecondary,
                                              ),
                                              const SizedBox(width: 5),
                                              Flexible(
                                                child: Text(
                                                  "How it works",
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w700,
                                                    color: CodeLockColor
                                                        .accentSecondary,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                // Statistics Pill Box
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: CodeLockColor.glassBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: CodeLockColor.glassBorder,
                                      width: 1,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        "$totalItems",
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 16,
                                          color: CodeLockColor.white,
                                        ),
                                      ),
                                      Text(
                                        "Saved",
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: CodeLockColor.white
                                              .withOpacity(0.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      // Retention Strip: Vault Health Score, Expiry Alerts & Backup Nudge
                      if (searchQuery.isEmpty &&
                          totalItems > 0 &&
                          summary != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: extraCenterPad),
                            child: VaultRetentionStrip(
                              summary: summary,
                              totalRecords: totalItems,
                              onTapHealth: () {
                                detectOnTap();
                                VaultCheckupSheet.show(
                                  context,
                                  summary: summary,
                                  onActionTap: (action) =>
                                      _handleChecklistAction(context, action),
                                );
                              },
                              onTapExpiry: () {
                                detectOnTap();
                                if (summary.expiringItems.length == 1) {
                                  final item = summary.expiringItems.first;
                                  _openTitleRecord(
                                    TitleModel(
                                      catId: item.catId,
                                      titleId: item.titleId,
                                      titleName: item.titleName,
                                    ),
                                  );
                                } else {
                                  ExpiringRecordsSheet.show(
                                    context,
                                    items: summary.expiringItems,
                                    onSelectItem: (item) => _openTitleRecord(
                                      TitleModel(
                                        catId: item.catId,
                                        titleId: item.titleId,
                                        titleName: item.titleName,
                                      ),
                                    ),
                                  );
                                }
                              },
                              onTapBackup: () async {
                                detectOnTap();
                                await Get.toNamed(AppRoutes.SettingScreen);
                                controller.refreshVaultInsights();
                              },
                            ),
                          ),
                        ),

                      // First-Time Quick-Start Guide Card (auto-hides once user saves a record or dismisses)
                      if (totalItems == 0 &&
                          !isQuickGuideDismissed &&
                          searchQuery.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.symmetric(
                                horizontal: extraCenterPad),
                            child: QuickStartGuideCard(
                              categories: catMainList,
                              onDismiss: onDismissQuickGuide,
                              onStartTour: onStartTour,
                              onQuickAddCategory: onQuickAddCategory,
                              onCreateCategory: onCreateCategory,
                            ),
                          ),
                        ),

                      // Slim Dismissible Biometric Setup Banner
                      if (searchQuery.isEmpty &&
                          controller.shouldShowBiometricBanner &&
                          controller.biometricAvailability.value != null)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: horizontalPad,
                              right: horizontalPad,
                              bottom: 14,
                            ),
                            child: BiometricReminderBanner(
                              availability:
                                  controller.biometricAvailability.value!,
                              onTapDetails: () async {
                                detectOnTap();
                                await BiometricSuggestionSheet.show(
                                  context,
                                  availability:
                                      controller.biometricAvailability.value!,
                                  source: 'home_banner_details',
                                  onEnabled: controller.refreshVaultInsights,
                                );
                                controller.refreshVaultInsights();
                              },
                              onEnabled: controller.refreshVaultInsights,
                              onDismiss: () async {
                                detectOnTap();
                                HapticFeedback.selectionClick();
                                await LocalData.setIsBiometricBannerDismissed(
                                    true);
                                AnalyticsService.instance.logCustomEvent(
                                  name: 'biometric_banner_dismissed',
                                  parameters: {
                                    'biometric_type': controller
                                        .biometricAvailability.value!.label,
                                  },
                                );
                                controller.refreshVaultInsights();
                              },
                            ),
                          ),
                        ),

                      // Starred / Favorites Quick Access Row
                      Builder(
                        builder: (context) {
                          List<TitleModel> favorites = controller.titles
                              .where((t) => LocalData.isTitleFavorite(t.titleId))
                              .toList();
                          if (favorites.isEmpty || searchQuery.isNotEmpty) {
                            return const SliverToBoxAdapter(
                                child: SizedBox.shrink());
                          }
                          return SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.only(
                                  left: horizontalPad,
                                  right: horizontalPad,
                                  bottom: 16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.star_rounded,
                                          size: 16,
                                          color: CodeLockColor.accentAmber),
                                      const SizedBox(width: 6),
                                      Text(
                                        "STARRED SHORTCUTS",
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: 1.0,
                                          color: CodeLockColor.accentAmber,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    height: 48,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      physics: const BouncingScrollPhysics(),
                                      itemCount: favorites.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(width: 10),
                                      itemBuilder: (context, idx) {
                                        TitleModel fav = favorites[idx];
                                        final favSpec =
                                            CategoryVisualSpec.resolve(
                                          controller
                                              .categoryNameFor(fav.catId),
                                          imgId: controller
                                              .categoryImgIdFor(fav.catId),
                                        );
                                        return InkWell(
                                          onTap: () => _openTitleRecord(fav),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: CodeLockColor.glassBg,
                                              borderRadius:
                                                  BorderRadius.circular(14),
                                              border: Border.all(
                                                color: favSpec.primary
                                                    .withValues(alpha: 0.40),
                                                width: 1.2,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  favSpec.vectorIcon ??
                                                      Icons.lock_rounded,
                                                  size: 16,
                                                  color: favSpec.primary,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  fav.titleName ?? "Item",
                                                  style: TextStyle(
                                                    color: CodeLockColor.white,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 14,
                                                  ),
                                                ),
                                                const SizedBox(width: 6),
                                                Icon(
                                                  Icons
                                                      .arrow_forward_ios_rounded,
                                                  size: 11,
                                                  color: CodeLockColor.white
                                                      .withOpacity(0.4),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),

                      // Live 2FA Codes Strip (daily-use OTP codes with 1-tap copy)
                      if (searchQuery.isEmpty &&
                          summary != null &&
                          summary.totpItems.isNotEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(
                              left: horizontalPad,
                              right: horizontalPad,
                              bottom: 16,
                            ),
                            child: LiveTotpHomeStrip(
                              items: summary.totpItems,
                              categoryNameFor: controller.categoryNameFor,
                              onViewAll: () {
                                detectOnTap();
                                LiveTotpSheet.show(
                                  context,
                                  items: summary.totpItems,
                                  categoryNameFor: controller.categoryNameFor,
                                  onSelectItem: (doc) => _openTitleRecord(doc),
                                );
                              },
                            ),
                          ),
                        ),

                      // Frequently Used & Quick IDs Row
                      if (searchQuery.isEmpty &&
                          summary != null &&
                          (summary.frequentlyUsedTitles.isNotEmpty ||
                              summary.documentTitles.isNotEmpty))
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(
                                left: horizontalPad,
                                right: horizontalPad,
                                bottom: 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Icon(Icons.bolt_rounded,
                                            size: 16,
                                            color: CodeLockColor.accentVibrant),
                                        const SizedBox(width: 5),
                                        Text(
                                          "QUICK ACCESS",
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: 1.0,
                                            color: CodeLockColor.accentVibrant,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (summary.documentTitles.isNotEmpty)
                                      InkWell(
                                        key: const Key('home_quick_ids_button'),
                                        onTap: () {
                                          detectOnTap();
                                          QuickDocumentsSheet.show(
                                            context,
                                            documents: summary.documentTitles,
                                            categoryNameFor:
                                                controller.categoryNameFor,
                                            onSelectDocument: (doc) =>
                                                _openTitleRecord(doc),
                                            fieldsForDocument: (doc) =>
                                                VaultShareHelper
                                                    .entriesFromRawDescriptions(
                                              controller.descriptions
                                                  .where((d) =>
                                                      d.titleId == doc.titleId)
                                                  .toList(),
                                              alreadyDecrypted: true,
                                            ),
                                          );
                                        },
                                        borderRadius: BorderRadius.circular(10),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 9, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: CodeLockColor.accentSecondary
                                                .withValues(alpha: 0.14),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                            border: Border.all(
                                              color: CodeLockColor
                                                  .accentSecondary
                                                  .withValues(alpha: 0.35),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.badge_outlined,
                                                size: 13,
                                                color: CodeLockColor
                                                    .accentSecondary,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                "Quick IDs (${summary.documentTitles.length})",
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: CodeLockColor
                                                      .accentSecondary,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                                if (summary.frequentlyUsedTitles.isNotEmpty) ...[
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    height: 44,
                                    child: ListView.separated(
                                      scrollDirection: Axis.horizontal,
                                      physics: const BouncingScrollPhysics(),
                                      itemCount:
                                          summary.frequentlyUsedTitles.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(width: 8),
                                      itemBuilder: (context, idx) {
                                        final freq =
                                            summary.frequentlyUsedTitles[idx];
                                        final freqSpec =
                                            CategoryVisualSpec.resolve(
                                          controller
                                              .categoryNameFor(freq.catId),
                                          imgId: controller
                                              .categoryImgIdFor(freq.catId),
                                        );
                                        return InkWell(
                                          onTap: () => _openTitleRecord(freq),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 8),
                                            decoration: BoxDecoration(
                                              color: CodeLockColor.glassBg,
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                              border: Border.all(
                                                color: freqSpec.primary
                                                    .withValues(alpha: 0.28),
                                                width: 1.1,
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  freqSpec.vectorIcon ??
                                                      Icons.history_rounded,
                                                  size: 15,
                                                  color: freqSpec.primary,
                                                ),
                                                const SizedBox(width: 6),
                                                Text(
                                                  freq.titleName ?? 'Item',
                                                  style: TextStyle(
                                                    color: CodeLockColor.white,
                                                    fontWeight: FontWeight.w600,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),

                      // Search Bar & Layout Switcher
                      SliverToBoxAdapter(
                        child: Padding(
                          padding:
                              EdgeInsets.symmetric(horizontal: horizontalPad),
                          child: Row(
                            children: [
                              // Search Input
                              Expanded(
                                child: Container(
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: CodeLockColor.glassBg,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: CodeLockColor.glassBorder,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: TextField(
                                    controller: searchController,
                                    onChanged: onSearchChanged,
                                    style: TextStyle(
                                        color: CodeLockColor.white, fontSize: 15),
                                    decoration: InputDecoration(
                                      hintText: "Search records & categories...",
                                      hintStyle: TextStyle(
                                        color: CodeLockColor.white.withOpacity(0.4),
                                        fontSize: 14,
                                      ),
                                      prefixIcon: Icon(
                                        Icons.search_rounded,
                                        color:
                                            CodeLockColor.white.withOpacity(0.5),
                                        size: 20,
                                      ),
                                      suffixIcon: searchQuery.isNotEmpty
                                          ? IconButton(
                                              icon: Icon(
                                                Icons.clear_rounded,
                                                size: 18,
                                                color: CodeLockColor.white
                                                    .withOpacity(0.6),
                                              ),
                                              onPressed: () {
                                                searchController.clear();
                                                onSearchChanged("");
                                              },
                                            )
                                          : null,
                                      border: InputBorder.none,
                                      contentPadding: const EdgeInsets.symmetric(
                                          vertical: 12),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Single Grid / List Toggle Button
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: CodeLockColor.glassBg,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: CodeLockColor.glassBorder,
                                    width: 1.2,
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(16),
                                    onTap: () {
                                      detectOnTap();
                                      onToggleView(!isGridView);
                                    },
                                    child: Center(
                                      child: Icon(
                                        isGridView
                                            ? Icons.view_agenda_outlined
                                            : Icons.grid_view_rounded,
                                        size: 22,
                                        color: CodeLockColor.accentVibrant,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Matching Records from Global Search
                      if (matchedRecords.isNotEmpty) ...[
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: EdgeInsets.only(
                                left: horizontalPad,
                                right: horizontalPad,
                                top: 16,
                                bottom: 8),
                            child: Text(
                              "MATCHING RECORDS (${matchedRecords.length})",
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: CodeLockColor.accentVibrant,
                                letterSpacing: 1.1,
                              ),
                            ),
                          ),
                        ),
                        SliverPadding(
                          padding:
                              EdgeInsets.symmetric(horizontal: horizontalPad),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                final rec = matchedRecords[index];
                                final catName =
                                    controller.categoryNameFor(rec.catId);
                                final catImgId =
                                    controller.categoryImgIdFor(rec.catId);
                                final recSpec = CategoryVisualSpec.resolve(
                                  catName,
                                  imgId: catImgId,
                                );
                                final recPalette =
                                    recSpec.palette(CodeLockColor.isDark);
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: InkWell(
                                    key: Key('search_record_${rec.titleId}'),
                                    onTap: () => _openTitleRecord(rec),
                                    borderRadius: BorderRadius.circular(16),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 12),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: recPalette.surfaceGradient,
                                        ),
                                        borderRadius: BorderRadius.circular(16),
                                        border: Border.all(
                                          color: recPalette.borderColor,
                                          width: 1.15,
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          CategoryBadgeIcon(
                                            spec: recSpec,
                                            palette: recPalette,
                                            iconSize: 18,
                                            padding: 8,
                                            radius: 11,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  rec.titleName ?? 'Record',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color:
                                                        recPalette.titleColor,
                                                    fontWeight: FontWeight.w700,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                                Text(
                                                  catName,
                                                  style: TextStyle(
                                                    color: recPalette
                                                        .subtitleColor,
                                                    fontSize: 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Icon(
                                            Icons.arrow_forward_ios_rounded,
                                            size: 13,
                                            color: recPalette.chevronColor,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                              childCount: matchedRecords.length > 8
                                  ? 8
                                  : matchedRecords.length,
                            ),
                          ),
                        ),
                      ],

                      // Prominent Native Ad Card on Dashboard
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 8, bottom: 4),
                          child: CodeLockNativeAd(
                            screenName: 'home_screen',
                            layoutType: NativeLayout.large,
                            margin: EdgeInsets.symmetric(
                                horizontal: horizontalPad, vertical: 4),
                          ),
                        ),
                      ),

                      // Section Title with Add Category Button
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(
                              left: horizontalPad,
                              right: horizontalPad,
                              top: 18,
                              bottom: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        "CATEGORIES",
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: CodeLockColor.white
                                              .withOpacity(0.55),
                                          letterSpacing: 1.2,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: CodeLockColor.glassBg,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                          color: CodeLockColor.glassBorder,
                                          width: 1,
                                        ),
                                      ),
                                      child: Text(
                                        "${filteredList.length}",
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: CodeLockColor.accentVibrant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () async {
                                  detectOnTap();
                                  await Get.toNamed(AppRoutes.FieldScreen);
                                  await controller.getCatMainData();
                                  await controller.getTitleData();
                                },
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 5),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        CodeLockColor.accentGradientStart,
                                        CodeLockColor.accentGradientEnd,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                    boxShadow: [
                                      BoxShadow(
                                        color: CodeLockColor.accentVibrant
                                            .withOpacity(0.3),
                                        blurRadius: 6,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.add_rounded,
                                        size: 16,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        "New Category",
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),

                      // Empty state check
                      if (filteredList.isEmpty && matchedRecords.isEmpty)
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.only(top: 40),
                            child: CodeLockEmptyState(
                              categoryName: searchQuery.isNotEmpty
                                  ? "No matches found"
                                  : "Home",
                              isHomeScreen: true,
                              onAddTap: searchQuery.isEmpty ? onCreateCategory : null,
                            ),
                          ),
                        )
                      else if (isGridView)
                        // Responsive Bento Grid Layout (2 cols mobile, 3 tablet, 4 desktop web)
                        SliverPadding(
                          padding: EdgeInsets.only(
                              left: horizontalPad,
                              right: horizontalPad,
                              bottom: 24),
                          sliver: SliverGrid(
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: ResponsiveLayout.gridColumns(
                                  viewport.maxWidth),
                              crossAxisSpacing: 14,
                              mainAxisSpacing: 14,
                              mainAxisExtent: ResponsiveLayout.gridCardExtent(
                                  viewport.maxWidth),
                            ),
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                CatMainModel catMain = filteredList[index];
                                int count = controller
                                    .getTitleDataContain(catMain.catId.toString())
                                    .length;

                                return GestureDetector(
                                  key: index == 0 ? firstCategoryKey : null,
                                  onTap: () => _openCategory(catMain),
                                  onLongPress: () =>
                                      _confirmDeleteCategory(context, catMain),
                                  child: HomeGridContainer(
                                    Label: catMain.catName.toString(),
                                    CountNo: count,
                                    imgId: catMain.imgId,
                                    MenuIcon: AssetImage(
                                      listOfIcon(catMain.imgId.toString()),
                                    ),
                                  ),
                                );
                              },
                              childCount: filteredList.length,
                            ),
                          ),
                        )
                      else
                        // List View Layout with Swipe Action
                        SliverPadding(
                          padding: EdgeInsets.only(
                              left: horizontalPad,
                              right: horizontalPad,
                              bottom: 24),
                          sliver: SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (context, index) {
                                CatMainModel catMain = filteredList[index];
                                int count = controller
                                    .getTitleDataContain(catMain.catId.toString())
                                    .length;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: SwipeActionCell(
                                    key: Key(catMain.catId.toString()),
                                    backgroundColor: Colors.transparent,
                                    trailingActions: [
                                      SwipeAction(
                                        backgroundRadius: 20.0,
                                        performsFirstActionWithFullSwipe: false,
                                        widthSpace: 88,
                                        color: CodeLockColor.accentRose,
                                        content: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            const Icon(
                                                Icons.delete_outline_rounded,
                                                color: Colors.white,
                                                size: 26),
                                            const SizedBox(height: 4),
                                            Text(
                                              allLanguages!.delete,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                        onTap: (handler) async {
                                          handler(false);
                                          _confirmDeleteCategory(context, catMain);
                                        },
                                      ),
                                    ],
                                    child: GestureDetector(
                                      key: index == 0 ? firstCategoryKey : null,
                                      onTap: () => _openCategory(catMain),
                                      child: Home_container(
                                        Label: catMain.catName.toString(),
                                        CountNo: count,
                                        imgId: catMain.imgId,
                                        MenuIcon: AssetImage(
                                          listOfIcon(catMain.imgId.toString()),
                                        ),
                                      ),
                                    ),
                                  ),
                                );
                              },
                              childCount: filteredList.length,
                            ),
                          ),
                        ),
                    ],
                  );
                    },
                  );
                } else if (snapshot.hasError) {
                  return Text('Error: ${snapshot.error}');
                } else {
                  return Center(
                    child: CircularProgressIndicator(
                      color: CodeLockColor.accentVibrant,
                    ),
                  );
                }
              },
            );
        }
      },
    );
  }
}
