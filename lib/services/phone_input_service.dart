import 'dart:async';
import 'dart:io';

import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/services/ad_service.dart';
import 'package:code_lock/services/record_reader.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:image_picker/image_picker.dart';

/// The vault stayed locked for so long that the result was thrown away.
class LockedTooLong implements Exception {
  const LockedTooLong();
}

/// Text from a photo or from the user's voice.
///
/// Photos are read by a reader inside the app. Voice goes to the speech service
/// of the phone, which CodeLock does not control. Nothing here is saved or
/// logged.
class PhoneInputService {
  PhoneInputService._();
  static final PhoneInputService instance = PhoneInputService._();

  static const MethodChannel _channel =
      MethodChannel('com.neev.codelock/input');

  /// The lines on a photo, or null when the user picked none. The app's copy of
  /// the photo is deleted, whatever happens.
  Future<List<TextLine>?> readPhoto({required bool fromCamera}) async {
    final photo = await _outsideTheApp(() => ImagePicker().pickImage(
        source: fromCamera ? ImageSource.camera : ImageSource.gallery));
    if (photo == null) return null;
    List<Map>? lines;
    try {
      lines = await _channel
          .invokeListMethod<Map>('readPhoto', {'path': photo.path});
    } finally {
      try {
        await File(photo.path).delete();
      } catch (_) {}
    }
    if (!await _isUnlocked()) {
      lines = null;
      await MasterPassword.waitUntilUnlocked();
      throw const LockedTooLong();
    }
    return [
      for (final line in lines ?? const <Map>[])
        TextLine(
          line['text'] as String,
          left: (line['left'] as num).toDouble(),
          top: (line['top'] as num).toDouble(),
          right: (line['right'] as num).toDouble(),
          bottom: (line['bottom'] as num).toDouble(),
        ),
    ];
  }

  /// What the user said, or null when they cancelled or nothing was heard.
  Future<String?> listen() async {
    var words =
        await _outsideTheApp(() => _channel.invokeMethod<String>('listen'));
    if (words != null && !await _isUnlocked()) {
      words = null;
      await MasterPassword.waitUntilUnlocked();
      throw const LockedTooLong();
    }
    return words;
  }

  /// The vault often locks while the camera is open. The result then waits here,
  /// off every screen, until the user unlocks. After two minutes it is dropped.
  Future<bool> _isUnlocked() async {
    // The lock appears a moment after the app comes back.
    await Future.delayed(const Duration(milliseconds: 400));
    try {
      await MasterPassword.waitUntilUnlocked()
          .timeout(const Duration(minutes: 2));
      return true;
    } on TimeoutException {
      return false;
    }
  }

  /// The camera and speech windows belong to the user's task, so coming back
  /// from them does not lock the vault, unless it took long.
  Future<T> _outsideTheApp<T>(Future<T> Function() open) async {
    final ads = Get.isRegistered<AdService>() ? AdService.to : null;
    ads?.isIntentSuppressed = true;
    try {
      return await open();
    } finally {
      Future.delayed(
          const Duration(seconds: 1), () => ads?.isIntentSuppressed = false);
    }
  }
}
