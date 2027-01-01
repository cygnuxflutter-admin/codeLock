import 'dart:io';
import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:flutter/cupertino.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/data/models/get_subcat.dart';
import 'package:code_lock/app/data/models/description_insert.dart';
import 'package:code_lock/app/data/models/title_insert.dart';
import 'package:code_lock/app/data/services/assistant/record_drafter.dart';
import 'package:code_lock/app/data/services/assistant/record_reader.dart';
import 'package:code_lock/app/core/widgets/code_lock_imagepicker.dart';
import 'package:get/get.dart';

enum Status { loading, done, error }

class InfoAddValueScreenController extends GetxController {
  InfoAddValueScreenController({
    AppDataBase? appDataBase,
    dynamic initialArgs,
  })  : _appDataBase = appDataBase ?? AppDataBase(),
        _initialArgs = initialArgs;

  TextEditingController titleController = TextEditingController();

  final AppDataBase _appDataBase;
  final dynamic _initialArgs;

  List<SubCat> subCatTable = [];

  String? catIdData;

  final RxString catName = ''.obs;

  final RxnString catImgId = RxnString();

  RxBool canInsert = RxBool(true);

  List<SubCat> dataIn = <SubCat>[];

  Rx<Status> status = Status.loading.obs;

  /// Picked photos, by the name each field will store.
  final Map<String, File> pickedPhotos = <String, File>{};

  /// Fields that a request to the assistant filled.
  final RxInt filledCount = 0.obs;

  /// Positions of the fields that got a password or code from that request.
  final Set<int> filledSecrets = {};

  /// A typed password or code has no place in this form.
  final RxBool hasNoFieldForSecret = false.obs;

  /// True from the first tap on Save, so a second one cannot store it twice.
  final RxBool isSaving = false.obs;

  /// Stores the photos, the title and every value. False when it failed; then
  /// no record was stored.
  Future<bool> saveRecord() async {
    if (isSaving.value) return false;
    isSaving.value = true;
    try {
      // Photos first, so a record never points at a missing file.
      for (final photo in pickedPhotos.entries) {
        await saveImageToAppDir(await photo.value.readAsBytes(), photo.key);
      }
      final baseMicros = DateTime.now().microsecondsSinceEpoch;
      final title = TitleData(
        catId: catIdData ?? '',
        titleId: 'F_$baseMicros',
        titleName: titleController.text.trim(),
        openedCount: 0,
      );
      await _appDataBase.insertRecord(title.toMap(), [
        for (int i = 0; i < dataIn.length; i++)
          DescriptionData(
            catId: title.catId,
            subId: dataIn[i].subId.toString(),
            subName: dataIn[i].subName.toString(),
            subFieldType: dataIn[i].subFieldType.toString(),
            titleId: title.titleId,
            titleName: title.titleName,
            valueId: 'F_${baseMicros}_$i',
            value: dataIn[i].controller?.text ?? '',
          ).toMap(),
      ]);
      return true;
    } catch (_) {
      isSaving.value = false;
      return false;
    }
  }

  RecordPrefill? _prefill;

  /// Fills empty fields only: what the user typed stays.
  void fillFrom(RecordPrefill prefill) {
    if (titleController.text.trim().isEmpty) {
      titleController.text = prefill.title;
    }
    int filled = 0;
    final reader = RecordReader(prefill.lines, secrets: prefill.secrets);
    final secretPlaces = reader.secretPlaces(dataIn);
    hasNoFieldForSecret.value = secretPlaces.length < prefill.secrets.length;
    reader.valuesFor(dataIn).forEach((index, value) {
      final field = dataIn[index];
      if ((field.controller?.text ?? '').trim().isNotEmpty) return;
      (field.controller ??= TextEditingController()).text = value;
      if (secretPlaces.containsValue(index)) filledSecrets.add(index);
      filled++;
    });
    filledCount.value = filled;
    // Draws the form again. Its widgets stay, with what the user chose in them.
    status.refresh();
  }


  String resolveHeaderTitle({String fallback = 'Add Value'}) {
    final name = catName.value.trim();
    return name.isNotEmpty ? name : fallback;
  }

  void _resolveRouteArguments() {
    final rawArgs = _initialArgs ?? Get.arguments;
    if (rawArgs is Map) {
      catIdData = rawArgs['catId']?.toString();
      final argCatName = rawArgs['catName']?.toString().trim() ?? '';
      if (argCatName.isNotEmpty) {
        catName.value = argCatName;
      }
      final prefill = rawArgs['prefill'];
      if (prefill is RecordPrefill) _prefill = prefill;
      final argImgId = rawArgs['imgId']?.toString().trim() ?? '';
      if (argImgId.isNotEmpty) {
        catImgId.value = argImgId;
      }
    } else if (rawArgs != null) {
      catIdData = rawArgs.toString();
    } else {
      catIdData = null;
    }
  }

  Future<void> _loadCategoryNameFromDb(String categoryId) async {
    try {
      final rows = await _appDataBase.query(Tables.catMain);
      for (final row in rows) {
        final model = CatMainModel.fromMap(row);
        if (model.catId == categoryId) {
          final resolved = model.catName?.trim() ?? '';
          if (catName.value.trim().isEmpty && resolved.isNotEmpty) {
            catName.value = resolved;
          }
          if (catImgId.value == null && (model.imgId?.isNotEmpty ?? false)) {
            catImgId.value = model.imgId;
          }
          break;
        }
      }
    } catch (_) {
      // Keep fallback title if category lookup fails.
    }
  }

  @override
  void onInit() {
    getsubCatData();
    super.onInit();
  }

  void getsubCatData() {
    _resolveRouteArguments();
    _changeStatus(Status.loading);
    _appDataBase.query(Tables.subCat).then((value) async {
      subCatTable = value.map((map) => SubCat.fromMap(map)).toList();
      if ((catName.value.trim().isEmpty || catImgId.value == null) &&
          catIdData != null &&
          catIdData!.isNotEmpty) {
        await _loadCategoryNameFromDb(catIdData!);
      }
      getsubDataContain();
      final prefill = _prefill;
      _prefill = null;
      if (prefill != null) fillFrom(prefill);
      _changeStatus(Status.done);
    }).onError((error, stackTrace) => _changeStatus(Status.error));
  }

  List<SubCat> getsubDataContain() {
    dataIn =
        subCatTable.where((element) => element.catId == catIdData).toList();

    for (SubCat element in dataIn) {
      String defaultText = '';
      if (element.subFieldType == '3') {
        int mandatory = int.tryParse(element.isMandatory?.toString() ?? '2') ?? 2;
        if (mandatory == 0) {
          defaultText = "Yes";
        } else if (mandatory == 1) {
          defaultText = "No";
        }
      }
      element.controller = TextEditingController(text: defaultText);
    }

    return dataIn;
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
      return 'CheckBox'; //TextInputType.text;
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

keyboardObSecure(index) {
  switch (index) {
    case '0':
      return false;
    case '1':
      return false;
    case '2':
      return true;
    case '3':
      return false;
    case '4':
      return false;
    case '5':
      return false;
    case '6':
      return false;
    case '7':
      return false;
    case '8':
      return false;
    case '9':
      return false;
    case '10':
      return false;
    case '11':
      return false;
  }
}
