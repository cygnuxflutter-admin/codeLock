import 'dart:io';

import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart'
    hide Status;
import 'package:code_lock/app/modules/record_list/information_screen_controller.dart'
    hide Status;
import 'package:code_lock/app/data/models/get_subcat.dart';
import 'package:code_lock/app/data/services/assistant/record_drafter.dart';
import 'package:code_lock/app/data/services/assistant/record_reader.dart';
import 'package:code_lock/app/core/widgets/assistant_button.dart';
import 'package:code_lock/app/core/widgets/code_lock_imagepicker.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';

enum Status { loading, done, error }

class DescriptionScreenController extends GetxController {
  DescriptionScreenController({
    AppDataBase? appDataBase,
    Map<String, dynamic>? initialArgs,
  })  : _appDataBase = appDataBase ?? AppDataBase(),
        _initialArgs = initialArgs;

  final AppDataBase _appDataBase;
  final Map<String, dynamic>? _initialArgs;

  Map<String, dynamic> args = <String, dynamic>{};

  TextEditingController valueEdit = TextEditingController();

  TextEditingController titleEdit = TextEditingController();

  RxBool enable = RxBool(false);

  RxString currentTitle = ''.obs;

  RxString catName = ''.obs;

  RxnString catImgId = RxnString();

  String? catIdData;

  RxInt formVersion = 0.obs;

  /// Label used to resolve the category-specific card UI theme.
  String get resolvedCategoryLabel {
    final name = catName.value.trim();
    if (name.isNotEmpty) return name;
    final cid = catIdData?.trim() ?? '';
    if (cid.isNotEmpty) return cid;
    return currentTitle.value;
  }

  RxBool isSaving = false.obs;

  bool startedInEditMode = false;

  List<DescriptionModel> description = [];

  List<TitleModel> titles = [];

  List<TitleModel> titleDataIn = <TitleModel>[];

  String? titleIdData;

  List<DescriptionModel> dataIn = <DescriptionModel>[];

  Rx<Status> status = Status.loading.obs;

  /// Photos picked but not saved yet, by the name each field will store.
  final Map<String, File> pickedPhotos = <String, File>{};

  String _snapshotTitle = '';
  final Map<String, String> _snapshotValues = <String, String>{};

  @override
  void onInit() {
    super.onInit();
    final rawArgs = _initialArgs ?? Get.arguments;
    args = rawArgs is Map
        ? Map<String, dynamic>.from(rawArgs)
        : <String, dynamic>{};
    final initialTitle = args['titleName']?.toString() ?? '';
    currentTitle.value = initialTitle;
    titleEdit = TextEditingController(text: initialTitle);
    catName.value = args['catName']?.toString().trim() ?? '';
    final argImgId = args['imgId']?.toString().trim();
    if (argImgId != null && argImgId.isNotEmpty) {
      catImgId.value = argImgId;
    }
    catIdData = args['catId']?.toString();
    startedInEditMode = args['isEditMode'] == true;
    enable.value = startedInEditMode;
    loadRecordData();
    AssistantButton.closed.addListener(refreshAfterAssistant);
  }

  @override
  void onClose() {
    AssistantButton.closed.removeListener(refreshAfterAssistant);
    super.onClose();
  }

  /// The record was deleted while this screen was open.
  bool isGone = false;

  /// The assistant can have changed this record. Takes over the new values, but
  /// keeps every field the user has typed in and not saved.
  Future<void> refreshAfterAssistant() async {
    if (status.value != Status.done || isSaving.value) return;
    try {
      final results = await Future.wait([
        _appDataBase.query(Tables.titles),
        _appDataBase.query(Tables.descriptions),
      ]);
      if (isClosed) return;
      titles = [for (final row in results[0]) TitleModel.fromMap(row)];
      if (getTitleDataContain().isEmpty) {
        isGone = true;
        _changeStatus(Status.error);
        return;
      }
      final title = titleDataIn.first.titleName ?? '';
      if (titleEdit.text == _snapshotTitle) titleEdit.text = title;
      _snapshotTitle = title;
      currentTitle.value = title;
      args['titleName'] = title;

      final saved = {
        for (final row in results[1].map((row) => DescriptionModel.fromMap(row)))
          if (row.titleId == titleIdData && row.valueId != null)
            row.valueId!: row.value?.text ?? '',
      };
      for (int i = 0; i < dataIn.length; i++) {
        final value = saved[dataIn[i].valueId];
        if (value == null) continue;
        final key = _snapshotKey(dataIn[i], i);
        final field = dataIn[i].value ??= TextEditingController();
        if (field.text == (_snapshotValues[key] ?? '')) field.text = value;
        _snapshotValues[key] = value;
      }
      formVersion.value++;
    } catch (_) {
      // The screen keeps what it had.
    }
  }

