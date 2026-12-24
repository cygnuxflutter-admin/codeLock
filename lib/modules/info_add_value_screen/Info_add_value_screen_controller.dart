import 'dart:io';
import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:flutter/cupertino.dart';
import 'package:code_lock/models/get_database/get_catmain.dart';
import 'package:code_lock/models/get_database/get_subcat.dart';
import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/services/record_drafter.dart';
import 'package:code_lock/services/record_reader.dart';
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

  /// Text found on a photo, for the user to compare with the form.
  final RxList<TextLine> photoText = <TextLine>[].obs;

  /// Fields the last photo or request filled. Null before the first one.
  final RxnInt filledCount = RxnInt();

  /// A typed password or code has no place in this form.
  final RxBool hasNoFieldForSecret = false.obs;

  RecordPrefill? _prefill;

  /// Fills empty fields only: what the user typed stays.
  void fillFrom(RecordPrefill prefill) {
    if (titleController.text.trim().isEmpty) {
      titleController.text = prefill.title;
    }
    int filled = 0;
    final reader = RecordReader(prefill.lines, secrets: prefill.secrets);
    hasNoFieldForSecret.value =
        reader.secretPlaces(dataIn).length < prefill.secrets.length;
    reader.valuesFor(dataIn).forEach((index, value) {
      final field = dataIn[index];
      if ((field.controller?.text ?? '').trim().isNotEmpty) return;
      (field.controller ??= TextEditingController()).text = value;
      filled++;
    });
    photoText.assignAll(prefill.isPhoto ? prefill.lines : const []);
    filledCount.value = filled;
    // Draws the form again. Its widgets stay, with what the user chose in them.
    status.refresh();
  }

  /// The lock is on screen: the text of a private document must not wait there.
  void _forgetPhotoText() => photoText.clear();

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
    MasterPassword.timesShown.addListener(_forgetPhotoText);
    super.onInit();
  }

  @override
  void onClose() {
    MasterPassword.timesShown.removeListener(_forgetPhotoText);
    super.onClose();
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
