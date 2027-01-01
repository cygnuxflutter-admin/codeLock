import 'package:code_lock/app/modules/home/widgets/home_search_bar.dart';
import 'package:code_lock/app/modules/home/widgets/record_shelf.dart';
import 'package:code_lock/app/modules/home/widgets/search_results.dart';
import 'package:code_lock/app/modules/home/widgets/category_slivers.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/modules/premium/module_gate.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:code_lock/app/core/utils/extension.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/widgets/code_lock_message.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/values/code_lock_string.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/first_time_guide.dart';
import 'package:code_lock/app/core/widgets/setting_focus.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:code_lock/app/core/widgets/code_lock_empty_state.dart';
import 'package:code_lock/app/core/widgets/code_lock_alertdialogbox.dart';
import 'package:code_lock/app/core/widgets/code_lock_native_ad.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/data/services/security/vault_key_service.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:code_lock/app/modules/home/widgets/biometric_suggestion_sheet.dart';
import 'package:code_lock/app/modules/home/widgets/live_totp_widgets.dart';
import 'package:code_lock/app/modules/home/widgets/home_quick_actions.dart';
import 'package:code_lock/app/modules/home/widgets/security_overview_card.dart';
import 'package:code_lock/app/modules/home/widgets/vault_insights_widgets.dart';
import 'package:get/get.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';