  Future<void> _resolveCategoryMetadata() async {
    if (catIdData == null || catIdData!.isEmpty) {
      if (titleDataIn.isNotEmpty && (titleDataIn.first.catId?.isNotEmpty ?? false)) {
        catIdData = titleDataIn.first.catId;
      } else if (dataIn.isNotEmpty && (dataIn.first.catId?.isNotEmpty ?? false)) {
        catIdData = dataIn.first.catId;
      }
    }
    if (catIdData == null || catIdData!.isEmpty) return;
    if (catName.value.isNotEmpty && catImgId.value != null) return;

    if (Get.isRegistered<HomeScreenController>()) {
      for (final cat in Get.find<HomeScreenController>().catMainTable) {
        if (cat.catId == catIdData) {
          if (catName.value.isEmpty) catName.value = cat.catName ?? '';
          catImgId.value ??= cat.imgId;
          return;
        }
      }
    }

    try {
      final rows = await _appDataBase.query(Tables.catMain);
      for (final row in rows) {
        final model = CatMainModel.fromMap(row);
        if (model.catId == catIdData) {
          if (catName.value.isEmpty) catName.value = model.catName ?? '';
          catImgId.value ??= model.imgId;
          break;
        }
      }
    } catch (_) {
      // Safe fallback when fake DBs in tests do not seed CAT_MAIN.
    }
  }

  /// Loads both title metadata and field descriptions together before marking
  /// the screen ready so edits can update both tables reliably.
  Future<void> loadRecordData() async {
    titleIdData = args['titleId']?.toString();
    _changeStatus(Status.loading);
    try {
      final results = await Future.wait([
        _appDataBase.query(Tables.titles),
        _appDataBase.query(Tables.descriptions),
      ]);
      titles = List<Map<String, dynamic>>.from(results[0])
          .map((map) => TitleModel.fromMap(map))
          .toList();
      getTitleDataContain();

      description = List<Map<String, dynamic>>.from(results[1])
          .map((map) => DescriptionModel.fromMap(map))
          .toList();
      getDescriptionDataContain();

      if (titleEdit.text.isEmpty && titleDataIn.isNotEmpty) {
        final loadedTitle = titleDataIn.first.titleName ?? '';
        titleEdit.text = loadedTitle;
        currentTitle.value = loadedTitle;
      }
      await _resolveCategoryMetadata();
      captureSnapshot();
      final prefill = args['prefill'];
      if (prefill is RecordPrefill) {
        args.remove('prefill');
        _fillFrom(prefill);
      }
      _changeStatus(Status.done);
    } catch (_) {
      _changeStatus(Status.error);
    }
  }

  /// What a request to the assistant changed in this form.
  final RxInt filledCount = 0.obs;
  final RxBool hasNoFieldForSecret = false.obs;
  final Set<DescriptionModel> filledSecrets = {};

  /// Puts new values in the form. Nothing is saved until the user taps Save.
  void _fillFrom(RecordPrefill prefill) {
    final fields = [
      for (final item in dataIn)
        SubCat(subName: item.subName, subFieldType: item.subFieldType),
    ];
    final reader = RecordReader(prefill.lines,
        secrets: prefill.secrets, isChange: true, typedName: prefill.title);
    final secretPlaces = reader.secretPlaces(fields);
    final values = reader.valuesFor(fields);
    values.forEach((index, value) {
      (dataIn[index].value ??= TextEditingController()).text = value;
      if (secretPlaces.containsValue(index)) filledSecrets.add(dataIn[index]);
    });
    hasNoFieldForSecret.value = secretPlaces.length < prefill.secrets.length;
    filledCount.value = values.length;
  }

  void _forgetFilled() {
    filledCount.value = 0;
    hasNoFieldForSecret.value = false;
    filledSecrets.clear();
  }

  void getTitleData() {
    titleIdData = args['titleId']?.toString();
    _appDataBase.query(Tables.titles).then((value) {
      titles = value.map((map) => TitleModel.fromMap(map)).toList();
      getTitleDataContain();
    }).onError((error, stackTrace) => _changeStatus(Status.error));
  }

  List<TitleModel> getTitleDataContain() {
    titleDataIn =
        titles.where((title) => title.titleId == titleIdData).toList();
    return titleDataIn;
  }

  void getDescriptionData() {
    titleIdData = args['titleId']?.toString();
    _appDataBase.query(Tables.descriptions).then((value) async {
      description = List<Map<String, dynamic>>.from(value)
          .map((map) => DescriptionModel.fromMap(map))
          .toList();
      getDescriptionDataContain();
      captureSnapshot();
      _changeStatus(Status.done);
    }).onError((error, stackTrace) => _changeStatus(Status.error));
  }

