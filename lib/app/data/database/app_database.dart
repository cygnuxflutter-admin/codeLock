import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:sqflite/sqflite.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/database/database_method_helper.dart';

/// The stored rows of a deleted record. Values stay encrypted here.
class DeletedRecord {
  const DeletedRecord(this.title, this.values);

  final Map<String, dynamic> title;
  final List<Map<String, dynamic>> values;
}

class AppDataBase implements DBHelperMethod<Map<String, dynamic>> {
  final DataBaseHelper _dataBaseHelper = DataBaseHelper();

  @override
  Future<int> insert(Map<String, dynamic> data, String table) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    return dataBase.transaction(
      (txn) => txn.insert(
        table,
        data,
      ),
    );
  }

  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    List<Map<String, dynamic>> userData = await dataBase.transaction(
      (txn) => txn.query(table),
    );
    return userData;
  }

  @override
  Future<int> delete(int data, String table) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    return dataBase.transaction(
      (txn) => txn.delete(
        table,
        where: ' = ?',
        whereArgs: [data],
      ),
    );
  }

  Future<int> deleteDatabase(String catId, String tableName) async {
    Database database = await _dataBaseHelper.dataBase;
    int rowsDeleted = await database.delete(
      tableName,
      where: 'CAT_ID = ?',
      whereArgs: [catId],
    );
    return rowsDeleted;
  }

  Future<int> deleteTitleDatabase(String catId, String tableName) async {
    Database database = await _dataBaseHelper.dataBase;
    int rowsDeleted = await database.delete(
      tableName,
      where: 'TITLE_ID = ?',
      whereArgs: [catId],
    );
    return rowsDeleted;
  }

  /// Deletes one record with all its fields, or nothing. Gives its rows as they
  /// were stored, for [putBackRecord], or null when it is not there any more.
  /// Photo files stay, as they do when a record is deleted from its list.
  Future<DeletedRecord?> deleteRecord(String titleId) async {
    final database = await _dataBaseHelper.dataBase;
    return database.transaction((txn) async {
      Future<List<Map<String, dynamic>>> take(String table) async {
        final rows = await txn
            .query(table, where: 'TITLE_ID = ?', whereArgs: [titleId]);
        await txn.delete(table, where: 'TITLE_ID = ?', whereArgs: [titleId]);
        return rows;
      }

      final titles = await take(Tables.titles);
      if (titles.isEmpty) return null;
      return DeletedRecord(titles.first, await take(Tables.descriptions));
    });
  }

  /// Brings a deleted record back exactly as it was. False when its category is
  /// gone or the record is there again.
  Future<bool> putBackRecord(DeletedRecord record) async {
    final database = await _dataBaseHelper.dataBase;
    return database.transaction((txn) async {
      final category = await txn.query(Tables.catMain,
          where: 'CAT_ID = ?', whereArgs: [record.title['CAT_ID']]);
      final same = await txn.query(Tables.titles,
          where: 'TITLE_ID = ?', whereArgs: [record.title['TITLE_ID']]);
      if (category.isEmpty || same.isNotEmpty) return false;
      await txn.insert(Tables.titles, record.title);
      for (final row in record.values) {
        await txn.insert(Tables.descriptions, row);
      }
      return true;
    });
  }

  Future<int> deleteSubCat(String subId, String tableName) async {
    Database database = await _dataBaseHelper.dataBase;
    int rowsDeleted = await database.delete(
      tableName,
      where: 'SUB_ID = ?',
      whereArgs: [subId],
    );
    return rowsDeleted;
  }

  Future<int> updateCatMain(
      Map<String, dynamic> data, String table, String id) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    return dataBase.transaction(
      (txn) => txn.update(
        table,
        data,
        where: 'CAT_ID = ?',
        whereArgs: [id],
      ),
    );
  }

  Future<int> updateSubCat(
      Map<String, dynamic> data, String table, String id) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    return dataBase.transaction(
      (txn) => txn.update(
        table,
        data,
        where: 'SUB_ID = ?',
        whereArgs: [id],
      ),
    );
  }

  @override
  Future<int> update(Map<String, dynamic> data, String table) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    return dataBase.transaction(
      (txn) => txn.update(table, data),
    );
  }

  Future<int> updateTitle(
      Map<String, dynamic> data, String table, String id) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    return dataBase.transaction(
      (txn) => txn.update(
        table,
        data,
        where: 'TITLE_ID = ?',
        whereArgs: [id],
      ),
    );
  }

  Future<int> updateDescription(
      Map<String, dynamic> data, String table, String id) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    return dataBase.transaction(
      (txn) => txn.update(
        table,
        data,
        where: 'VALUE_ID = ?',
        whereArgs: [id],
      ),
    );
  }

  /// Stores a new record with all its fields, or nothing.
  Future<void> insertRecord(Map<String, dynamic> title,
      List<Map<String, dynamic>> descriptions) async {
    final database = await _dataBaseHelper.dataBase;
    await database.transaction((txn) async {
      await txn.insert(Tables.titles, title);
      for (final row in descriptions) {
        await txn.insert(Tables.descriptions, row);
      }
    });
  }

  /// Saves a changed record, all or nothing. [title] is null when only values
  /// change.
  Future<void> updateRecord(String titleId, Map<String, dynamic>? title,
      List<Map<String, dynamic>> descriptions) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    await dataBase.transaction((txn) async {
      for (final row in descriptions) {
        await txn.update(
          Tables.descriptions,
          row,
          where: 'VALUE_ID = ?',
          whereArgs: ['${row['VALUE_ID']}'],
        );
      }
      if (title != null) {
        await txn.update(
          Tables.titles,
          title,
          where: 'TITLE_ID = ?',
          whereArgs: [titleId],
        );
      }
    });
  }

  Future<int> updateCount(
      Map<String, dynamic> data, String table, String id) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    return dataBase.transaction(
      (txn) => txn.update(
        table,
        data,
        where: 'CAT_ID = ?',
        whereArgs: [id],
      ),
    );
  }

  Future<int> updateTitleCount(
      Map<String, dynamic> data, String table, String id) async {
    Database dataBase = await _dataBaseHelper.dataBase;
    return dataBase.transaction(
      (txn) => txn.update(
        table,
        data,
        where: 'TITLE_ID = ?',
        whereArgs: [id],
      ),
    );
  }

  Future<void> resetDataBase() async {
    Database dataBase = await _dataBaseHelper.dataBase;
    String catMain =
        await rootBundle.loadString("assets/default_data/CAT_MAIN.json");
    String subCait =
        await rootBundle.loadString("assets/default_data/SUB_CAT.json");

    List<dynamic> catTable = jsonDecode(catMain);
    List<dynamic> subTable = jsonDecode(subCait);
    // All or nothing, so a stopped reset cannot leave half a vault.
    await dataBase.transaction((txn) async {
      await txn.delete(Tables.titles);
      await txn.delete(Tables.catMain);
      await txn.delete(Tables.descriptions);
      await txn.delete(Tables.subCat);
      for (var element in catTable) {
        await txn.insert(Tables.catMain, element);
      }
      for (var element in subTable) {
        await txn.insert(Tables.subCat, element);
      }
    });
    // Clears the deleted records out of the file itself.
    await dataBase.execute('VACUUM');
  }
}
