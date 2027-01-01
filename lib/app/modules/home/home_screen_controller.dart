import 'package:code_lock/app/data/services/vault/opening_count.dart';
import 'dart:async';
import 'dart:io';
import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/core/values/code_lock_image.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/data/models/get_subcat.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/models/cat_main_insert.dart';
import 'package:code_lock/app/data/models/sub_cat_insert.dart';
import 'package:code_lock/app/data/models/languages.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/security/biometric_service.dart';
import 'package:code_lock/app/data/services/vault/shortcut_service.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';

enum Status { loading, done, error }

class HomeScreenController extends GetxController {
  HomeScreenController({AppDataBase? appDataBase})
      : _appDataBase = appDataBase ?? AppDataBase();

  Languages? languages;

  final SingletonTimer time = SingletonTimer();

  final AppDataBase _appDataBase;

  List<CatMainModel> catMainTable = [];

  List<TitleModel> titles = [];

  List<DescriptionModel> descriptions = [];

  List<TitleModel> dataIn = <TitleModel>[];

  final Rxn<VaultInsightsSummary> insights = Rxn<VaultInsightsSummary>();

  final Rxn<BiometricAvailability> biometricAvailability =
      Rxn<BiometricAvailability>();
  final RxBool isBiometricEnabled = LocalData.getIsBiometric.obs;
  final RxBool isBiometricBannerDismissed =
      LocalData.getIsBiometricBannerDismissed.obs;
  final RxBool isBiometricSuggestionDismissed =
      LocalData.getIsBiometricSuggestionDismissed.obs;

  bool get shouldShowBiometricBadge =>
      !isBiometricEnabled.value &&
      (biometricAvailability.value?.isAvailable ?? false) &&
      !isBiometricSuggestionDismissed.value;

  bool get shouldShowBiometricBanner =>
      shouldShowBiometricBadge && !isBiometricBannerDismissed.value;

  StreamController<List<CatMainModel>> catMainTableStreamController =
      StreamController<List<CatMainModel>>.broadcast();

  Rx<Status> status = Status.loading.obs;
  bool hasLoadedCategories = false;

  /// Opens the Add sheet. Set while Home exists.
  void Function()? openAdd;

  @override
  void onInit() {
    super.onInit();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    unawaited(createFolder());
    unawaited(refreshBiometricState());
    await getTitleData();
    await getCatMainData();
    if (status.value != Status.error) {
      _changeStatus(Status.done);
    }
  }

  Future<void> createFolder() async {
    try {
      Directory appDir = await getApplicationDocumentsDirectory();
      String folderPath = '${appDir.path}/app_data';
      await Directory(folderPath).create(recursive: true);
    } catch (_) {}
  }

  Future<void> reload() async {
    await getCatMainData();
    await getTitleData();
  }

  /// The starred records.
  List<TitleModel> get favorites =>
      titles.where((t) => LocalData.isTitleFavorite(t.titleId)).toList();

  void countOpened(CatMainModel category) =>
      OpeningCount.category(_appDataBase, category);

  void countRecordOpened(TitleModel record) =>
      OpeningCount.record(_appDataBase, record);

  /// Deletes a category with its fields and records.
  Future<void> deleteCategory(String catId) async {
    for (final table in const [
      Tables.catMain, Tables.subCat, Tables.titles, Tables.descriptions, //
    ]) {
      await _appDataBase.deleteDatabase(catId, table);
    }
    await reload();
  }

  int _retryCatCount = 0;
  Future<void> getCatMainData() async {
    await _appDataBase.query(Tables.catMain).then((value) {
      catMainTable = value.map((map) => CatMainModel.fromMap(map)).toList();
      catMainTable.sort((a, b) {
        int aCount = int.tryParse(a.openedCount ?? '0') ?? 0;
        int bCount = int.tryParse(b.openedCount ?? '0') ?? 0;
        return bCount.compareTo(aCount);
      });
      hasLoadedCategories = true;
      catMainTableStreamController.add(catMainTable);
      _changeStatus(Status.done); // Recover from error state
      _retryCatCount = 0;
    }).catchError((error, stackTrace) {
      if (_retryCatCount < 2) {
        _retryCatCount++;
        Future.delayed(
            const Duration(milliseconds: 300), () => getCatMainData());
      } else {
        _changeStatus(Status.error);
        _retryCatCount = 0;
      }
    });
  }

  int _retryTitleCount = 0;
  Future<void> getTitleData() async {
    await _appDataBase.query(Tables.titles).then((value) async {
      titles = value.map((map) => TitleModel.fromMap(map)).toList();
      await getDescriptionData();
      refreshVaultInsights();
      catMainTableStreamController.add(catMainTable);
      _changeStatus(Status.done); // Recover from error state
      _retryTitleCount = 0;
    }).catchError((error, stackTrace) {
      if (_retryTitleCount < 2) {
        _retryTitleCount++;
        Future.delayed(const Duration(milliseconds: 300), () => getTitleData());
      } else {
        _changeStatus(Status.error);
        _retryTitleCount = 0;
      }
    });
  }

  Future<void> getDescriptionData() async {
    try {
      final rows = await _appDataBase.query(Tables.descriptions);
      descriptions = rows.map((map) => DescriptionModel.fromMap(map)).toList();
    } catch (_) {
      descriptions = [];
    }
  }

