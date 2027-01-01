import 'package:get/get.dart';
import 'dart:io';
import 'dart:typed_data';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/network_log.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

import 'package:code_lock/app/data/services/backup/backup_zip.dart';
import 'package:code_lock/app/data/services/backup/clear_appdirectory.dart';
import 'package:code_lock/app/data/services/backup/extract_zip.dart';
import 'package:code_lock/app/data/services/backup/restore_check.dart';

/// What to tell the user when Google Drive did not do what was asked.
class DriveProblem implements Exception {
  const DriveProblem(this.message);

  final String message;

  static String textFor(Object error) {
    if (error is DriveProblem) return error.message;
    if (error is RestoreProblem) return error.message;
    if (error is String) return error;
    final text = '$error';
    if (text.contains(RegExp(r'ApiException: 10\b')) ||
        text.contains('has not been used in project') ||
        text.contains('Access Not Configured')) {
      return 'Google Drive backup is not set up for this version of the app. '
          'Use Export Backup File instead.';
    }
    if (text.contains('insufficient authentication scopes') ||
        text.contains('insufficientPermissions')) {
      return 'CodeLock is not allowed to save in your Google Drive. Try again '
          'and allow it when Google asks.';
    }
    if (text.contains('SocketException') ||
        text.contains('Failed host lookup') ||
        text.contains('ClientException') ||
        text.contains('network_error')) {
      return 'Google Drive could not be reached. Check the internet and try '
          'again.';
    }
    return text;
  }

  @override
  String toString() => message;
}

abstract class LoginCallBack {
  void loginDone(GoogleSignInAccount account);
}

class DriveBackUP {
  /// LoginCallBack? loginCallBack;

  void backup({
    required String password,
    required void Function() done,
    required void Function(Object err) error,
  }) async {
    try {
      GoogleSignInAccount? account = await _signInGoogle();
      if (account == null) {
        error("Sign-in cancelled or failed");
        return;
      }
      await createZipFile(password: password);
      drive.DriveApi? driveApi = await _getDriveApi(account);
      if (driveApi == null) {
        error("Failed to connect to Google Drive");
        return;
      }
      Directory directory = await getApplicationDocumentsDirectory();
      String file = join(directory.path, 'backup.zip');
      await _uploadDriveFile(
        driveApi: driveApi,
        file: File(file),
      );
      done();
    } catch (exception) {
      error(exception);
    } finally {
      await deleteFiles();
    }
  }

  void restore({
    required void Function(String message) done,
    required String id,
    required Future<Uint8List?> Function(Uint8List bytes) open,
    required Future<bool> Function(RestoreChange change) confirm,
    void Function(Object err)? error,
  }) async {
    try {
      GoogleSignInAccount? account = await _signInGoogle();
      if (account == null) {
        if (error != null) error("Sign-in cancelled or failed");
        return;
      }
      drive.DriveApi? driveApi = await _getDriveApi(account);
      if (driveApi == null) {
        if (error != null) error("Failed to connect to Google Drive");
        return;
      }
      final value = await _getDriveFile(driveApi, id);
      if (value == null) {
        if (error != null) error("File not found on Google Drive");
        return;
      }
      Directory directory = await getApplicationDocumentsDirectory();
      String file = join(directory.path, 'restore.zip');
      File fileExist = File(file);
      if (await fileExist.exists()) {
        await fileExist.delete();
      }
      await _restoreDriveFile(
        driveApi: driveApi,
        driveFile: value,
        targetLocalPath: file,
      );
      final opened = await open(await fileExist.readAsBytes());
      if (opened == null) {
        if (error != null) {
          error("Restore was cancelled. Your vault was not changed.");
        }
        return;
      }
      await fileExist.writeAsBytes(opened);
      done(await extractZipFile(confirm: confirm));
    } catch (exception) {
      if (error != null) error(exception);
    } finally {
      await deleteFiles();
    }
  }

  /// Every backup in Drive. Throws when they could not be read, so that this
  /// never looks like having no backups.
  Future<List<drive.File>> getAll() async =>
      await _getAllDriveBackup(await _connect()) ?? [];

  Future<drive.DriveApi> _connect() async {
    final account = await _signInGoogle();
    final driveApi = account == null ? null : await _getDriveApi(account);
    if (driveApi == null) {
      throw const DriveProblem('You are not signed in to Google Drive.');
    }
    return driveApi;
  }