  List<DescriptionModel> getDescriptionDataContain() {
    dataIn =
        description.where((element) => element.titleId == titleIdData).toList();
    return dataIn;
  }

  String _snapshotKey(DescriptionModel item, int index) =>
      item.valueId ?? '${item.subId ?? ''}_$index';

  /// Captures current field values so canceling Edit Mode restores them cleanly.
  void captureSnapshot() {
    _snapshotTitle = titleEdit.text;
    _snapshotValues.clear();
    for (int i = 0; i < dataIn.length; i++) {
      _snapshotValues[_snapshotKey(dataIn[i], i)] = dataIn[i].value?.text ?? '';
    }
  }

  /// Switches the screen from Read-Only View into Edit Mode.
  void enterEditMode() {
    captureSnapshot();
    enable.value = true;
  }

  void pickPhoto(DescriptionModel field, String name, File file) {
    pickedPhotos.remove(field.value?.text);
    pickedPhotos[name] = file;
    field.value = TextEditingController(text: name);
  }

  /// Photo names that were saved before this edit and no field uses now.
  List<String> _replacedPhotos() {
    final names = <String>[];
    for (int i = 0; i < dataIn.length; i++) {
      if (dataIn[i].subFieldType?.toString() != '5') continue;
      final before = _snapshotValues[_snapshotKey(dataIn[i], i)] ?? '';
      if (before.isEmpty || before == 'null') continue;
      if (dataIn.every((item) => item.value?.text != before)) names.add(before);
    }
    return names;
  }

  /// Reverts unsaved changes and exits Edit Mode back to Read-Only View.
  void cancelEditMode() {
    titleEdit.text = _snapshotTitle;
    for (int i = 0; i < dataIn.length; i++) {
      final restored = _snapshotValues[_snapshotKey(dataIn[i], i)] ?? '';
      final fieldController = dataIn[i].value;
      if (fieldController != null) {
        fieldController.text = restored;
      } else {
        dataIn[i].value = TextEditingController(text: restored);
      }
    }
    pickedPhotos.clear();
    _forgetFilled();
    enable.value = false;
    formVersion.value++;
  }

  /// Persists updated title, field values, and optional picked image to storage.
  Future<bool> saveEdits() async {
    if (isSaving.value) return false;
    isSaving.value = true;
    try {
      final String titleId =
          args['titleId']?.toString() ?? titleIdData ?? '';

      // New photos are written first and old ones deleted last, so a failed
      // save never leaves a record without its photo.
      for (final photo in pickedPhotos.entries) {
        await saveImageToAppDir(await photo.value.readAsBytes(), photo.key);
      }
      final replacedPhotos = _replacedPhotos();

      final descriptions = <Map<String, dynamic>>[];
      for (final item in dataIn) {
        final updatedDescription = DescriptionModel(
          catId: item.catId.toString(),
          subId: item.subId.toString(),
          subName: item.subName,
          subFieldType: item.subFieldType,
          titleId: titleId,
          titleName: titleEdit.text,
          valueId: item.valueId,
          value: item.value,
        );
        descriptions.add(updatedDescription.toMap());
      }

      // Together, so a failed save leaves every old value in place.
      await _appDataBase.updateRecord(
        titleId,
        titleDataIn.isEmpty
            ? null
            : TitleModel(
                catId: titleDataIn.first.catId,
                titleId: titleId,
                titleName: titleEdit.text,
                openedCount: titleDataIn.first.openedCount,
              ).toMap(),
        descriptions,
      );

      currentTitle.value = titleEdit.text;
      args['titleName'] = titleEdit.text;
      pickedPhotos.clear();
      _forgetFilled();
      captureSnapshot();
      for (final name in replacedPhotos) {
        try {
          await deleteImageFromAppDir(name);
        } catch (_) {}
      }

      if (Get.isRegistered<HomeScreenController>()) {
        await Get.find<HomeScreenController>().getCatMainData();
        await Get.find<HomeScreenController>().getTitleData();
      }
      if (Get.isRegistered<InformationScreenController>()) {
        final infoController = Get.find<InformationScreenController>();
        infoController.getTitleData(catId: infoController.catIdData);
      }
      return true;
    } catch (_) {
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  _changeStatus(Status value) => status(value);
}

keyboardType(index) {
  switch (index) {
    case '0':
      return TextInputType.number;
    case '1':
      return TextInputType.text;
    case '2':
      return 'Password';
    case '3':
      return 'CheckBox';
    case '4':
      return TextInputType.phone;
    case '5':
      return 'ImagePicker';
    case '6':
      return 'DatePicker';
    case '7':
      return 'TimePicker';
    case '8':
      return TextInputType.emailAddress;
    case '9':
      return TextInputType.url;
    case '10':
      return TextInputType.multiline;
    case '11':
      return 'TOTP';
  }
}