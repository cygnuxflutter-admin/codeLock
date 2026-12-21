import 'dart:io';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:flutter/services.dart';

class SecurityService {
  SecurityService._internal();
  static final SecurityService instance = SecurityService._internal();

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

  Future<void> setSecureScreen(bool enabled) async {
    await LocalData.setIsScreenSecurity(enabled);
    if (enabled) {
      await enableSecureScreen();
    } else {
      await disableSecureScreen();
    }
  }
}