  /// Saves the newest Drive backup to [path] without touching the vault.
  /// Returns null when there is no backup or sign-in was cancelled.
  Future<drive.File?> downloadLatestTo(String path) async {
    final account = await _signInGoogle();
    if (account == null) return null;
    final driveApi = await _getDriveApi(account);
    if (driveApi == null) return null;
    final files = await _getAllDriveBackup(driveApi) ?? [];
    if (files.isEmpty) return null;
    final oldest = DateTime.fromMillisecondsSinceEpoch(0);
    files.sort((a, b) =>
        (b.modifiedTime ?? oldest).compareTo(a.modifiedTime ?? oldest));
    await _restoreDriveFile(
      driveApi: driveApi,
      driveFile: files.first,
      targetLocalPath: path,
    );
    return files.first;
  }

  /// Throws when the backup is still in Drive.
  Future<void> deleteFile(String id) async =>
      _deleteDriveFile(await _connect(), id);

  void signOut() async => await _signOut();

  /// sign in with google
  Future<GoogleSignInAccount?> _signInGoogle() async {
    AdService.to.isIntentSuppressed = true;
    try {
      GoogleSignIn googleSignIn = GoogleSignIn(
        scopes: [
          drive.DriveApi.driveAppdataScope,
        ],
      );

      return await googleSignIn.signInSilently() ??
          await googleSignIn.signIn();
    } catch (exception) {
      rethrow;
    } finally {
      Future.delayed(const Duration(seconds: 2), () {
        if (Get.isRegistered<AdService>()) {
          AdService.to.isIntentSuppressed = false;
        }
      });
    }
  }

  ///sign out from google
  Future<void> _signOut() async {
    try {
      GoogleSignIn googleSignIn = GoogleSignIn();
      await googleSignIn.signOut();
    } catch (_) {}
  }

  ///get google drive client
  Future<drive.DriveApi?> _getDriveApi(GoogleSignInAccount googleUser) async {
    drive.DriveApi? driveApi;
    NetworkLog.record(NetworkUse.drive);
    Map<String, String> headers = await googleUser.authHeaders;
    GoogleAuthClient client = GoogleAuthClient(headers);
    driveApi = drive.DriveApi(client);
    return driveApi;
  }

  ///get all drive backups
  Future<List<drive.File>?> _getAllDriveBackup(drive.DriveApi driveApi) async {
    drive.FileList? fileList;
    fileList = await driveApi.files.list(
      spaces: 'appDataFolder',
      $fields: 'files(id, name, modifiedTime, size)',
    );
    return fileList.files;
  }

  ///upload drive file
  Future<void> _uploadDriveFile({
    required drive.DriveApi driveApi,
    required File file,
  }) async {
    drive.File fileToUpload = drive.File();
    var fileData = file.openRead();
    var media = drive.Media(fileData, await file.length());
    fileToUpload.parents = ["appDataFolder"];
    fileToUpload.name = "backup.zip";
    await driveApi.files.create(
      fileToUpload,
      uploadMedia: media,
    );
  }

  ///get drive file
  Future<drive.File?> _getDriveFile(
      drive.DriveApi driveApi, String fileId) async {
    drive.File? driveFile;
    driveFile = await driveApi.files.get(
      fileId,
      $fields: 'id, name, modifiedTime, size',
    ) as drive.File;
    return driveFile;
  }

  ///restore drive file
  Future<void> _restoreDriveFile({
    required drive.DriveApi driveApi,
    required drive.File driveFile,
    required String targetLocalPath,
  }) async {
    drive.Media media = await driveApi.files.get(
      driveFile.id!,
      downloadOptions: drive.DownloadOptions.fullMedia,
    ) as drive.Media;
    List<int> dataStore = [];
    await media.stream.listen((data) {
      dataStore.insertAll(dataStore.length, data);
    }).asFuture();
    File targetFile = File(targetLocalPath);
    await targetFile.writeAsBytes(dataStore);
  }

  ///delete drive file
  Future<void> _deleteDriveFile(drive.DriveApi driveApi, String fileId) async {
    await driveApi.files.delete(fileId);
  }
}

class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    return _client.send(request..headers.addAll(_headers));
  }
}