/// Everything on the home page below its title.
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
  final ValueChanged<String> onQuickAction;
  final ValueChanged<CatMainModel> onQuickAddCategory;
  final VoidCallback onCreateCategory;
  final void Function(bool hasCategories) onCategoriesShown;
  final ScrollController scrollController;
  final TextEditingController searchController;

  const CatMainDashboard({
    required this.searchQuery,
    required this.isGridView,
    required this.isQuickGuideDismissed,
    required this.firstCategoryKey,
    required this.onSearchChanged,
    required this.onToggleView,
    required this.onDismissQuickGuide,
    required this.onStartTour,
    required this.onOpenGuideSheet,
    required this.onQuickAction,
    required this.onQuickAddCategory,
    required this.onCreateCategory,
    required this.onCategoriesShown,
    required this.scrollController,
    required this.searchController,
    Key? key,
  }) : super(key: key);

  void _openCategory(BuildContext context, CatMainModel catMain) {
    detectOnTap();
    openModule(context, AppModule.lockedCategory,
        scope: catMain.catId ?? '',
        name: catMain.catName ?? '',
        onAllowed: () => _showCategory(catMain));
  }

  Future<void> _showCategory(CatMainModel catMain) async {
    controller.countOpened(catMain);
    await Get.toNamed(
      AppRoutes.InformationScreen,
      arguments: {
        'catId': catMain.catId,
        'catName': catMain.catName,
        'imgId': catMain.imgId,
      },
    );
    await controller.reload();
  }

  Future<void> _openTitleRecord(TitleModel record,
      {bool editMode = false}) async {
    detectOnTap();
    controller.countRecordOpened(record);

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
    await controller.reload();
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
    await Get.toNamed(AppRoutes.SettingScreen,
        arguments: SettingFocus.on(settingRowFor(action)));
    controller.refreshVaultInsights();
  }

  void _confirmDeleteCategory(BuildContext context, CatMainModel catMain) {
    detectOnTap();
    HapticFeedback.lightImpact();

    CodeLockAlertDialogbox(
      context,
      titletext: "Delete Category?",
      text:
          "Are you sure you want to delete '${catMain.catName}' and all its stored records?",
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
          await controller.deleteCategory(catIdToDelete);
          if (!context.mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            snackBar(
              context: context,
              msg: "Category Deleted Successfully",
            ),
          );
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
              child:
                  CircularProgressIndicator(color: CodeLockColor.accentVibrant),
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
                          .where((c) => (c.catName ?? '')
                              .toLowerCase()
                              .contains(searchQuery))
                          .toList();

                  int totalItems = controller.titles.length;
                  final summary = controller.insights.value;
                  final matchedRecords = searchQuery.isEmpty
                      ? const <TitleModel>[]
                      : controller.searchTitles(searchQuery);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    onCategoriesShown(filteredList.isNotEmpty);
                  });

                  return LayoutBuilder(
                    builder: (context, viewport) {
                      final horizontalPad =
                          ResponsiveLayout.contentHorizontalPadding(
                        viewport.maxWidth,
                        maxWidth: 1040.0,
                      );
                      final extraCenterPad =
                          math.max(0.0, horizontalPad - 20.0);

                      return CustomScrollView(
                        controller: scrollController,
                        physics: const BouncingScrollPhysics(),
                        slivers: [
                          // Search Bar & Layout Switcher
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(
                                  horizontalPad, 8, horizontalPad, 16),
                              child: HomeSearchBar(
                                  searchController: searchController,
                                  searchQuery: searchQuery,
                                  isGridView: isGridView,
                                  onSearchChanged: onSearchChanged,
                                  onToggleView: onToggleView),
                            ),
                          ),

                          // Security overview and quick actions
                          if (searchQuery.isEmpty) ...[
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: horizontalPad),
                                child: SecurityOverviewCard(
                                  summary: summary,
                                  totalRecords: totalItems,
                                  onTapHelp: onOpenGuideSheet,
                                  onTapScore: () {
                                    if (summary == null) return;
                                    detectOnTap();
                                    VaultCheckupSheet.show(
                                      context,
                                      summary: summary,
                                      onActionTap: (action) =>
                                          _handleChecklistAction(
                                              context, action),
                                    );
                                  },
                                  onTapBackup: () async {
                                    detectOnTap();
                                    await Get.toNamed(AppRoutes.SettingScreen,
                                        arguments: SettingFocus.on(
                                            settingRowFor(
                                                VaultChecklistAction.backup)));
                                    controller.refreshVaultInsights();
                                  },
                                ),
                              ),
                            ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                    horizontalPad, 16, horizontalPad, 18),
                                child:
                                    HomeQuickActions(onAction: onQuickAction),
                              ),
                            ),
                            if (VaultKeyService.usesSharedKey)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                      horizontalPad, 0, horizontalPad, 18),
                                  child: const SharedKeyNote(),
                                ),
                              ),
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.fromLTRB(
                                    horizontalPad, 0, horizontalPad, 18),
                                child: HomeSafetyCard(
                                  onTap: () async {
                                    detectOnTap();
                                    await Get.toNamed(
                                        AppRoutes.SafetyToolsScreen);
                                    await controller.reload();
                                  },
                                ),
                              ),
                            ),
                            if (summary != null &&
                                summary.expiringItems.isNotEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: EdgeInsets.fromLTRB(
                                      horizontalPad, 0, horizontalPad, 18),
                                  child: ExpiryAlertCard(
                                    items: summary.expiringItems,
                                    onTap: () {
                                      detectOnTap();
                                      if (summary.expiringItems.length == 1) {
                                        final item =
                                            summary.expiringItems.first;
                                        _openTitleRecord(
                                          TitleModel(
                                            catId: item.catId,
                                            titleId: item.titleId,
                                            titleName: item.titleName,
                                          ),
                                        );
                                        return;
                                      }
                                      ExpiringRecordsSheet.show(
                                        context,
                                        items: summary.expiringItems,
                                        onSelectItem: (item) =>
                                            _openTitleRecord(
                                          TitleModel(
                                            catId: item.catId,
                                            titleId: item.titleId,
                                            titleName: item.titleName,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                          ],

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
                                      availability: controller
                                          .biometricAvailability.value!,
                                      source: 'home_banner_details',
                                      onEnabled:
                                          controller.refreshVaultInsights,
                                    );
                                    controller.refreshVaultInsights();
                                  },
                                  onEnabled: controller.refreshVaultInsights,
                                  onDismiss: () async {
                                    detectOnTap();
                                    HapticFeedback.selectionClick();
                                    await LocalData
                                        .setIsBiometricBannerDismissed(true);
                                    AnalyticsService.instance.logCustomEvent(
                                      name: 'biometric_banner_dismissed',
                                      parameters: {
                                        'biometric_type': BiometricAvailability
                                            .statisticsType,
                                      },
                                    );
                                    controller.refreshVaultInsights();
                                  },
                                ),
                              ),
                            ),

                          // Starred / Favorites Quick Access Row
                          if (searchQuery.isEmpty &&
                              controller.favorites.isNotEmpty)
                            SliverToBoxAdapter(
                                child: Padding(
                              padding: EdgeInsets.only(
                                  left: horizontalPad,
                                  right: horizontalPad,
                                  bottom: 16),
                              child: RecordShelf(
                                  controller: controller,
                                  title: 'Starred',
                                  icon: Icons.star_rounded,
                                  iconColor: CodeLockColor.accentAmber,
                                  records: controller.favorites,
                                  hasArrow: true,
                                  onOpen: _openTitleRecord),
                            )),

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
                                      categoryNameFor:
                                          controller.categoryNameFor,
                                      onSelectItem: (doc) =>
                                          _openTitleRecord(doc),
                                    );
                                  },
                                ),
                              ),
                            ),

                          // Frequently Used & Quick IDs Row
                          if (searchQuery.isEmpty &&
                              summary != null &&
                              summary.frequentlyUsedTitles.isNotEmpty)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.only(
                                    left: horizontalPad,
                                    right: horizontalPad,
                                    bottom: 16),
                                child: RecordShelf(
                                    controller: controller,
                                    title: 'Most used',
                                    icon: Icons.bolt_rounded,
                                    iconColor: CodeLockColor.accentVibrant,
                                    records: summary.frequentlyUsedTitles,
                                    onOpen: _openTitleRecord),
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
                                  "Matching records (${matchedRecords.length})",
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: CodeLockColor.white,
                                    letterSpacing: 0,
                                  ),
                                ),
                              ),
                            ),
                            SearchResults(
                                controller: controller,
                                matchedRecords: matchedRecords,
                                horizontalPad: horizontalPad,
                                onOpen: _openTitleRecord),
                          ],

                          // One compact native ad, clear of every vault control. It waits
                          // for the guide to finish so it is never shown under a dim layer.
                          if (LocalData.getIsHomeCoachDone || totalItems > 0)
                            SliverToBoxAdapter(
                              // Sections above come and go. Without a key the ad
                              // would be made anew each time.
                              key: const ValueKey('home_ad'),
                              child: Padding(
                                padding:
                                    const EdgeInsets.only(top: 8, bottom: 4),
                                child: CodeLockNativeAd(
                                  screenName: 'home_screen',
                                  layoutType: NativeLayout.compact,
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
                              child: CategoriesHeader(
                                  count: filteredList.length,
                                  onCreateCategory: onCreateCategory),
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
                                  onAddTap: searchQuery.isEmpty
                                      ? onCreateCategory
                                      : null,
                                ),
                              ),
                            )
                          else if (isGridView)
                            // Responsive Bento Grid Layout (2 cols mobile, 3 tablet, 4 desktop web)
                            CategoryGrid(
                                width: viewport.maxWidth,
                                controller: controller,
                                categories: filteredList,
                                firstKey: firstCategoryKey,
                                horizontalPad: horizontalPad,
                                onOpen: (category) =>
                                    _openCategory(context, category),
                                onDelete: (category) =>
                                    _confirmDeleteCategory(context, category))
                          else
                            // List View Layout with Swipe Action
                            CategoryList(
                                controller: controller,
                                categories: filteredList,
                                firstKey: firstCategoryKey,
                                horizontalPad: horizontalPad,
                                onOpen: (category) =>
                                    _openCategory(context, category),
                                onDelete: (category) =>
                                    _confirmDeleteCategory(context, category)),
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
