import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/record_detail/description_screen.dart';
import 'package:code_lock/app/modules/record_detail/description_screen_binding.dart';
import 'package:code_lock/app/modules/record_detail/description_screen_controller.dart';
import 'package:code_lock/app/modules/assistant/assistant_agreement.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/widgets/assistant_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Ad extends StatefulWidget {
  const _Ad();
  @override
  State<_Ad> createState() => _AdState();
}

class _AdState extends State<_Ad> with KeepsAssistantAway {
  @override
  Widget build(BuildContext context) =>
      const SizedBox(key: Key('ad'), height: 140, width: double.infinity);
}

class _Db implements AppDataBase {
  final titles = [
    {'CAT_ID': 'c', 'TITLE_ID': 't1', 'TITLE_NAME': 'Gmail'},
    {'CAT_ID': 'c', 'TITLE_ID': 't2', 'TITLE_NAME': 'Netflix'},
  ];
  final values = [
    for (final t in ['t1', 't2'])
      for (final f in ['User', 'Note'])
        {
          'CAT_ID': 'c',
          'SUB_ID': '$t$f',
          'SUB_NAME': f,
          'SUB_FIELD_TYPE': '1',
          'TITLE_ID': t,
          'VALUE_ID': '$t$f',
          'VALUE': 'old $f of $t',
        },
  ];

