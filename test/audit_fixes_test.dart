import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:code_lock/app_routes.dart';
import 'package:code_lock/backup/clear_appdirectory.dart';
import 'package:code_lock/backup/extract_zip.dart';
import 'package:code_lock/custom/string/code_lock_string.dart';
import 'package:code_lock/custom/timer_method.dart';
import 'package:code_lock/modules/change_codelock_screen/change_codelock.dart';
import 'package:code_lock/modules/change_codelock_screen/change_codelock_controller.dart';
import 'package:code_lock/modules/description_detail/Description_screen_controller.dart';
import 'package:code_lock/modules/language_select/language_screen_controller.dart';
import 'package:code_lock/modules/master_password/master_passsword_screen_binding.dart';
import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/modules/master_password/master_password_screen_controller.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:code_lock/widget/progress_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:otp_text_field/otp_field.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _PhotoDb implements AppDataBase {
  bool isBroken = false;
  final Map<String, String> photos = {
    'v1': 'front_old.jpg',
    'v2': 'back_old.jpg',
  };

  @override
  Future<List<Map<String, dynamic>>> query(String table) async {
    if (table == Tables.titles) {
      return [
        {'CAT_ID': 'c', 'TITLE_ID': 't', 'TITLE_NAME': 'Card'}
      ];
    }
    if (table != Tables.descriptions) return [];
    return [
      for (final photo in photos.entries)
        {
          'CAT_ID': 'c',
          'SUB_ID': 's${photo.key}',
          'SUB_NAME': photo.key,
          'SUB_FIELD_TYPE': '5',
          'TITLE_ID': 't',
          'TITLE_NAME': 'Card',
          'VALUE_ID': photo.key,
          'VALUE': photo.value,
        }
    ];
  }

  @override
  Future<int> updateDescription(
      Map<String, dynamic> values, String table, String id) async {
    if (isBroken) throw const FileSystemException('disk full');
    return 1;
  }

  @override
  Future<int> updateTitle(
          Map<String, dynamic> values, String table, String id) async =>
      1;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

List<int> _zip(Map<String, String> files) {
  final archive = Archive();
  files.forEach((name, text) {
    final bytes = utf8.encode(text);
    archive.addFile(ArchiveFile(name, bytes.length, bytes));
  });
  return ZipEncoder().encode(archive)!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory folder;

  File file(String name) => File('${folder.path}/$name');
  void write(String name, [String text = 'x']) => file(name)
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('codelock_audit');
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    await LanguageScreenController().getLanguages();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (_) async => folder.path,
    );
  });

  tearDown(() {
    SingletonTimer().stopTimer();
    MasterPassword.resetLockVisibilityForTesting();
    Get.reset();
    folder.deleteSync(recursive: true);
  });

  group('Photos', () {
    late DescriptionScreenController controller;
    late _PhotoDb database;

    setUp(() async {
      write('app_data/front_old.jpg');
      write('app_data/back_old.jpg');
      write('new_front.jpg', 'front');
      write('new_back.jpg', 'back');
      database = _PhotoDb();
      controller = DescriptionScreenController(
        appDataBase: database,
        initialArgs: {'titleId': 't', 'titleName': 'Card'},
      )..titleIdData = 't';
      controller.args = {'titleId': 't', 'titleName': 'Card'};
      await controller.loadRecordData();
      controller.enterEditMode();
    });

    test('Cancel keeps the old photo', () {
      controller.pickPhoto(
          controller.dataIn[0], 'front_new.jpg', file('new_front.jpg'));
      controller.cancelEditMode();
      expect(controller.dataIn[0].value?.text, 'front_old.jpg');
      expect(controller.pickedPhotos, isEmpty);
      expect(file('app_data/front_old.jpg').existsSync(), isTrue);
    });

    test('Save keeps both the front and the back photo', () async {
      controller.pickPhoto(
          controller.dataIn[0], 'front_new.jpg', file('new_front.jpg'));
      controller.pickPhoto(
          controller.dataIn[1], 'back_new.jpg', file('new_back.jpg'));
      expect(await controller.saveEdits(), isTrue);
      expect(file('app_data/front_new.jpg').readAsStringSync(), 'front');
      expect(file('app_data/back_new.jpg').readAsStringSync(), 'back');
      expect(file('app_data/front_old.jpg').existsSync(), isFalse);
      expect(file('app_data/back_old.jpg').existsSync(), isFalse);
    });

    test('A failed save keeps the old photo', () async {
      database.isBroken = true;
      controller.pickPhoto(
          controller.dataIn[0], 'front_new.jpg', file('new_front.jpg'));
      expect(await controller.saveEdits(), isFalse);
      expect(file('app_data/front_old.jpg').existsSync(), isTrue);
    });
  });

  group('Reset', () {
    test('deletes photos of every kind but not the database', () async {
      for (final name in ['a.jpg', 'b.HEIC', 'c.webp', 'sub/d.png']) {
        write('app_data/$name');
      }
      write('app_data/Pocket.sqlite');
      await clearPhotosIn(folder);
      expect(
        Directory('${folder.path}/app_data')
            .listSync()
            .map((entry) => entry.uri.pathSegments.last),
        ['Pocket.sqlite'],
      );
    });

    test('deletes picked photo copies from the cache, nothing else', () async {
      const picked = '4b7ed60d-6c94-4b66-913f-39e5e9871059/23.png';
      for (final name in [picked, 'scaled_23.png', 'oat/x.png', 'notes.txt']) {
        write(name);
      }
      await clearPickedPhotosIn(folder);
      expect(file(picked).existsSync(), isFalse);
      expect(file('scaled_23.png').existsSync(), isFalse);
      expect(file('oat/x.png').existsSync(), isTrue);
      expect(file('notes.txt').existsSync(), isTrue);
    });

    test('deletes only the backup copies in the app folder', () async {
      write('backup.zip');
      write('restore.zip');
      write('CodeLock_Backup_20260101_101010.cdlk');
      write('other.txt');
      write('app_data/Pocket.sqlite');
      await deleteBackupCopiesIn(folder);
      expect(file('backup.zip').existsSync(), isFalse);
      expect(file('restore.zip').existsSync(), isFalse);
      expect(file('CodeLock_Backup_20260101_101010.cdlk').existsSync(), isFalse);
      expect(file('other.txt').existsSync(), isTrue);
      expect(file('app_data/Pocket.sqlite').existsSync(), isTrue);
    });
  });

  group('Restore', () {
    Directory ready() => Directory('${folder.path}/restore_new');

    test('leaves out names that point outside the vault', () async {
      await unpackBackup(
        _zip({
          'Pocket.sqlite': 'db',
          'photo.jpg': 'photo',
          '../evil.txt': 'evil',
          r'..\evil2.txt': 'evil',
          'a/../../evil3.txt': 'evil',
          'Pocket.sqlite-journal': 'old',
        }),
        ready(),
      );
      final names = folder
          .listSync(recursive: true)
          .whereType<File>()
          .map((entry) => entry.uri.pathSegments.last)
          .toSet();
      expect(names, {'Pocket.sqlite', 'photo.jpg'});
    });

    test('checks names', () {
      for (final name in ['photo.jpg', 'sub/photo.jpg']) {
        expect(isSafeBackupName(name), isTrue, reason: name);
      }
      for (final name in ['', '..', '../a', '/a', 'C:/a', 'a/../../b']) {
        expect(isSafeBackupName(name), isFalse, reason: name);
      }
    });

    test('finds a vault kept in a folder of the backup', () async {
      await unpackBackup(
          _zip({'app_data/Pocket.sqlite': 'db', 'app_data/a.jpg': 'a'}),
          ready());
      expect(File('${ready().path}/Pocket.sqlite').existsSync(), isTrue);
      expect(File('${ready().path}/a.jpg').existsSync(), isTrue);
    });

    test('refuses other and damaged files', () async {
      final good = _zip({'Pocket.sqlite': 'db' * 400});
      expect(() => unpackBackup(_zip({'a.txt': 'a'}), ready()),
          throwsA(isA<RestoreProblem>()));
      expect(() => unpackBackup(good.sublist(0, good.length ~/ 2), ready()),
          throwsA(isA<RestoreProblem>()));
    });

    test('a damaged backup does not touch the vault', () async {
      write('app_data/Pocket.sqlite', 'mine');
      write('restore.zip', 'not a zip');
      await expectLater(extractZipFile(), throwsA(isA<RestoreProblem>()));
      expect(file('app_data/Pocket.sqlite').readAsStringSync(), 'mine');
      expect(file('restore.zip').existsSync(), isFalse);
      expect(ready().existsSync(), isFalse);
    });

    test('swaps the vault, and can put the old one back', () {
      write('app_data/Pocket.sqlite', 'mine');
      write('restore_new/Pocket.sqlite', 'backup');
      swapInVault(folder);
      expect(file('app_data/Pocket.sqlite').readAsStringSync(), 'backup');
      expect(file('app_data_old/Pocket.sqlite').readAsStringSync(), 'mine');
      undoVaultSwap(folder);
      expect(file('app_data/Pocket.sqlite').readAsStringSync(), 'mine');
    });

    test('a restore stopped half way gets the old vault back', () {
      write('app_data_old/Pocket.sqlite', 'mine');
      write('restore_new/Pocket.sqlite', 'backup');
      recoverVaultIn(folder);
      expect(file('app_data/Pocket.sqlite').readAsStringSync(), 'mine');
      expect(ready().existsSync(), isFalse);
    });

    test('a restore stopped after the swap keeps the new vault', () {
      write('app_data/Pocket.sqlite', 'backup');
      write('app_data_old/Pocket.sqlite', 'mine');
      recoverVaultIn(folder);
      expect(file('app_data/Pocket.sqlite').readAsStringSync(), 'backup');
      expect(Directory('${folder.path}/app_data_old').existsSync(), isFalse);
    });
  });

  group('Lock', () {
    Future<void> start(WidgetTester tester) async {
      await LocalData.setPasswordData('2468');
      await LocalData.setIsLogin(true);
      await LocalData.setIsPass(false);
      await tester.pumpWidget(GetMaterialApp(
        initialRoute: AppRoutes.HomeScreen,
        getPages: [
          GetPage(
            name: AppRoutes.HomeScreen,
            page: () => const Scaffold(body: Text('Records')),
          ),
          GetPage(
            name: AppRoutes.MasterPassword,
            page: () => const MasterPassword(),
            binding: MasterPasswordScreenBinding(),
          ),
          GetPage(
            name: AppRoutes.ChangeCodeLockScreen,
            page: () => const ChangeCodeLockScreen(),
            binding: BindingsBuilder.put(() => ChangeCodeLockScreenController()),
          ),
        ],
      ));
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 700));
    }

    testWidgets('a finished backup closes its own window, not the lock',
        (tester) async {
      await start(tester);
      final progress =
          ProgressDialog.show(Get.key.currentState!, 'Backing up');
      await settle(tester);
      MasterPassword.ask();
      await settle(tester);
      progress.close();
      await settle(tester);
      expect(find.byType(MasterPassword), findsOneWidget);
      expect(find.text('Backing up', skipOffstage: false), findsNothing);
      SingletonTimer().stopTimer();
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('comes back when other code closes it', (tester) async {
      await start(tester);
      MasterPassword.ask();
      await settle(tester);
      Get.back();
      await settle(tester);
      await settle(tester);
      expect(MasterPassword.isLockVisible, isTrue);
      expect(find.byType(MasterPassword), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('waits for the passcode', (tester) async {
      await start(tester);
      bool? answer;
      bool isDone = false;
      MasterPassword.ask().then((value) => answer = value);
      await settle(tester);
      MasterPassword.waitUntilUnlocked().then((_) => isDone = true);
      await settle(tester);
      expect(isDone, isFalse);
      for (final digit in ['2', '4', '6', '8']) {
        await tester.tap(find.text(digit));
      }
      await settle(tester);
      expect(answer, isTrue);
      expect(isDone, isTrue);
      expect(MasterPassword.isLockVisible, isFalse);
      SingletonTimer().stopTimer();
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('wrong old passcodes on the change screen lock the app',
        (tester) async {
      await start(tester);
      CodeLockString.pas4 = '2468';
      Get.toNamed(AppRoutes.ChangeCodeLockScreen);
      await settle(tester);
      expect(CodeLockString.pas4, isEmpty);
      final fields = tester.widgetList<OTPTextField>(find.byType(OTPTextField));
      expect(fields.length, 3);
      expect(fields.every((field) => field.obscureText), isTrue);

      Future<void> change(String old) async {
        fields.elementAt(0).onChanged!(old);
        fields.elementAt(1).onChanged!('1357');
        fields.elementAt(2).onChanged!('1357');
        Get.find<ChangeCodeLockScreenController>().newPasswordToast(
            tester.element(find.byType(ChangeCodeLockScreen)));
        await settle(tester);
      }

      await change('0000');
      await change('0000');
      expect(LocalData.getPasswordData, '2468');
      expect(LocalData.getFailedAttempts, 2);
      expect(MasterPassword.isLockVisible, isFalse);
      await change('0000');
      expect(LocalData.getRemainingLockoutSeconds(), greaterThan(100));
      expect(MasterPassword.isLockVisible, isTrue);
      expect(LocalData.getPasswordData, '2468');
      Get.delete<MasterPasswordScreenController>(force: true);
      SingletonTimer().stopTimer();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('the right old passcode changes it', (tester) async {
      await start(tester);
      Get.toNamed(AppRoutes.ChangeCodeLockScreen);
      await settle(tester);
      CodeLockString.pas4 = '2468';
      CodeLockString.pas5 = CodeLockString.pas6 = '1357';
      Get.find<ChangeCodeLockScreenController>()
          .newPasswordToast(tester.element(find.byType(ChangeCodeLockScreen)));
      await settle(tester);
      expect(LocalData.getPasswordData, '1357');
      expect(CodeLockString.pas4, isEmpty);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 5));
    });

    test('tries in Autofill and in the app share one count', () async {
      expect(await LocalData.addFailedAttempt(), 2);
      expect(await LocalData.addFailedAttempt(), 1);
      expect(await LocalData.addFailedAttempt(), 0);
      expect(LocalData.getRemainingLockoutSeconds(), greaterThan(100));
    });
  });
}