  Future<void> refreshBiometricState() async {
    isBiometricEnabled.value = LocalData.getIsBiometric;
    isBiometricBannerDismissed.value = LocalData.getIsBiometricBannerDismissed;
    isBiometricSuggestionDismissed.value =
        LocalData.getIsBiometricSuggestionDismissed;
    final availability =
        await BiometricService.instance.checkBiometricAvailability();
    biometricAvailability.value = availability;
  }

  void refreshVaultInsights() {
    isBiometricEnabled.value = LocalData.getIsBiometric;
    isBiometricBannerDismissed.value = LocalData.getIsBiometricBannerDismissed;
    isBiometricSuggestionDismissed.value =
        LocalData.getIsBiometricSuggestionDismissed;
    final built = VaultInsightsService.buildSummary(
      titles: titles,
      descriptions: descriptions,
    );
    insights.value = built;
    unawaited(
      ShortcutService.instance.updateWidgetStats(
        totalRecords: titles.length,
        healthScore: built.healthScore,
        totpCount: built.totpItems.length,
      ),
    );
    unawaited(refreshBiometricState());
  }

  List<TitleModel> searchTitles(String query) {
    final normalized = query.trim().toLowerCase();
    if (normalized.isEmpty) return const [];
    final matches = titles.where((t) {
      final titleMatch = (t.titleName ?? '').toLowerCase().contains(normalized);
      final catMatch =
          categoryNameFor(t.catId).toLowerCase().contains(normalized);
      return titleMatch || catMatch;
    }).toList();
    matches.sort((a, b) {
      final aStarts = (a.titleName ?? '').toLowerCase().startsWith(normalized);
      final bStarts = (b.titleName ?? '').toLowerCase().startsWith(normalized);
      if (aStarts != bStarts) return aStarts ? -1 : 1;
      final ca = int.tryParse(a.openedCount ?? '0') ?? 0;
      final cb = int.tryParse(b.openedCount ?? '0') ?? 0;
      return cb.compareTo(ca);
    });
    return matches;
  }

  String categoryNameFor(String? catId) {
    if (catId == null) return 'Category';
    for (final cat in catMainTable) {
      if (cat.catId == catId) return cat.catName ?? 'Category';
    }
    return 'Category';
  }

  String? categoryImgIdFor(String? catId) {
    if (catId == null) return null;
    for (final cat in catMainTable) {
      if (cat.catId == catId) return cat.imgId;
    }
    return null;
  }

  /// A category with every field [preset] promises: a fitting one, the one with
  /// the template's own name after its missing fields were added, or a new one.
  ///
  /// [needsFields] is false for records that bring their own fields. Then any
  /// matching category will do.
  Future<String?> ensureCategoryForTemplate(
    QuickTemplatePreset preset, {
    bool needsFields = true,
  }) async {
    final fields = [
      for (final row in await _appDataBase.query(Tables.subCat))
        SubCat.fromMap(row),
    ];
    List<QuickTemplateField> missingIn(CatMainModel category) =>
        VaultInsightsService.missingFields(preset,
            fields.where((field) => field.catId == category.catId).toList());

    final match =
        VaultInsightsService.findMatchingCategory(preset, catMainTable);
    if (match?.catId != null && (!needsFields || missingIn(match!).isEmpty)) {
      return match!.catId;
    }

    CatMainModel? own;
    for (final category in catMainTable) {
      if (category.catId != null &&
          (category.catName ?? '').trim().toLowerCase() ==
              preset.categoryName.toLowerCase()) {
        own = category;
        break;
      }
    }

    final baseMicros = DateTime.now().microsecondsSinceEpoch;
    final catId = own?.catId ?? 'F_$baseMicros';
    if (own == null) {
      final catData = CatMainData(
        catId: catId,
        catName: preset.categoryName,
        catImg: preset.imgId,
        openedCount: 0,
      );
      await _appDataBase.insert(catData.toMap(), Tables.catMain);
    }

    final missing = own == null ? preset.fields : missingIn(own);
    for (int i = 0; i < missing.length; i++) {
      final f = missing[i];
      final subData = SubCategoryData(
        catId: catId,
        subId: 'F_${baseMicros}_$i',
        subFieldType: f.fieldType,
        subName: f.name,
        isMandatory: 0,
      );
      await _appDataBase.insert(subData.toMap(), Tables.subCat);
    }

    await getCatMainData();
    return catId;
  }

  List<TitleModel> getTitleDataContain(String catIdData) {
    dataIn = titles.where((title) => title.catId == catIdData).toList();
    return dataIn;
  }

  void _changeStatus(Status value) {
    status.value = value;
  }
}

listOfIcon(iconList) {
  switch (iconList) {
    case 'i1':
      return CodeLockImages.bank;
    case 'i2':
      return CodeLockImages.car;
    case 'i3':
      return CodeLockImages.insurance;
    case 'i4':
      return CodeLockImages.computer;
    case 'i5':
      return CodeLockImages.credit_cards;
    case 'i6':
      return CodeLockImages.logins;
    case 'i7':
      return CodeLockImages.logins;
    case 'i8':
      return CodeLockImages.Email_acc;
    case 'i9':
      return CodeLockImages.license;
    default:
      return CodeLockImages.bank;
  }
}
