import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/values/code_lock_image.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/modules/record_detail/description_screen.dart';
import 'package:code_lock/app/modules/record_detail/description_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/core/widgets/code_lock_container.dart';
import 'package:code_lock/app/core/widgets/code_lock_empty_state.dart';
import 'package:code_lock/app/modules/record_list/widgets/code_lock_infocell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    await ThemeController.instance.resetToDefault();
  });

  group('CategoryVisualSpec.resolve', () {
    test('maps built-in and custom category names to distinct card UIs', () {
      expect(
        CategoryVisualSpec.resolve('Bank Accounts', imgId: 'i1').kind,
        CategoryCardKind.bank,
      );
      expect(
        CategoryVisualSpec.resolve('Credit Cards', imgId: 'i5').kind,
        CategoryCardKind.creditCard,
      );
      expect(
        CategoryVisualSpec.resolve('Cars', imgId: 'i2').kind,
        CategoryCardKind.car,
      );
      expect(
        CategoryVisualSpec.resolve('Computer', imgId: 'i4').kind,
        CategoryCardKind.computer,
      );
      expect(
        CategoryVisualSpec.resolve('Email Accounts', imgId: 'i8').kind,
        CategoryCardKind.email,
      );
      expect(
        CategoryVisualSpec.resolve('License', imgId: 'i8').kind,
        CategoryCardKind.license,
      );
      expect(
        CategoryVisualSpec.resolve('License', imgId: 'i8').vectorIcon,
        Icons.badge_rounded,
      );
      expect(
        CategoryVisualSpec.resolve('Passport', imgId: 'i8').kind,
        CategoryCardKind.passport,
      );
      expect(
        CategoryVisualSpec.resolve('Insurance', imgId: 'i3').kind,
        CategoryCardKind.insurance,
      );
      expect(
        CategoryVisualSpec.resolve('Prescriptions', imgId: 'i6').kind,
        CategoryCardKind.medical,
      );
      expect(
        CategoryVisualSpec.resolve('Tax', imgId: 'i9').kind,
        CategoryCardKind.tax,
      );
      expect(
        CategoryVisualSpec.resolve('Web Logins', imgId: 'i7').kind,
        CategoryCardKind.webLogin,
      );
      expect(
        CategoryVisualSpec.resolve('Logins', imgId: 'i6').kind,
        CategoryCardKind.login,
      );

      // Edge-case / custom names
      expect(
        CategoryVisualSpec.resolve('My Visa Debit').kind,
        CategoryCardKind.creditCard,
      );
      expect(
        CategoryVisualSpec.resolve('Aadhaar Card').kind,
        CategoryCardKind.license,
      );
      expect(
        CategoryVisualSpec.resolve('HDFC Savings').kind,
        CategoryCardKind.bank,
      );
      expect(
        CategoryVisualSpec.resolve('Wi-Fi Networks', imgId: 'i4').vectorIcon,
        Icons.wifi_rounded,
      );

      // imgId fallback when label has no keyword
      expect(
        CategoryVisualSpec.resolve('Custom Secret', imgId: 'i5').kind,
        CategoryCardKind.creditCard,
      );
      expect(
        CategoryVisualSpec.resolve('Custom Secret', imgId: 'unknown').kind,
        CategoryCardKind.general,
      );
    });
  });

  group('Category card widgets render cleanly in Light & Dark modes', () {
    testWidgets('HomeGridContainer and Home_container render without overflow',
        (WidgetTester tester) async {
      final categories = [
        const _TestCategory('Bank Accounts', 2, 'i1', CodeLockImages.bank),
        const _TestCategory(
            'Credit Cards', 1, 'i5', CodeLockImages.credit_cards),
        const _TestCategory('Cars', 1, 'i2', CodeLockImages.car),
        const _TestCategory('License', 0, 'i8', CodeLockImages.license),
        const _TestCategory(
            'Email Accounts', 3, 'i8', CodeLockImages.Email_acc),
        const _TestCategory('Custom Folder', 0, null, CodeLockImages.logins),
      ];

      for (final isDark in [false, true]) {
        CodeLockColor.applyTheme(
          dark: isDark,
          accent: const Color(0xFF00D285),
        );

        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 14,
                      mainAxisSpacing: 14,
                      childAspectRatio: 1.15,
                      children: [
                        for (final cat in categories)
                          HomeGridContainer(
                            Label: cat.label,
                            CountNo: cat.count,
                            imgId: cat.imgId,
                            MenuIcon: AssetImage(cat.assetPath),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (final cat in categories)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Home_container(
                          Label: cat.label,
                          CountNo: cat.count,
                          imgId: cat.imgId,
                          MenuIcon: AssetImage(cat.assetPath),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );

        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(find.text('Bank Accounts'), findsNWidgets(2));
        expect(find.text('Credit Cards'), findsNWidgets(2));
        expect(find.byIcon(Icons.account_balance_rounded), findsNWidgets(2));
        expect(find.byIcon(Icons.credit_card_rounded), findsNWidgets(2));
        expect(find.byIcon(Icons.badge_rounded), findsNWidgets(2));
      }
    });

    testWidgets('an empty card category does not talk about cars',
        (WidgetTester tester) async {
      const titles = {
        'Credit Cards': 'No Cards Added',
        'Cars': 'No Cars Added',
      };
      for (final category in titles.keys) {
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(body: CodeLockEmptyState(categoryName: category)),
        ));
        await tester.pumpAndSettle();
        expect(find.text(titles[category]!), findsOneWidget,
            reason: category);
      }
    });

    testWidgets(
        'Inside widgets (CategoryHeroCard, InfoCell, CodeLockEmptyState) apply category UI',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const CategoryHeroCard(
                    categoryLabel: 'Bank Accounts',
                    imgId: 'i1',
                    eyebrow: 'BANK VAULT',
                    title: 'Bank Accounts',
                    subtitle: '1 record stored securely',
                  ),
                  InfoCell(
                    TitleName: 'sbi',
                    categoryName: 'Bank Accounts',
                    imgId: 'i1',
                    onEdit: () {},
                    onDelete: () {},
                  ),
                  const CategoryHeroCard(
                    categoryLabel: 'Credit Cards',
                    imgId: 'i5',
                    eyebrow: 'PAYMENT CARD',
                    title: 'Credit Cards',
                    subtitle: '1 record stored securely',
                  ),
                  InfoCell(
                    TitleName: 'HDFC Platinum',
                    categoryName: 'Credit Cards',
                    imgId: 'i5',
                    onEdit: () {},
                    onDelete: () {},
                  ),
                  const CodeLockEmptyState(
                    categoryName: 'License',
                    imgId: 'i8',
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('BANK VAULT'), findsOneWidget);
      expect(find.text('PAYMENT CARD'), findsOneWidget);
      expect(find.text('sbi'), findsOneWidget);
      expect(find.text('HDFC Platinum'), findsOneWidget);
      expect(find.byIcon(Icons.account_balance_rounded), findsNWidgets(2));
      expect(find.byIcon(Icons.credit_card_rounded), findsNWidgets(2));
      expect(find.byIcon(Icons.badge_rounded), findsOneWidget);
    });

    testWidgets(
        'DescriptionScreen resolves category card UI from CAT_MAIN when opened directly',
        (WidgetTester tester) async {
      SharedPreferences.setMockInitialValues({});
      await LocalData.init();
      await ThemeController.instance.resetToDefault();

      tester.view.physicalSize = const Size(420, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = _FakeCatDb(
        catMainRows: [
          {
            'CAT_ID': 'cat_card',
            'CAT_IMG': 'i5',
            'CAT_NAME': 'Credit Cards',
            'OPENED_COUNT': '1',
          },
        ],
        titleRows: [
          {
            'CAT_ID': 'cat_card',
            'TITLE_ID': 't_visa',
            'TITLE_NAME': 'HDFC Visa',
            'OPENED_COUNT': '1',
          },
        ],
        descRows: const [],
      );

      Get.put(
        DescriptionScreenController(
          appDataBase: db,
          initialArgs: {
            'titleId': 't_visa',
            'titleName': 'HDFC Visa',
            'isEditMode': false,
          },
        ),
      );

      await tester.pumpWidget(GetMaterialApp(home: DescriptionScreen()));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Payment Card'), findsOneWidget);
      expect(find.byIcon(Icons.credit_card_rounded), findsWidgets);

      SingletonTimer().stopTimer();
      await Get.deleteAll(force: true);
    });
  });
}

class _FakeCatDb implements AppDataBase {
  _FakeCatDb({
    required this.catMainRows,
    required this.titleRows,
    required this.descRows,
  });

  final List<Map<String, dynamic>> catMainRows;
  final List<Map<String, dynamic>> titleRows;
  final List<Map<String, dynamic>> descRows;

  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    if (table == Tables.catMain) {
      return catMainRows.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (table == Tables.titles) {
      return titleRows.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    if (table == Tables.descriptions) {
      return descRows.map((e) => Map<String, dynamic>.from(e)).toList();
    }
    return <Map<String, dynamic>>[];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestCategory {
  final String label;
  final int count;
  final String? imgId;
  final String assetPath;

  const _TestCategory(this.label, this.count, this.imgId, this.assetPath);
}
