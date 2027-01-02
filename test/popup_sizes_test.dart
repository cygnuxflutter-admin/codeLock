import 'dart:io';

import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_alertdialogbox.dart';
import 'package:code_lock/app/core/widgets/code_lock_force_update_dialog.dart';
import 'package:code_lock/app/core/widgets/code_lock_no_internet_dialog.dart';
import 'package:code_lock/app/data/services/config/update_service.dart';
import 'package:code_lock/app/modules/home/widgets/live_totp_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

/// Popups must fit the smallest phone with the app's largest text, and must not
/// stretch across a tablet.
void main() {
  // The default test font draws every letter as a wide square, so nothing would
  // fit. Roboto is the font on the phone.
  setUpAll(() async {
    final folder = '${Platform.environment['FLUTTER_ROOT']}'
        '/bin/cache/artifacts/material_fonts';
    final loader = FontLoader('Roboto');
    for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
      final bytes = File('$folder/Roboto-$weight.ttf').readAsBytesSync();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  });

  Future<BuildContext> open(WidgetTester tester, Size size, double text) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(GetMaterialApp(
      theme: ThemeController.instance.buildThemeData(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(text)),
        child: child!,
      ),
      home: const Scaffold(body: SizedBox.expand()),
    ));
    return tester.element(find.byType(Scaffold));
  }

  const small = Size(320, 568);

  for (final isForced in [true, false]) {
    testWidgets('long update notes keep the buttons on screen ($isForced)',
        (tester) async {
      final context = await open(tester, small, 1.3);
      CodeLockForceUpdateDialog.show(
        context,
        details: AppUpdateDetails(
          currentVersion: '1.1.0',
          minVersion: '1.2.0',
          latestVersion: '1.2.0',
          isForced: isForced,
          title: 'A new version of CodeLock is ready',
          message: 'This version has important safety changes for your vault.',
          releaseNotes: List.filled(8, 'Faster unlock with your fingerprint'),
          storeUrl: '',
          requirement: isForced
              ? UpdateRequirement.mandatory
              : UpdateRequirement.flexible,
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Update Now').hitTestable(), findsOneWidget);
      if (!isForced) {
        expect(find.text('Maybe Later').hitTestable(), findsOneWidget);
      }
    });
  }

  testWidgets('no internet popup fits a small phone with large text',
      (tester) async {
    CodeLockNoInternetDialog.show(await open(tester, small, 1.3));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Retry Connection').hitTestable(), findsOneWidget);
  });

  testWidgets('empty 2FA sheet fits a small phone with large text',
      (tester) async {
    LiveTotpSheet.show(await open(tester, small, 1.3),
        items: const [],
        categoryNameFor: (_) => '',
        onSelectItem: (_) {},
        onAddNew: () {});
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    await tester.ensureVisible(find.text('Quick Add Record'));
    expect(find.text('Quick Add Record').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('popups keep a readable width on a tablet', (tester) async {
    CodeLockAlertDialogbox(
      await open(tester, const Size(800, 1280), 1),
      titletext: 'Delete this record?',
      text: 'This cannot be undone.',
      first: 'Cancel',
      second: 'Delete',
      NoOnPressed: () {},
      YesOnPressed: () {},
    );
    await tester.pumpAndSettle();
    final box = find
        .descendant(of: find.byType(Dialog), matching: find.byType(Material))
        .first;
    expect(tester.getSize(box).width, lessThanOrEqualTo(460));
  });
}
