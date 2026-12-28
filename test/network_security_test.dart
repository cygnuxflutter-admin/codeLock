import 'package:code_lock/widget/code_lock_ad_blocker_dialog.dart';
import 'package:code_lock/widget/code_lock_no_internet_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CodeLockNoInternetDialog renders correctly', (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(
        home: Scaffold(
          body: CodeLockNoInternetDialog(),
        ),
      ),
    );

    expect(find.text("No Internet Connection"), findsOneWidget);
    expect(find.text("Retry Connection"), findsOneWidget);
    expect(find.byIcon(Icons.wifi_off_rounded), findsOneWidget);
  });

  testWidgets('CodeLockAdBlockerDialog renders correctly with tips', (tester) async {
    await tester.pumpWidget(
      const GetMaterialApp(
        home: Scaffold(
          body: CodeLockAdBlockerDialog(),
        ),
      ),
    );

    expect(find.text("Ad Blocker Detected"), findsOneWidget);
    expect(find.text("I've Disabled It • Retry"), findsOneWidget);
    expect(find.text("How to disable:"), findsOneWidget);
    expect(find.byIcon(Icons.block_rounded), findsOneWidget);
  });
}
