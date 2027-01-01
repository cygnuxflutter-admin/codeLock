import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/security/encryption_helper.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/data/services/vault/business_vault.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

/// Invented records to try the app with, in debug builds only.
///
/// Every use sits behind [kDebugMode], so a release build does not contain
/// them. Their ids start with [_mark], so removing them never touches a record
/// the user made.
class SampleData {
  static const String _mark = 'SAMPLE_';

  static const String _email = 'asha.sample@example.com';
  static const String _phone = '+91 90000 00001';
  static const String _reused = 'Garden#Lamp2024';

  static String _day(int daysFromNow) => DateFormat('dd-MMM-yyyy')
      .format(DateTime.now().add(Duration(days: daysFromNow)));

  static List<Object> _login(String name, String password,
          {String? phone, String? code}) =>
      [
        'Web Logins',
        name,
        ['UserName', 1, _email],
        ['Password', 2, password],
        if (phone != null) ['Phone Number', 4, phone],
        if (code != null) ['2FA Secret', 11, code],
      ];

  /// Category name, record name, then each field as [name, type, value].
  static List<List<Object>> _records() => [
        _login('Sample Shopping', _reused, phone: _phone),
        _login('Sample Food Delivery', _reused, phone: _phone),
        _login('Sample Music', 'asha123'),
        _login('Sample Travel', 'password'),
        _login('Sample Video', 'mV7#tq9L!zRw2Kx8Pd'),
        _login('Sample Social', 'Qh4!nB8@xT2vLs6#Yc',
            phone: '9000000001', code: 'JBSWY3DPEHPK3PXPJBSWY3DPEHPK3PXP'),
        [
          'Email Accounts',
          'Sample Email',
          ['Email', 1, _email],
          ['Password', 2, 'Zp6&kW3!rF9mJd5@Tb'],
          ['2FA Secret', 11, 'KRSXG5CTMVRXEZLUKRSXG5CTMVRXEZLU'],
        ],
        [
          'Bank Accounts',
          'Sample Bank',
          ['Account Number', 0, '000012345678'],
          ['Branch Number', 0, '001'],
          ['Phone Number', 4, _phone],
          ['Net Banking Password', 2, 'Gs8%yN4!cV7qHm2@Xe'],
          ['Bank Helpline', 4, '1800 000 0001'],
        ],
        [
          'Bank Accounts',
          'Sample UPI',
          ['UPI ID', 1, '9000000001@example'],
          ['Phone Number', 4, _phone],
        ],
        [
          'Credit Cards',
          'Sample Credit Card',
          ['Card Number', 0, '4111 1111 1111 1111'],
          ['Expiry Date', 6, _day(700)],
          ['PIN', 2, '4826'],
          ['Security Code', 0, '123'],
        ],
        [
          'Passport',
          'Sample Passport',
          ['Expiry Date', 6, _day(1500)],
          ['Number', 4, 'Z0000000'],
        ],
        [
          BusinessVault.category,
          'Sample Shop Licence',
          ['Licence Number', 1, 'SAMPLE-001'],
          ['Valid To', 6, _day(12)],
        ],
        [
          BusinessVault.category,
          'Sample GST Return',
          ['Monthly Due Day', 0, '20'],
        ],
        [
          BusinessVault.category,
          'Sample Digital Signature',
          ['Issued By', 1, 'Sample Authority'],
          ['Valid To', 6, _day(25)],
        ],
      ];

  /// Adds the records next to the ones already there. Adding again replaces
  /// only the earlier samples. Returns how many were added.
  static Future<int> add() async {
    if (!kDebugMode) return 0;
    final vault = Get.find<HomeScreenController>();
    final businessId =
        await vault.ensureCategoryForTemplate(BusinessVault.category,
            needsFields: false);
    final database = await DataBaseHelper().dataBase;
    final categories = {
      for (final row in await database.query(Tables.catMain))
        row['CAT_NAME'].toString(): row['CAT_ID'].toString(),
      BusinessVault.category: businessId!,
    };
    final records = _records();
    await database.transaction((txn) async {
      await _delete(txn);
      for (int i = 0; i < records.length; i++) {
        final record = records[i];
        final catId = categories[record[0]] ?? categories.values.first;
        final titleId = '$_mark$i';
        await txn.insert(Tables.titles, {
          'CAT_ID': catId,
          'TITLE_ID': titleId,
          'TITLE_NAME': record[1],
          'OPENED_COUNT': '0',
        });
        for (int f = 2; f < record.length; f++) {
          final field = record[f] as List;
          await txn.insert(Tables.descriptions, {
            'CAT_ID': catId,
            'SUB_ID': '${titleId}_f$f',
            'SUB_NAME': field[0],
            'SUB_FIELD_TYPE': '${field[1]}',
            'TITLE_ID': titleId,
            'TITLE_NAME': record[1],
            'VALUE_ID': '${titleId}_$f',
            'VALUE': EncryptionHelper.encryptText(field[2] as String),
          });
        }
      }
    });
    await _refresh();
    return records.length;
  }

  /// Removes the sample records, also ones that were edited.
  static Future<int> remove() async {
    if (!kDebugMode) return 0;
    final database = await DataBaseHelper().dataBase;
    final count = await database.transaction(_delete);
    await _refresh();
    return count;
  }

  static Future<int> _delete(Transaction txn) async {
    final where = 'substr(TITLE_ID, 1, ${_mark.length}) = ?';
    await txn.delete(Tables.descriptions, where: where, whereArgs: [_mark]);
    return txn.delete(Tables.titles, where: where, whereArgs: [_mark]);
  }

  static Future<void> _refresh() async {
    final vault = Get.find<HomeScreenController>();
    await vault.getCatMainData();
    await vault.getTitleData();
  }
}
