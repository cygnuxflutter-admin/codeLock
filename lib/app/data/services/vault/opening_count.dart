import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:flutter/foundation.dart';

/// Counts how often things are opened, so what is used most comes first.
///
/// Nobody waits for it, and a count that fails must not keep a record shut.
class OpeningCount {
  OpeningCount._();

  static Future<void> category(AppDataBase database, CatMainModel category) =>
      _try(() => database.updateCount(
            CatMainModel(
              catId: category.catId,
              catName: category.catName,
              openedCount: _oneMore(category.openedCount),
              imgId: category.imgId,
            ).toMap(),
            Tables.catMain,
            category.catId!,
          ));

  static Future<void> record(AppDataBase database, TitleModel record) =>
      _try(() => database.updateTitleCount(
            TitleModel(
              catId: record.catId,
              titleId: record.titleId,
              titleName: record.titleName,
              openedCount: _oneMore(record.openedCount),
            ).toMap(),
            Tables.titles,
            record.titleId!,
          ));

  static String _oneMore(String? count) =>
      '${(int.tryParse(count ?? '') ?? 0) + 1}';

  static Future<void> _try(Future<int> Function() write) async {
    try {
      await write();
    } catch (error) {
      debugPrint('An opening was not counted: $error');
    }
  }
}
