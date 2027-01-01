import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/main.dart';
import 'package:code_lock/app/modules/record_detail/widgets/full_screen_image_viewer.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'Transparent AppBar uses dark status bar icons and stays transparent on scroll',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: MyApp.buildTheme(),
        themeMode: ThemeMode.light,
        builder: (context, child) {
          return AnnotatedRegion<SystemUiOverlayStyle>(
            sized: false,
            value: CodeLockColor.lightSystemUiOverlayStyle,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: Scaffold(
          extendBodyBehindAppBar: true,
          appBar: AppBar(
            backgroundColor: Colors.transparent,
            elevation: 0,
            title: const Text('Home'),
          ),
          body: ListView.builder(
            itemCount: 30,
            itemBuilder: (_, index) => ListTile(title: Text('Item $index')),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      SystemChrome.latestStyle?.statusBarIconBrightness,
      Brightness.dark,
    );
    expect(
      SystemChrome.latestStyle?.statusBarBrightness,
      Brightness.light,
    );
    expect(
      SystemChrome.latestStyle?.statusBarColor,
      Colors.transparent,
    );

    // Scroll underneath the AppBar and verify it stays completely transparent
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();

    final appBarMaterial = tester.widget<Material>(
      find
          .descendant(
            of: find.byType(AppBar),
            matching: find.byType(Material),
          )
          .first,
    );
    expect(appBarMaterial.color, Colors.transparent);
    expect(appBarMaterial.elevation, 0.0);
    expect(appBarMaterial.surfaceTintColor, Colors.transparent);
  });

  testWidgets('Non-AppBar screen keeps dark status bar icons via AnnotatedRegion',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: MyApp.buildTheme(),
        themeMode: ThemeMode.light,
        builder: (context, child) {
          return AnnotatedRegion<SystemUiOverlayStyle>(
            sized: false,
            value: CodeLockColor.lightSystemUiOverlayStyle,
            child: child ?? const SizedBox.shrink(),
          );
        },
        home: const Scaffold(
          body: Center(child: Text('Splash')),
        ),
      ),
    );
    await tester.pump();

    expect(
      SystemChrome.latestStyle?.statusBarIconBrightness,
      Brightness.dark,
    );
    expect(
      SystemChrome.latestStyle?.statusBarColor,
      Colors.transparent,
    );
  });

  testWidgets('FullScreenImageViewer keeps light status bar icons on black background',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        theme: MyApp.buildTheme(),
        themeMode: ThemeMode.light,
        home: const FullScreenImageViewer(
          imageChild: SizedBox(width: 100, height: 100),
        ),
      ),
    );
    await tester.pump();

    expect(
      SystemChrome.latestStyle?.statusBarIconBrightness,
      Brightness.light,
    );
  });
}
