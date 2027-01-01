import 'package:code_lock/app/core/widgets/code_lock_banner_ad.dart';
import 'package:code_lock/app/core/widgets/assistant_button.dart';
import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/core/utils/extension.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart'
    hide Status;
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/values/code_lock_string.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/ads/ad_placement_policy.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_native_ad.dart';
import 'package:code_lock/app/core/widgets/code_lock_container.dart';
import 'package:code_lock/app/modules/record_list/widgets/code_lock_infocell.dart';
import 'package:code_lock/app/core/widgets/code_lock_toast.dart';
import 'package:code_lock/app/core/widgets/natural_break_scope.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:code_lock/app/core/widgets/code_lock_empty_state.dart';
import 'package:code_lock/app/core/widgets/code_lock_alertdialogbox.dart';

import 'package:get/get.dart';
import 'package:code_lock/app/modules/record_list/information_screen_controller.dart';

class InformationScreen extends StatefulWidget {
  const InformationScreen({Key? key}) : super(key: key);

  @override
  State<InformationScreen> createState() => _InformationScreenState();
}

class _InformationScreenState extends State<InformationScreen>
    with RefreshesAfterAssistant {
  final InformationScreenController controller =
      Get.find<InformationScreenController>();
  final AppDataBase _appDataBase = AppDataBase();
  late final Map<String, dynamic> args;

  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";

  @override
  void initState() {
    super.initState();
    args = (Get.arguments is Map<String, dynamic>)
        ? Get.arguments
        : <String, dynamic>{};
    controller.getTitleData(catId: args['catId']?.toString());
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void onAssistantClosed() =>
      controller.getTitleData(catId: args['catId']?.toString());

  Future<void> _openAddValueScreen() async {
    detectOnTap();
    await Get.toNamed(
      AppRoutes.Infoaddvalue,
      arguments: {
        'catId': args['catId'],
        'catName': args['catName'],
        'imgId': args['imgId'],
      },
    );
    controller.getTitleData(catId: args['catId']?.toString());
  }

  void _showDeleteConfirmationDialog(BuildContext context, TitleModel data) {
    CodeLockAlertDialogbox(
      context,
      titletext: "Delete Record?",
      text: "Are you sure you want to delete '${data.titleName}'?",
      first: allLanguages!.cancel,
      second: allLanguages!.delete,
      NoOnPressed: () {
        detectOnTap();
        Get.back();
      },
      YesOnPressed: () async {
        detectOnTap();
        Get.back();
        String? catIdToDelete = data.titleId;
        if (catIdToDelete != null) {
          await _appDataBase.deleteTitleDatabase(catIdToDelete, Tables.titles);
          await _appDataBase.deleteTitleDatabase(
              catIdToDelete, Tables.descriptions);
          if (Get.isRegistered<HomeScreenController>()) {
            Get.find<HomeScreenController>().getCatMainData();
            Get.find<HomeScreenController>().getTitleData();
          }
          controller.getTitleData(catId: args['catId']?.toString());
          ScaffoldMessenger.of(context).showSnackBar(
            snackBar(
              context: context,
              msg: "Record Deleted Successfully",
            ),
          );
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    String catName = args['catName'] ?? "Category";
    String? imgId = args['imgId'];
    final categorySpec = CategoryVisualSpec.resolve(catName, imgId: imgId);
    final categoryPalette = categorySpec.palette(CodeLockColor.isDark);

    return NaturalBreakScope(
      screenName: 'information_screen',
      child: Scaffold(
        extendBodyBehindAppBar: true,
        appBar: AppBar(
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: Padding(
            padding: const EdgeInsets.only(left: 16.0),
            child: Center(
              child: InkWell(
                onTap: () {
                  detectOnTap();
                  if (Get.isRegistered<HomeScreenController>()) {
                    Get.find<HomeScreenController>().getCatMainData();
                    Get.find<HomeScreenController>().getTitleData();
                  }
                  Navigator.maybePop(context);
                },
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: CodeLockColor.glassBg,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: CodeLockColor.glassBorder,
                      width: 1.2,
                    ),
                  ),
                  child: Icon(
                    Icons.arrow_back_ios_new_rounded,
                    semanticLabel: 'Back',
                    color: CodeLockColor.white,
                    size: 18,
                  ),
                ),
              ),
            ),
          ),
          centerTitle: true,
          title: Text(
            catName,
            style: TextStyle(
              color: CodeLockColor.white,
              fontWeight: FontWeight.w700,
              fontSize: 20,
              letterSpacing: 0.5,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Center(
                child: InkWell(
                  onTap: _openAddValueScreen,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(8),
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
                      semanticLabel: 'Add record',
                      color: CodeLockColor.accentVibrant,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Center(
                child: InkWell(
                  onTap: () async {
                    detectOnTap();
                    await Get.toNamed(AppRoutes.EditFieldScreen, arguments: {
                      'catId': args['catId'],
                    });
                    controller.getTitleData(catId: args['catId']?.toString());
                  },
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: CodeLockColor.glassBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: CodeLockColor.glassBorder,
                        width: 1.2,
                      ),
                    ),
                    child: Icon(
                      Icons.edit_outlined,
                      semanticLabel: 'Edit category',
                      color: CodeLockColor.white,
                      size: 20,
                    ),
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
            child: Obx(
              () {
                switch (controller.status.value) {
                  case Status.loading:
                    return Center(
                      child: CircularProgressIndicator(
                        color: CodeLockColor.accentVibrant,
                      ),
                    );

                  case Status.error:
                    return Center(
                      child: Text(
                        CodeLockString.error,
                        style:
                            TextStyle(fontSize: 24, color: CodeLockColor.white),
                      ),
                    );

                  case Status.done:
                    List<TitleModel> allData = controller.dataIn;
                    List<TitleModel> filtered = _searchQuery.isEmpty
                        ? allData
                        : allData
                            .where((t) => (t.titleName ?? '')
                                .toLowerCase()
                                .contains(_searchQuery))
                            .toList();

                    if (allData.isEmpty) {
                      return Column(
                        children: [
                          Expanded(
                            child: Center(
                              child: SingleChildScrollView(
                                physics: const BouncingScrollPhysics(),
                                padding: const EdgeInsets.symmetric(vertical: 24),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 520),
                                  child: CodeLockEmptyState(
                                    categoryName: catName,
                                    imgId: imgId,
                                    onAddTap: _openAddValueScreen,
                                    secondaryHint:
                                        "Need extra fields like PIN, Notes, or Photo?",
                                    secondaryLabel: "Customize Category Fields",
                                    onSecondaryTap: () async {
                                      detectOnTap();
                                      await Get.toNamed(AppRoutes.EditFieldScreen,
                                          arguments: {'catId': args['catId']});
                                      controller.getTitleData(
                                          catId: args['catId']?.toString());
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                          // A list with records has its own ads.
                          const CodeLockBannerAd(
                              screenName: 'empty_category_screen'),
                        ],
                      );
                    }

                    return LayoutBuilder(
                      builder: (context, viewport) {
                        final horizontalPad =
                            ResponsiveLayout.contentHorizontalPadding(
                          viewport.maxWidth,
                          maxWidth: 760.0,
                        );

                        return CustomScrollView(
                          physics: const BouncingScrollPhysics(),
                          slivers: [
                            // Category Hero Header Card (category-matched card UI)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.only(
                                    left: horizontalPad,
                                    right: horizontalPad,
                                    top: 12,
                                    bottom: 16),
                                child: CategoryHeroCard(
                                  categoryLabel: catName,
                                  imgId: imgId,
                                  fallbackImage: imgId != null
                                      ? AssetImage(listOfIcon(imgId))
                                      : null,
                                  eyebrow: categorySpec.typeLabel,
                                  title: catName,
                                  subtitle:
                                      "${allData.length} ${allData.length == 1 ? 'record' : 'records'} stored securely",
                                ),
                              ),
                            ),

                            // Search Bar in Category
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.symmetric(
                                    horizontal: horizontalPad),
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
                                    controller: _searchController,
                                    onChanged: (val) {
                                      setState(() {
                                        _searchQuery = val.trim().toLowerCase();
                                      });
                                    },
                                    style: TextStyle(
                                        color: CodeLockColor.white,
                                        fontSize: 15),
                                    decoration: InputDecoration(
                                      hintText: "Search in $catName...",
                                      hintStyle: TextStyle(
                                        color: CodeLockColor.white
                                            .withOpacity(0.4),
                                        fontSize: 14,
                                      ),
                                      prefixIcon: Icon(
                                        Icons.search_rounded,
                                        color: CodeLockColor.white
                                            .withOpacity(0.5),
                                        size: 20,
                                      ),
                                      suffixIcon: _searchQuery.isNotEmpty
                                          ? IconButton(
                                              icon: Icon(
                                                Icons.clear_rounded,
                                                size: 18,
                                                color: CodeLockColor.white
                                                    .withOpacity(0.6),
                                              ),
                                              onPressed: () {
                                                _searchController.clear();
                                                setState(() {
                                                  _searchQuery = "";
                                                });
                                              },
                                            )
                                          : null,
                                      border: InputBorder.none,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              vertical: 12),
                                    ),
                                  ),
                                ),
                              ),
                            ),

                            // Section Title & Add Record Button
                            SliverToBoxAdapter(
                              child: Padding(
                                padding: EdgeInsets.only(
                                    left: horizontalPad,
                                    right: horizontalPad,
                                    top: 14,
                                    bottom: 8),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Flexible(
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              "Records",
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(
                                                fontSize: 16,
                                                fontWeight: FontWeight.w700,
                                                color: CodeLockColor.white
                                                    .withOpacity(0.55),
                                                letterSpacing: 0,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: CodeLockColor.glassBg,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                color:
                                                    CodeLockColor.glassBorder,
                                                width: 1,
                                              ),
                                            ),
                                            child: Text(
                                              "${filtered.length}",
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: categoryPalette.pillFg,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: InkWell(
                                          onTap: _openAddValueScreen,
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14, vertical: 9),
                                            decoration: BoxDecoration(
                                              color: CodeLockColor
                                                  .accentGradientEnd,
                                              borderRadius:
                                                  BorderRadius.circular(10),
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
                                                  "Add Record",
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
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),

                            // List of Records
                            if (filtered.isEmpty)
                              SliverToBoxAdapter(
                                child: Padding(
                                  padding: const EdgeInsets.only(top: 40),
                                  child: Center(
                                    child: Text(
                                      "No records found matching '$_searchQuery'",
                                      style: TextStyle(
                                        color: CodeLockColor.white
                                            .withOpacity(0.6),
                                        fontSize: 15,
                                      ),
                                    ),
                                  ),
                                ),
                              )
                            else
                              SliverPadding(
                                padding: const EdgeInsets.only(bottom: 24),
                                sliver: SliverList(
                                  delegate: SliverChildBuilderDelegate(
                                    (context, index) {
                                      TitleModel data = filtered[index];
                                      return Column(
                                        children: [
                                          Padding(
                                              padding: EdgeInsets.symmetric(
                                                  horizontal: horizontalPad,
                                                  vertical: 6),
                                              child: Semantics(
                                                container: true,
                                                child: GestureDetector(
                                                  onTap: () async {
                                                    detectOnTap();

                                                    final updateCount =
                                                        TitleModel(
                                                      catId: data.catId,
                                                      titleId: data.titleId,
                                                      titleName: data.titleName,
                                                      openedCount: (int.parse(
                                                                  data.openedCount ??
                                                                      '0') +
                                                              1)
                                                          .toString(),
                                                    );

                                                    _appDataBase
                                                        .updateTitleCount(
                                                            updateCount.toMap(),
                                                            Tables.titles,
                                                            data.titleId
                                                                .toString());

                                                    await Get.toNamed(
                                                      AppRoutes
                                                          .DescriptionScreen,
                                                      arguments: {
                                                        'titleId': data.titleId,
                                                        'titleName':
                                                            data.titleName,
                                                        'catName': catName,
                                                        'imgId': imgId,
                                                        'isEditMode': false
                                                      },
                                                    );
                                                    controller.getTitleData(
                                                        catId: args['catId']
                                                            ?.toString());
                                                  },
                                                  child: InfoCell(
                                                    TitleName: data.titleName
                                                        .toString(),
                                                    categoryName: catName,
                                                    imgId: imgId,
                                                    isFavorite: LocalData
                                                        .isTitleFavorite(
                                                            data.titleId),
                                                    onToggleFavorite: () async {
                                                      detectOnTap();
                                                      await LocalData
                                                          .toggleFavoriteTitle(
                                                              data.titleId);
                                                      setState(() {});
                                                    },
                                                    onEdit: () async {
                                                      detectOnTap();
                                                      await Get.toNamed(
                                                        AppRoutes
                                                            .DescriptionScreen,
                                                        arguments: {
                                                          'titleId':
                                                              data.titleId,
                                                          'titleName':
                                                              data.titleName,
                                                          'catName': catName,
                                                          'imgId': imgId,
                                                          'isEditMode': true
                                                        },
                                                      );
                                                      controller.getTitleData(
                                                          catId: args['catId']
                                                              ?.toString());
                                                    },
                                                    onDelete: () {
                                                      detectOnTap();
                                                      _showDeleteConfirmationDialog(
                                                          context, data);
                                                    },
                                                  ),
                                                ),
                                              )),
                                          if (AdPlacementPolicy
                                              .showsListAdAfter(
                                            index,
                                            filtered.length,
                                            first: RemoteConfigService
                                                .instance.nativeFirstAfter,
                                            interval: RemoteConfigService
                                                .instance
                                                .getScreenNativeInterval(
                                                    'information_screen'),
                                          ))
                                            CodeLockNativeAd(
                                              screenName: 'information_screen',
                                              slot: index,
                                              layoutType: NativeLayout.compact,
                                              // Clear of the record above, so a tap meant for it
// cannot land on the ad.
                                              margin: EdgeInsets.fromLTRB(
                                                  horizontalPad,
                                                  24,
                                                  horizontalPad,
                                                  16),
                                            ),
                                        ],
                                      );
                                    },
                                    childCount: filtered.length,
                                  ),
                                ),
                              ),
                          ],
                        );
                      },
                    );
                  default:
                    return const SizedBox();
                }
              },
            ),
          ),
        ),
      ),
    );
  }
}
