import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/values/code_lock_image.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/widgets/code_lock_container.dart';
import 'package:code_lock/app/core/widgets/code_lock_empty_state.dart';
import 'package:code_lock/app/core/widgets/first_time_guide.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sampleCategories = [
    CatMainModel(catId: '1', catName: 'Bank Accounts', imgId: 'i1', openedCount: '0'),
    CatMainModel(catId: '2', catName: 'Credit Cards', imgId: 'i5', openedCount: '0'),
    CatMainModel(catId: '3', catName: 'Web Logins', imgId: 'i7', openedCount: '0'),
    CatMainModel(catId: '4', catName: 'Passport', imgId: 'i8', openedCount: '0'),
  ];

  test('LocalData first-time guide flags default to false and persist updates',
      () async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();

    expect(LocalData.getIsHomeCoachDone, isFalse);
    expect(LocalData.getIsQuickGuideDismissed, isFalse);

    await LocalData.setIsHomeCoachDone(true);
    await LocalData.setIsQuickGuideDismissed(true);

    expect(LocalData.getIsHomeCoachDone, isTrue);
    expect(LocalData.getIsQuickGuideDismissed, isTrue);
  });

  testWidgets(
      'QuickStartGuideCard shows 3 easy steps and triggers quick-add, tour, and dismiss callbacks',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    CatMainModel? quickAdded;
    bool tourStarted = false;
    bool dismissed = false;
    bool createdCat = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: QuickStartGuideCard(
              categories: sampleCategories,
              onDismiss: () => dismissed = true,
              onStartTour: () => tourStarted = true,
              onQuickAddCategory: (cat) => quickAdded = cat,
              onCreateCategory: () => createdCat = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text("New Here? Start in 3 Easy Steps"), findsOneWidget);
    expect(find.text("+ Web Logins"), findsOneWidget);
    expect(find.text("+ Bank Accounts"), findsOneWidget);
    expect(find.text("+ Credit Cards"), findsOneWidget);
    expect(find.text("Custom Category"), findsOneWidget);

    await tester.tap(find.text("+ Web Logins"));
    await tester.pump();
    expect(quickAdded?.catId, '3');

    await tester.tap(find.text("Custom Category"));
    await tester.pump();
    expect(createdCat, isTrue);

    await tester.tap(find.text("Tour"));
    await tester.pump();
    expect(tourStarted, isTrue);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pump();
    expect(dismissed, isTrue);
  });

  testWidgets(
      'HomeCoachTourOverlay navigates forward, backward, and completes on Got It',
      (WidgetTester tester) async {
    final key1 = GlobalKey();
    final key2 = GlobalKey();
    bool completed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  key: key1,
                  onPressed: () {
                    HomeCoachTourOverlay.show(
                      context,
                      steps: [
                        CoachStepData(
                          targetKey: key1,
                          title: "Step One Title",
                          description: "First step explanation.",
                          icon: Icons.folder_open_rounded,
                          accentColor: CodeLockColor.accentVibrant,
                        ),
                        CoachStepData(
                          targetKey: key2,
                          title: "Step Two Title",
                          description: "Second step explanation.",
                          icon: Icons.add_rounded,
                          accentColor: CodeLockColor.accentSecondary,
                        ),
                      ],
                      onComplete: () => completed = true,
                    );
                  },
                  child: const Text("Launch Tour"),
                ),
                const SizedBox(height: 120),
                Container(
                  key: key2,
                  width: 80,
                  height: 40,
                  color: Colors.teal,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text("Launch Tour"));
    await tester.pump();

    expect(find.text("STEP 1 OF 2"), findsOneWidget);
    expect(find.text("Step One Title"), findsOneWidget);
    expect(find.text("Next"), findsOneWidget);

    await tester.tap(find.text("Next"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text("STEP 2 OF 2"), findsOneWidget);
    expect(find.text("Step Two Title"), findsOneWidget);
    expect(find.text("Back"), findsOneWidget);
    expect(find.text("Got It!"), findsOneWidget);

    await tester.tap(find.text("Back"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text("STEP 1 OF 2"), findsOneWidget);

    await tester.tap(find.text("Next"));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    await tester.tap(find.text("Got It!"));
    await tester.pump();

    expect(completed, isTrue);
    expect(find.text("Step Two Title"), findsNothing);
  });

  testWidgets(
      'QuickAddActionSheet and HowItWorksSheet trigger selection and replay callbacks',
      (WidgetTester tester) async {
    CatMainModel? selected;
    bool createdCategory = false;
    bool replayedTour = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () {
                    QuickAddActionSheet.show(
                      context,
                      categories: sampleCategories,
                      onSelectCategory: (c) => selected = c,
                      onCreateCategory: () => createdCategory = true,
                    );
                  },
                  child: const Text("Open Quick Add"),
                ),
                ElevatedButton(
                  onPressed: () {
                    HowItWorksSheet.show(
                      context,
                      onReplayTour: () => replayedTour = true,
                    );
                  },
                  child: const Text("Open Guide"),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text("Open Quick Add"));
    await tester.pumpAndSettle();
    expect(find.text("What would you like to add?"), findsOneWidget);
    expect(find.text("Create New Category"), findsOneWidget);
    expect(find.text("Bank Accounts"), findsOneWidget);

    await tester.tap(find.text("Bank Accounts"));
    await tester.pumpAndSettle();
    expect(selected?.catId, '1');

    await tester.tap(find.text("Open Quick Add"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Create New Category"));
    await tester.pumpAndSettle();
    expect(createdCategory, isTrue);

    await tester.tap(find.text("Open Guide"));
    await tester.pumpAndSettle();
    expect(find.text("How CodeLock Works"), findsOneWidget);
    await tester.tap(find.text("Start Interactive Home Tour"));
    await tester.pumpAndSettle();
    expect(replayedTour, isTrue);
  });

  testWidgets(
      'Category containers and CodeLockEmptyState show clear tap-to-add and customize cues',
      (WidgetTester tester) async {
    bool secondaryTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(
                  width: 180,
                  height: 160,
                  child: HomeGridContainer(
                    Label: "Web Logins",
                    CountNo: 0,
                    MenuIcon: AssetImage(CodeLockImages.logins),
                  ),
                ),
                CodeLockEmptyState(
                  categoryName: "Bank Accounts",
                  onAddTap: () {},
                  secondaryHint: "Need extra fields like PIN, Notes, or Photo?",
                  secondaryLabel: "Customize Category Fields",
                  onSecondaryTap: () => secondaryTapped = true,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.text("Tap to add"), findsOneWidget);
    expect(find.text("Customize Category Fields"), findsOneWidget);

    await tester.tap(find.text("Customize Category Fields"));
    await tester.pump();
    expect(secondaryTapped, isTrue);
  });

  testWidgets('HomeCoachTourOverlay steps aside when another screen covers it',
      (WidgetTester tester) async {
    final key = GlobalKey();
    final navigatorKey = GlobalKey<NavigatorState>();
    bool completed = false;

    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigatorKey,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              key: key,
              onPressed: () => HomeCoachTourOverlay.show(
                context,
                steps: [
                  CoachStepData(
                    targetKey: key,
                    title: "Covered Step",
                    description: "Shown over home.",
                    icon: Icons.shield_rounded,
                    accentColor: CodeLockColor.accentVibrant,
                  ),
                ],
                onComplete: () => completed = true,
              ),
              child: const Text("Launch Tour"),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text("Launch Tour"));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text("Covered Step"), findsOneWidget);

    navigatorKey.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Text("Lock")),
    );
    await tester.pumpAndSettle();

    expect(find.text("Lock"), findsOneWidget);
    expect(find.text("Covered Step"), findsNothing);
    expect(completed, isFalse);
  });

  testWidgets('HomeCoachTourOverlay completes cleanly when Skip is tapped',
      (WidgetTester tester) async {
    bool completed = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                HomeCoachTourOverlay.show(
                  context,
                  steps: [
                    CoachStepData(
                      title: "Fallback Centered Step",
                      description: "Works smoothly even without a target key.",
                      icon: Icons.shield_rounded,
                      accentColor: CodeLockColor.accentVibrant,
                    ),
                  ],
                  onComplete: () => completed = true,
                );
              },
              child: const Text("Start"),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text("Start"));
    await tester.pump();
    expect(find.text("Fallback Centered Step"), findsOneWidget);

    await tester.tap(find.text("Skip"));
    await tester.pump();
    expect(completed, isTrue);
    expect(find.text("Fallback Centered Step"), findsNothing);
  });
}
