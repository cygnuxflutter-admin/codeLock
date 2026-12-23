import 'dart:io';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/network_log.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';

import 'backup_zip.dart';
import 'clear_appdirectory.dart';
import 'extract_zip.dart';

abstract class LoginCallBack {
  void loginDone(GoogleSignInAccount account);
}

class DriveBackUP {
  /// LoginCallBack? loginCallBack;

  void backup({
    required void Function() done,
    required void Function(Object err) error,
  }) async {
    try {
      GoogleSignInAccount? account = await _signInGoogle();
      if (account == null) {
        error("Sign-in cancelled or failed");
        return;
      }
      await createZipFile();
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
      done(await extractZipFile());
    } catch (exception) {
      if (error != null) error(exception);
    }
  }

  Future<List<drive.File>> getAll() async {
    try {
      GoogleSignInAccount? account = await _signInGoogle();
      if (account == null) return [];
      drive.DriveApi? driveApi = await _getDriveApi(account);
      if (driveApi == null) return [];
      List<drive.File>? files = await _getAllDriveBackup(driveApi);
      if (files == null) return [];
      return files;
    } catch (e) {
      return [];
    }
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

  Future<void> deleteFile(String id) async {
    try {
      GoogleSignInAccount? account = await _signInGoogle();
      if (account == null) return;
      drive.DriveApi? driveApi = await _getDriveApi(account);
      if (driveApi == null) return;
      await _deleteDriveFile(driveApi, id);
    } catch (_) {}
  }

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
        AdService.to.isIntentSuppressed = false;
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
    try {
      Map<String, String> headers = await googleUser.authHeaders;
      GoogleAuthClient client = GoogleAuthClient(headers);
      driveApi = drive.DriveApi(client);
    } catch (exception, stack) {
      throw [exception, stack];
    }
    return driveApi;
  }

  ///get all drive backups
  Future<List<drive.File>?> _getAllDriveBackup(drive.DriveApi driveApi) async {
    drive.FileList? fileList;
    try {
      fileList = await driveApi.files.list(
        spaces: 'appDataFolder',
        $fields: 'files(id, name, modifiedTime, size)',
      );
    } catch (exception, stack) {
      throw [exception, stack];
    }
    return fileList.files;
  }

  ///upload drive file
  Future<void> _uploadDriveFile({
    required drive.DriveApi driveApi,
    required File file,
  }) async {
    try {
      drive.File fileToUpload = drive.File();
      var fileData = file.openRead();
      var media = drive.Media(fileData, await file.length());
      fileToUpload.parents = ["appDataFolder"];
      fileToUpload.name = "backup.zip";
      await driveApi.files.create(
        fileToUpload,
        uploadMedia: media,
      );
    } catch (exception, stack) {
      throw [exception, stack];
    }
  }

  ///get drive file
  Future<drive.File?> _getDriveFile(
      drive.DriveApi driveApi, String fileId) async {
    drive.File? driveFile;
    try {
      driveFile = await driveApi.files.get(
        fileId,
        $fields: 'id, name, modifiedTime, size',
      ) as drive.File;
    } catch (exception, stack) {
      throw [exception, stack];
    }
    return driveFile;
  }

  ///restore drive file
  Future<void> _restoreDriveFile({
    required drive.DriveApi driveApi,
    required drive.File driveFile,
    required String targetLocalPath,
  }) async {
    try {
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
    } catch (exception, stack) {
      throw [exception, stack];
    }
  }

  ///delete drive file
  Future<void> _deleteDriveFile(drive.DriveApi driveApi, String fileId) async {
    try {
      await driveApi.files.delete(fileId);
    } catch (exception, stack) {
      throw [exception, stack];
    }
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
