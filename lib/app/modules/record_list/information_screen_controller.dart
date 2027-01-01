import 'package:code_lock/app/data/services/vault/opening_count.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart'
    hide Status;
import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:get/get.dart';

enum Status { loading, done, error }

class InformationScreenController extends GetxController {
  InformationScreenController({AppDataBase? appDataBase})
      : _appDataBase = appDataBase ?? AppDataBase();

  final AppDataBase _appDataBase;

  List<TitleModel> titles = [];

  List<TitleModel> dataIn = <TitleModel>[];

  String? catIdData;

  Rx<Status> status = Status.loading.obs;

  @override
  void onInit() {
    getTitleData();
    super.onInit();
  }

  int _retryCount = 0;
  void getTitleData({String? catId}) {
    final shown = catIdData;
    if (catId != null) {
      catIdData = catId;
    } else if (Get.arguments is Map && Get.arguments['catId'] != null) {
      catIdData = Get.arguments['catId']?.toString();
    } else if (Get.arguments is String) {
      catIdData = Get.arguments;
    }

    // A list on screen stays there while it is read again. Otherwise it would
    // jump to the top and ask for a new ad after every record.
    if (status.value != Status.done || catIdData != shown) {
      _changeStatus(Status.loading);
    }
    _appDataBase.query(Tables.titles).then((value) {
      titles = value.map((map) => TitleModel.fromMap(map)).toList();
      getTitleDataContain();
      status.value == Status.done
          ? status.refresh()
          : _changeStatus(Status.done);
      _retryCount = 0;
    }).catchError((error, stackTrace) {
      if (_retryCount < 2) {
        _retryCount++;
        Future.delayed(const Duration(milliseconds: 300),
            () => getTitleData(catId: catId));
      } else {
        print("Error in Information getTitleData: $error");
        _changeStatus(Status.error);
        _retryCount = 0;
      }
    });
  }

  void countOpened(TitleModel record) =>
      OpeningCount.record(_appDataBase, record);

  /// Deletes a record with its values.
  Future<void> deleteRecord(String titleId) async {
    await _appDataBase.deleteTitleDatabase(titleId, Tables.titles);
    await _appDataBase.deleteTitleDatabase(titleId, Tables.descriptions);
    if (Get.isRegistered<HomeScreenController>()) {
      Get.find<HomeScreenController>().reload();
    }
    getTitleData(catId: catIdData);
  }

  List<TitleModel> getTitleDataContain() {
    dataIn = titles
        .where((title) =>
            title.catId != null &&
            catIdData != null &&
            title.catId.toString() == catIdData.toString())
        .toList();
    return dataIn;
  }

  _changeStatus(Status value) => status(value);
}
