import 'dart:io';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:flutter/services.dart';

class SecurityService {
  SecurityService._internal();
  static final SecurityService instance = SecurityService._internal();

  /// The part of the screen, in real pixels, where a pull from the edge belongs
  /// to the app and is not the Back gesture of Android. Null for none.
  static Future<void> keepBackGestureOff(Rect? area) async {
    try {
      await _channel.invokeMethod('keepBackGestureOff', [
        if (area != null)
          for (final side in [area.left, area.top, area.right, area.bottom])
            side.round(),
      ]);
    } catch (_) {
      // Other systems have no such gesture.
    }
  }

  static const MethodChannel _channel =
      MethodChannel('com.neev.codelock/security');

  Future<void> init() async {
    if (Platform.isAndroid) {
      if (LocalData.getIsScreenSecurity) {
        await enableSecureScreen();
      } else {
        await disableSecureScreen();
      }
    }
  }

  Future<void> enableSecureScreen() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('enableSecureScreen');
    } catch (_) {}
  }

  Future<void> disableSecureScreen() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('disableSecureScreen');
    } catch (_) {}
  }

  /// What the phone's own unlock window will ask for: "face", "fingerprint" or
  /// both. "faceMaybe" is a phone with face unlock that does not offer it to
  /// this app now. Empty when the phone does not say.
  Future<List<String>> unlockTypes() async {
    try {
      return await _channel.invokeListMethod<String>('unlockTypes') ?? const [];
    } catch (_) {
      return const [];
    }
  }

  /// How long the whole app, ads included, was off the screen since the last
  /// call. Null when the phone cannot tell.
  Future<Duration?> takeTimeAway() async {
    try {
      final millis = await _channel.invokeMethod<int>('takeTimeAway');
      return millis == null ? null : Duration(milliseconds: millis);
    } catch (_) {
      return null;
    }
  }

  /// Bytes CodeLock sent and received in the last [days] days, as counted by
  /// Android. Null when the phone does not report it.
  Future<int?> ownDataUsage({int days = 7}) async {
    try {
      return await _channel.invokeMethod<int>('ownDataUsage', {'days': days});
    } catch (_) {
      return null;
    }
  }

  Future<void> setSecureScreen(bool enabled) async {
    await LocalData.setIsScreenSecurity(enabled);
    if (enabled) {
      await enableSecureScreen();
    } else {
      await disableSecureScreen();
    }
  }
}
