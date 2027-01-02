import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/routes/get_page.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/policy/policy_screen.dart';
import 'package:code_lock/app/modules/start/start_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/modules/premium/premium_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app() => GetMaterialApp(
      initialRoute: AppRoutes.LoadingScreen,
      getPages: [
        for (final page in getpages)
          if (page.name != AppRoutes.HomeScreen &&
              page.name != AppRoutes.MasterPassword)
            page,
        GetPage(
          name: AppRoutes.HomeScreen,
          page: () => const Scaffold(body: Text('Home')),
        ),
        GetPage(
          name: AppRoutes.MasterPassword,
          page: () => const Scaffold(body: Text('Lock')),
        ),
      ],
    );

Future<void> _settle(WidgetTester tester) async {
  for (int i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 300));
  }
}

Future<void> _type(WidgetTester tester, String digits) async {
  for (final digit in digits.split('')) {
    final key = find.byKey(ValueKey('start_key_$digit'));
    await tester.ensureVisible(key);
    await tester.pump();
    await tester.tap(key);
    await tester.pump();
  }
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pump();
}

final _start = find.byKey(const Key('policy_agree_button'));

Future<void> _tapStart(WidgetTester tester) async {
  await tester.ensureVisible(_start);
  await tester.pump();
  await tester.tap(_start);
  await _settle(tester);
  SingletonTimer().stopTimer();
}

/// Between the first passcode and Home.
Future<void> _closePremium(WidgetTester tester) async {
  expect(find.byType(PremiumScreen), findsOneWidget);
  expect(find.text('Home'), findsNothing);
  await tester.tap(find.byKey(const Key('premium_close')));
  await _settle(tester);
  SingletonTimer().stopTimer();
  // Google Play never tells a price in a test.
  await tester.pump(const Duration(seconds: 11));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Loaded once: an asset is not loaded again in the clock of a later test.
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await LanguageScreenController().getLanguages();
  });

  Future<void> begin(WidgetTester tester, Map<String, Object> saved,
      {Size size = const Size(360, 740)}) async {
    SharedPreferences.setMockInitialValues(saved);
    await LocalData.init();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(_app());
    await _settle(tester);
  }

  tearDown(() async {
    SingletonTimer().stopTimer();
    await Get.deleteAll(force: true);
    Get.clearRouteTree();
    Get.reset();
  });

  for (final size in const [Size(320, 568), Size(360, 740), Size(900, 500)]) {
    testWidgets('a new user reaches Home from one screen at $size',
        (tester) async {
      await begin(tester, {}, size: size);
      expect(find.byType(StartScreen), findsOneWidget);
      expect(find.text('Make a 4-digit passcode'), findsOneWidget);
      expect(tester.widget<FilledButton>(_start).enabled, isFalse);
      expect(tester.takeException(), isNull);

      await _type(tester, '2468');
      expect(find.text('Type it once more'), findsOneWidget);
      expect(tester.widget<FilledButton>(_start).enabled, isFalse);
      await _type(tester, '2468');
      expect(find.text('Your passcode is ready'), findsOneWidget);
      await _settle(tester);
      expect(_start.hitTestable(), findsOneWidget,
          reason: 'the button must come into view by itself');
      expect(PolicyScreen.isAccepted, isFalse);
      expect(LocalData.getIsLogin, isNot(true));

      await _tapStart(tester);
      await _closePremium(tester);
      expect(find.text('Home'), findsOneWidget);
      expect(PolicyScreen.isAccepted, isTrue);
      expect(LocalData.getIsLogin, isTrue);
      expect(LocalData.getIsPass, isFalse);
      expect(LocalData.getPasswordData, '2468');
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('two different passcodes save nothing and start over',
      (tester) async {
    await begin(tester, {});
    await _type(tester, '1234');
    await _type(tester, '1235');
    expect(find.textContaining('did not match'), findsOneWidget);
    expect(find.text('Make a 4-digit passcode'), findsOneWidget);

    // The old first entry must not count any more.
    await _type(tester, '1235');
    expect(find.text('Type it once more'), findsOneWidget);
    expect(tester.widget<FilledButton>(_start).enabled, isFalse);
    expect(LocalData.getIsLogin, isNot(true));
  });

  testWidgets('typing both times without a pause loses no digit',
      (tester) async {
    await begin(tester, {});
    for (final digit in '24682468'.split('')) {
      await tester.tap(find.byKey(ValueKey('start_key_$digit')));
      await tester.pump(const Duration(milliseconds: 60));
    }
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump();
    expect(find.text('Your passcode is ready'), findsOneWidget);
  });

  testWidgets('the delete key and Back undo typed digits', (tester) async {
    await begin(tester, {});
    await _type(tester, '12');
    await tester.tap(find.byKey(const ValueKey('start_key_delete')));
    await tester.pump();
    await _type(tester, '345');
    expect(find.text('Type it once more'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await _settle(tester);
    expect(find.text('Make a 4-digit passcode'), findsOneWidget);

    // Delete after both entries starts again.
    await _type(tester, '1111');
    await _type(tester, '1111');
    await _settle(tester);
    await tester.ensureVisible(find.byKey(const ValueKey('start_key_delete')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('start_key_delete')));
    await tester.pump();
    expect(find.text('Make a 4-digit passcode'), findsOneWidget);
    expect(tester.widget<FilledButton>(_start).enabled, isFalse);
  });

  testWidgets('a password can be used instead', (tester) async {
    await begin(tester, {});
    await tester.tap(find.byKey(const Key('start_switch_mode')));
    await tester.pump();
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));

    await tester.enterText(fields.at(0), 'abc');
    await tester.enterText(fields.at(1), 'abc');
    await _tapStart(tester);
    expect(find.text('Use at least 6 characters.'), findsOneWidget);

    await tester.enterText(fields.at(0), 'secret1');
    await tester.enterText(fields.at(1), 'secret2');
    await _tapStart(tester);
    expect(find.text('The passwords did not match.'), findsOneWidget);
    expect(LocalData.getIsLogin, isNot(true));
    expect(PolicyScreen.isAccepted, isFalse);

    await tester.enterText(fields.at(1), 'secret1');
    await _tapStart(tester);
    await _closePremium(tester);
    expect(find.text('Home'), findsOneWidget);
    expect(LocalData.getIsPass, isTrue);
    expect(LocalData.getPasswordData, 'secret1');
  });

  testWidgets('reading the terms keeps what was typed', (tester) async {
    await begin(tester, {});
    await _type(tester, '2468');
    await tester.tap(find.byKey(const Key('start_terms_button')));
    await _settle(tester);
    expect(find.byType(PolicyScreen), findsOneWidget);
    Get.back();
    await _settle(tester);
    expect(find.text('Type it once more'), findsOneWidget);
  });

  testWidgets('an updated user with a vault only agrees to the terms',
      (tester) async {
    await begin(tester, {SharedKey.isLogin: true, SharedKey.password: '1234'});
    expect(find.byType(PolicyScreen), findsOneWidget);
    await tester.tap(_start);
    await _settle(tester);
    expect(find.text('Lock'), findsOneWidget);
    expect(find.byType(StartScreen), findsNothing);
    expect(LocalData.getPasswordData, '1234');
  });

  testWidgets('an updated user who agreed goes straight to the lock',
      (tester) async {
    await begin(tester, {
      SharedKey.isLogin: true,
      SharedKey.password: '1234',
      SharedKey.acceptedPolicyVersion: 1,
    });
    expect(find.text('Lock'), findsOneWidget);
  });
}
