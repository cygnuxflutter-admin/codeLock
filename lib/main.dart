import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'dart:async';

import 'package:code_lock/app/data/services/backup/clear_appdirectory.dart';
import 'package:code_lock/app/data/services/backup/extract_zip.dart';
import 'package:code_lock/firebase_options.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/routes/get_page.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:code_lock/app/core/utils/timer_method.dart';
import 'package:code_lock/app/core/utils/lifecycle.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:code_lock/app/modules/splash/vault_key_error_screen.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';
import 'package:code_lock/app/data/services/config/analytics_service.dart';
import 'package:code_lock/app/data/services/ads/break_observer.dart';
import 'package:code_lock/app/data/services/security/security_service.dart';
import 'package:code_lock/app/data/services/vault/shortcut_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/data/services/security/vault_key_service.dart';
import 'package:code_lock/app/core/widgets/ad_block_gate.dart';
import 'package:code_lock/app/core/widgets/assistant_button.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Intl.defaultLocale = 'en_US';
  final observer = AppLifecycleObserver();
  WidgetsBinding.instance.addObserver(observer);
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint('[Firebase] Already initialized: $e');
  }

  await LocalData.init();
  await recoverInterruptedRestore();
  if (!await VaultKeyService.start()) {
    runApp(const VaultKeyErrorApp());
    return;
  }
  // Older versions left copies of the vault in the app's folder.
  unawaited(deleteFiles());
  unawaited(clearPickedPhotos());
  await AnalyticsService.instance.init();
  if (!Get.isRegistered<AdService>()) {
    Get.put(AdService());
  }
  unawaited(PremiumService.instance.start());
  await SecurityService.instance.init();
  await ShortcutService.instance.init();
  ThemeController.instance.init();

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp])
      .then((_) {
    runApp(MyApp());
  });

  FlutterError.onError = (errorDetails) {
    FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
  };
  LanguageScreenController languageScreenController =
      Get.isRegistered<LanguageScreenController>()
          ? Get.find<LanguageScreenController>()
          : Get.put(LanguageScreenController());
  await languageScreenController.getLanguages();
}

class MyApp extends StatelessWidget {
  MyApp({super.key});

  final SingletonTimer time = SingletonTimer();
  final AssistantButtonObserver _openScreens = AssistantButtonObserver();
  final BreakObserver _breaks = BreakObserver();

  static ThemeData buildTheme() {
    return ThemeController.instance.buildThemeData(
      brightnessOverride: Brightness.light,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeController themeController = ThemeController.instance;

    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => detectOnTap(),
      onPointerMove: (_) => detectOnTap(),
      onPointerUp: (_) => detectOnTap(),
      child: Obx(() {
        themeController.themeVersion.value;
        final ThemeData activeTheme = themeController.buildThemeData();
        return GetMaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Code Lock',
          navigatorObservers: [
            AnalyticsService.routeObserver,
            _openScreens,
            _breaks,
          ],
          theme: themeController.buildThemeData(
            brightnessOverride: Brightness.light,
          ),
          darkTheme: themeController.buildThemeData(
            brightnessOverride: Brightness.dark,
          ),
          themeMode: themeController.flutterThemeMode,
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: TextScaler.linear(themeController.textScale.value),
              ),
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                sized: false,
                value: CodeLockColor.currentSystemUiOverlayStyle,
                child: AnimatedTheme(
                  data: activeTheme,
                  duration: const Duration(milliseconds: 220),
                  child: AdBlockGate(
                    observer: _openScreens,
                    child: AssistantButton(
                      observer: _openScreens,
                      child: child ?? const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            );
          },
          getPages: getpages,
          initialBinding: BindingsBuilder(() {
            Get.lazyPut(() => LanguageScreenController());
          }),
        );
      }),
    );
  }
}
