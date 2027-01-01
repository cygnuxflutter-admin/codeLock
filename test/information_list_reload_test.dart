import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/modules/record_list/information_screen_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class _Vault implements AppDataBase {
  final rows = <Map<String, dynamic>>[
    {'CAT_ID': 'a', 'TITLE_ID': '1', 'TITLE_NAME': 'One', 'OPENED_COUNT': '0'},
  ];

  @override
  Future<List<Map<String, dynamic>>> query(String table) async => [...rows];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test('the list stays on screen while it is read again', () async {
    final vault = _Vault();
    final list = InformationScreenController(appDataBase: vault);
    final seen = <Status>[];
    list.status.listen(seen.add);
    list.getTitleData(catId: 'a');
    await pumpEventQueue();
    expect(seen.last, Status.done);
    expect(list.dataIn, hasLength(1));

    // Back from a record that was added.
    seen.clear();
    vault.rows.add({...vault.rows.first, 'TITLE_ID': '2'});
    list.getTitleData(catId: 'a');
    await pumpEventQueue();
    expect(seen, [Status.done], reason: 'shown again without the spinner');
    expect(list.dataIn, hasLength(2));

    list.getTitleData(catId: 'b');
    expect(list.status.value, Status.loading, reason: 'another category');
    await pumpEventQueue();
    expect(list.dataIn, isEmpty);
  });
}