  @override
  Future<List<Map<String, dynamic>>> query(String table) async =>
      table == Tables.titles
          ? titles
          : table == Tables.descriptions
              ? values
              : [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _button = find.byKey(const Key('assistant_button'));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AssistantButtonObserver observer;

  Widget page(String text) => Scaffold(body: Center(child: Text(text)));

  Future<void> settle(WidgetTester tester) async {
    for (int i = 0; i < 6; i++) {
      await tester.pump(const Duration(milliseconds: 150));
    }
  }

  Future<void> begin(WidgetTester tester,
      {Widget? home,
      Map<String, Object> saved = const {},
      double keyboard = 0,
      bool isStill = false}) async {
    SharedPreferences.setMockInitialValues({SharedKey.isLogin: true, ...saved});
    await LocalData.init();
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    observer = AssistantButtonObserver();
    await tester.pumpWidget(GetMaterialApp(
      initialRoute: AppRoutes.HomeScreen,
      navigatorObservers: [observer],
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
            viewInsets: EdgeInsets.only(bottom: keyboard),
            disableAnimations: isStill),
        child: AssistantButton(observer: observer, child: child!),
      ),
      getPages: [
        GetPage(name: AppRoutes.HomeScreen, page: () => home ?? page('Home')),
        for (final name in [
          AppRoutes.MasterPassword,
          AppRoutes.StartScreen,
          AppRoutes.ChangeCodeLockScreen,
          AppRoutes.restoreScreen,
          AppRoutes.SettingScreen,
          AppRoutes.VaultAssistantScreen,
        ])
          GetPage(name: name, page: () => page(name)),
      ],
    ));
    await settle(tester);
  }

  tearDown(() async {
    SingletonTimer().stopTimer();
    await Get.deleteAll(force: true);
    Get.clearRouteTree();
    Get.reset();
  });

  testWidgets('shows on unlocked screens and never on the others',
      (tester) async {
    await begin(tester);
    expect(_button, findsOneWidget);
    for (final name in [
      AppRoutes.MasterPassword,
      AppRoutes.StartScreen,
      AppRoutes.ChangeCodeLockScreen,
      AppRoutes.restoreScreen,
    ]) {
      Get.toNamed(name);
      await settle(tester);
      expect(_button, findsNothing, reason: name);
      Get.back();
      await settle(tester);
      expect(_button, findsOneWidget, reason: 'back from $name');
    }
    Get.toNamed(AppRoutes.SettingScreen);
    await settle(tester);
    expect(_button, findsOneWidget);

    Get.dialog(const AlertDialog(content: Text('Sure?')));
    await settle(tester);
    expect(_button, findsNothing);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('opens the assistant, and not again from there', (tester) async {
    await begin(tester);
    final closed = AssistantButton.closed.value;
    await tester.tap(_button);
    await settle(tester);
    expect(Get.currentRoute, AppRoutes.VaultAssistantScreen);
    expect(_button, findsNothing);
    Get.toNamed(AppRoutes.SettingScreen);
    await settle(tester);
    expect(_button, findsNothing);
    Get.back();
    await settle(tester);
    Get.back();
    await settle(tester);
    expect(_button, findsOneWidget);
    expect(AssistantButton.closed.value, closed + 1);
    SingletonTimer().stopTimer();
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('a tap right after the lock opens does nothing', (tester) async {
    await begin(tester);
    final place = tester.getCenter(_button);
    // The lock is there, but no frame has been drawn yet.
    Get.toNamed(AppRoutes.MasterPassword);
    expect(_button, findsOneWidget);
    await tester.tapAt(place);
    await settle(tester);
    expect(Get.currentRoute, AppRoutes.MasterPassword);
    expect(_button, findsNothing);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('goes when switched off, and shows to who was never asked',
      (tester) async {
    await begin(tester);
    expect(AssistantAgreement.isAllowed, isFalse);
    expect(_button, findsOneWidget);
    await AssistantAgreement.set(false);
    await settle(tester);
    expect(_button, findsNothing);
    await AssistantAgreement.set(true);
    await settle(tester);
    expect(_button, findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('hides before setup and while the keyboard is open',
      (tester) async {
    await begin(tester, saved: {SharedKey.isLogin: false});
    expect(_button, findsNothing);
    await tester.pumpWidget(const SizedBox());
    await begin(tester, keyboard: 300);
    expect(_button, findsNothing);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('keeps its distance from an ad that scrolls by', (tester) async {
    final scroll = ScrollController();
    await begin(
      tester,
      home: Scaffold(
        body: ListView(controller: scroll, children: const [
          SizedBox(height: 900),
          _Ad(),
          SizedBox(height: 1500),
        ]),
      ),
    );
    expect(_button, findsOneWidget);
    for (double offset = 0; offset <= 1100; offset += 20) {
      scroll.jumpTo(offset);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(milliseconds: 16));
      final ad = find.byKey(const Key('ad'));
      if (_button.evaluate().isEmpty || ad.evaluate().isEmpty) continue;
      expect(
          tester
              .getRect(_button)
              .inflate(AssistantButton.adGap - 1)
              .overlaps(tester.getRect(ad)),
          isFalse,
          reason: 'at $offset');
    }
    // It comes back in a free place while the ad stays in the way.
    scroll.jumpTo(450);
    await settle(tester);
    expect(_button, findsOneWidget);
    expect(
        tester
            .getRect(_button)
            .inflate(AssistantButton.adGap - 1)
            .overlaps(tester.getRect(find.byKey(const Key('ad')))),
        isFalse);
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('can be dragged to the other side and stays there',
      (tester) async {
    await begin(tester, isStill: true);
    expect(find.text('Vault Assistant'), findsNothing);
    expect(tester.getRect(_button).right, 400);
    await tester.drag(_button, const Offset(-330, -200));
    await settle(tester);
    expect(tester.getRect(_button).left, 0);
    final top = tester.getRect(_button).top;
    expect(LocalData.isAssistantButtonLeft, isTrue);

    Get.toNamed(AppRoutes.SettingScreen);
    await settle(tester);
    expect(tester.getRect(_button).left, 0);
    expect(tester.getRect(_button).top, closeTo(top, 1));
  });

  testWidgets('names itself once, then stays small', (tester) async {
    await begin(tester);
    expect(find.text('Vault Assistant'), findsOneWidget);
    await tester.pump(const Duration(seconds: 4));
    expect(find.text('Vault Assistant'), findsNothing);
    Get.toNamed(AppRoutes.SettingScreen);
    await settle(tester);
    expect(_button, findsOneWidget);
    expect(find.text('Vault Assistant'), findsNothing);
    expect(find.bySemanticsLabel('Vault Assistant'), findsOneWidget);
    // Not the whole screen.
    expect(
        tester.getSemantics(find.bySemanticsLabel('Vault Assistant')).rect.size,
        const Size.square(AssistantButton.size));
  });

  group('a record under the assistant', () {
    late _Db db;

    DescriptionScreenController open(String titleId) {
      final tag = DescriptionScreenBinding.put();
      // The binding uses the real database, so swap in the fake one.
      Get.delete<DescriptionScreenController>(tag: tag, force: true);
      return Get.put(
          DescriptionScreenController(
              appDataBase: db, initialArgs: {'titleId': titleId}),
          tag: tag);
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      await LocalData.init();
      db = _Db();
    });

    test('is not mixed up with one opened over it', () async {
      final under = open('t1');
      await pumpEventQueue();
      final over = open('t2');
      await pumpEventQueue();
      expect(over, isNot(same(under)));
      expect(under.dataIn.first.value!.text, 'old User of t1');
      expect(over.dataIn.first.value!.text, 'old User of t2');
    });

    test('keeps typed text and takes over what the assistant changed',
        () async {
      final record = open('t1')..enterEditMode();
      await pumpEventQueue();
      record.enterEditMode();
      record.dataIn[0].value!.text = 'typed, not saved';
      db.values[0]['VALUE'] = 'new User';
      db.values[1]['VALUE'] = 'new Note';
      await record.refreshAfterAssistant();
      expect(record.dataIn[0].value!.text, 'typed, not saved');
      expect(record.dataIn[1].value!.text, 'new Note');
      record.cancelEditMode();
      expect(record.dataIn[0].value!.text, 'new User');
    });

    test('says so when the assistant deleted it', () async {
      final record = open('t1');
      await pumpEventQueue();
      db.titles.removeAt(0);
      await record.refreshAfterAssistant();
      expect(record.isGone, isTrue);
      expect(record.status.value, Status.error);
    });

    test('DescriptionScreen looks for the controller under its tag', () {
      expect(DescriptionScreen(tag: 'x').tag, 'x');
    });
  });
}
