import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/backup/backup_lock.dart';
import 'package:code_lock/app/data/services/backup/google_drive_back_up.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
// ignore: depend_on_referenced_packages
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _Ads extends AdService {
  // Nothing here shows ads.
  @override
  // ignore: must_call_super
  void onInit() {}
}

class _SignIn extends GoogleSignInPlatform {
  Object? problem;

  @override
  Future<void> initWithParams(SignInInitParameters params) async {}

  @override
  Future<GoogleSignInUserData?> signInSilently() async => null;

  @override
  Future<GoogleSignInUserData?> signIn() async {
    if (problem != null) throw problem!;
    return GoogleSignInUserData(email: 'test@example.com', id: '1');
  }

  @override
  Future<GoogleSignInTokenData> getTokens(
          {required String email, bool? shouldRecoverAuth}) async =>
      GoogleSignInTokenData(accessToken: 'token');
}

/// Keeps files the way Google Drive does.
class _Drive {
  final Map<String, Uint8List> files = {};

  Future<http.Response> answer(http.Request request) async {
    expect(request.headers['Authorization'], 'Bearer token');
    http.Response json(Object body) => http.Response(jsonEncode(body), 200,
        headers: {'content-type': 'application/json'});
    Map<String, Object> about(String id) => {
          'id': id,
          'name': 'backup.zip',
          'size': '${files[id]!.length}',
          'modifiedTime':
              DateTime.utc(2026, 1, 1 + files.keys.toList().indexOf(id))
                  .toIso8601String(),
        };
    final id = request.url.pathSegments.last;
    if (request.method == 'POST') {
      final body = latin1.decode(request.bodyBytes);
      expect(body, contains('appDataFolder'));
      final file = RegExp(
              r'content-transfer-encoding: base64\r\n\r\n([A-Za-z0-9+/=]+)',
              caseSensitive: false)
          .firstMatch(body)!;
      final newId = 'file${files.length + 1}';
      files[newId] = base64Decode(file[1]!);
      return json(about(newId));
    }
    if (request.method == 'DELETE') {
      files.remove(id);
      return http.Response('', 204);
    }
    if (id == 'files') {
      expect(request.url.queryParameters['spaces'], 'appDataFolder');
      return json({
        'files': [for (final id in files.keys) about(id)],
      });
    }
    return request.url.queryParameters['alt'] == 'media'
        ? http.Response.bytes(files[id]!, 200,
            headers: {'content-type': 'application/zip'})
        : json(about(id));
  }
}

/// Backs up to a stand-in for Google Drive and restores from it, on a real
/// SQLite database.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  sqfliteFfiInit();
  databaseFactory = databaseFactoryFfi;

  late Directory folder;
  late _SignIn signIn;
  late _Drive drive;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await LocalData.init();
    BackupLock.rounds = 10;
    Get.put<AdService>(_Ads());
    GoogleSignInPlatform.instance = signIn = _SignIn();
    drive = _Drive();
    folder = await Directory.systemTemp.createTemp('vault');
    await Directory('${folder.path}/app_data').create();
    await Directory('${folder.path}/cache').create();
    await File('assets/Pocket.sqlite')
        .copy('${folder.path}/app_data/Pocket.sqlite');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/path_provider'),
      (call) async => call.method == 'getTemporaryDirectory'
          ? '${folder.path}/cache'
          : folder.path,
    );
  });

  tearDown(() async {
    await DataBaseHelper().close();
    await Get.deleteAll(force: true);
    await folder.delete(recursive: true);
  });

  Future<T> online<T>(Future<T> Function() work) async {
    try {
      return await http.runWithClient(
          work, () => MockClient((request) => drive.answer(request)));
    } finally {
      // The app deletes its own copies just after it reports the result.
      await Future.delayed(const Duration(milliseconds: 200));
    }
  }

  Future<void> backup() => online(() {
        final result = Completer<void>();
        DriveBackUP().backup(
          password: 'my backup',
          done: result.complete,
          error: result.completeError,
        );
        return result.future;
      });

  Future<String> restore(String id, {bool answer = true}) => online(() {
        final result = Completer<String>();
        DriveBackUP().restore(
          id: id,
          open: (bytes) => BackupLock.unlock(bytes, 'my backup'),
          confirm: (_) async => answer,
          done: result.complete,
          error: result.completeError,
        );
        return result.future;
      });

  Future<void> add(String id) async =>
      (await DataBaseHelper().dataBase).insert(Tables.titles, {
        'CAT_ID': 'c',
        'TITLE_ID': id,
        'TITLE_NAME': 'Record $id',
        'OPENED_COUNT': '0',
      });

  Future<List<String>> ids() async => [
        for (final row
            in await (await DataBaseHelper().dataBase).query(Tables.titles))
          '${row['TITLE_ID']}',
      ];

  test('backs up to Drive, lists, restores and deletes', () async {
    await add('1');
    await backup();
    await add('2');
    await backup();
    expect(BackupLock.isLocked(drive.files['file1']!), isTrue);
    expect((await online(DriveBackUP().getAll)).map((file) => file.id),
        ['file1', 'file2']);
    expect(File('${folder.path}/backup.zip').existsSync(), isFalse);

    expect(await restore('file2'), contains('Nothing was changed'));
    await expectLater(restore('file1', answer: false), throwsA(anything));
    expect(await ids(), ['1', '2']);
    expect(await restore('file1'), 'Backup restored.');
    expect(await ids(), ['1']);
    expect(await restore('file2'), 'Backup restored.');
    expect(await ids(), ['1', '2']);

    await online(() => DriveBackUP().deleteFile('file1'));
    expect(drive.files.keys, ['file2']);
  });

  test('a sign-in that is not set up is explained, and nothing is uploaded',
      () async {
    await add('1');
    signIn.problem = PlatformException(
        code: 'sign_in_failed',
        message: 'com.google.android.gms.common.api.ApiException: 10: ');
    Object? problem;
    try {
      await backup();
    } catch (error) {
      problem = error;
    }
    expect(DriveProblem.textFor(problem!), contains('not set up'));
    expect(drive.files, isEmpty);
    expect(await ids(), ['1']);
  });
}
