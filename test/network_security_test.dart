import 'package:code_lock/app/core/widgets/code_lock_no_internet_dialog.dart';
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
}
