import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class ShortcutAction {
  static const String quickAdd = 'quick_add';
  static const String live2fa = 'live_2fa';
  static const String quickIds = 'quick_ids';
  static const String passwordGen = 'password_gen';
}

/// Coordinates Android App Icon Long-Press Shortcuts, Home Screen Widget
/// actions/stats, and Android Autofill Service status & settings prompts.
class ShortcutService {
  ShortcutService._internal();
  static final ShortcutService instance = ShortcutService._internal();

  static const MethodChannel _shortcutsChannel =
      MethodChannel('com.neev.codelock/shortcuts');
  static const MethodChannel _autofillChannel =
      MethodChannel('com.neev.codelock/autofill');

  String? _pendingAction;
  bool _initialized = false;
  VoidCallback? onPendingActionReceived;

  String? get pendingAction => _pendingAction;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    _shortcutsChannel.setMethodCallHandler((call) async {
      if (call.method == 'onShortcutAction') {
        final action = call.arguments?.toString().trim();
        if (action != null && action.isNotEmpty) {
          queueAction(action);
        }
      }
    });

    try {
      final initial =
          await _shortcutsChannel.invokeMethod<String>('getInitialShortcutAction');
      if (initial != null && initial.trim().isNotEmpty) {
        queueAction(initial.trim());
      }
    } on MissingPluginException {
      // Ignored in tests and unsupported platforms.
    } catch (e) {
      debugPrint('ShortcutService.init error: $e');
    }
  }

  void queueAction(String? action) {
    final cleaned = action?.trim();
    if (cleaned == null || cleaned.isEmpty) return;
    _pendingAction = cleaned;
    onPendingActionReceived?.call();
  }

  String? consumePendingAction() {
    final action = _pendingAction;
    _pendingAction = null;
    return action;
  }

  Future<void> updateWidgetStats({
    required int totalRecords,
    required int healthScore,
    required int totpCount,
  }) async {
    try {
      await _shortcutsChannel.invokeMethod('updateWidgetStats', {
        'totalRecords': totalRecords,
        'healthScore': healthScore,
        'totpCount': totpCount,
      });
    } on MissingPluginException {
      // Ignored in tests and unsupported platforms.
    } catch (e) {
      debugPrint('ShortcutService.updateWidgetStats error: $e');
    }
  }

  Future<bool> isAutofillSupported() async {
    try {
      return await _autofillChannel.invokeMethod<bool>('isAutofillSupported') ??
          false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isAutofillEnabled() async {
    try {
      return await _autofillChannel.invokeMethod<bool>('isAutofillEnabled') ??
          false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> openAutofillSettings() async {
    try {
      return await _autofillChannel
              .invokeMethod<bool>('openAutofillSettings') ??
          false;
    } on MissingPluginException {
      return false;
    } catch (_) {
      return false;
    }
  }

  @visibleForTesting
  void resetForTesting() {
    _pendingAction = null;
    onPendingActionReceived = null;
  }
}
