import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'screens/home_screen.dart';
import 'utils/ad_helper.dart';
import 'utils/app_settings.dart';
import 'utils/app_theme.dart';
import 'utils/responsive.dart';
// import 'utils/iap_service.dart'; // Disabled for ad-only launch; re-enable when adding IAP
import 'utils/remote_config_service.dart';
import 'firebase_options.dart';
import 'package:provider/provider.dart';
import 'providers/saved_calculations_provider.dart';

Future<void> main() async {
  // Required for Firebase and plugins
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Send all Flutter framework errors to Crashlytics
  FlutterError.onError =
      FirebaseCrashlytics.instance.recordFlutterFatalError;

  // Send all uncaught asynchronous errors to Crashlytics
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };

  // Load persisted settings and premium status from local storage before showing UI
  await AppSettings.instance.loadPremiumStatus();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => SavedCalculationsProvider()),
      ],
      child: const FinCalcApp(),
    ),
  );

  // Initialize network/SDK services in the background so cold start never stalls
  unawaited(_initBackgroundServices());
}

Future<void> _initBackgroundServices() async {
  // Initialize AdMob SDK
  try {
    await MobileAds.instance.initialize();
    // Only register test device in debug builds to prevent invalid traffic bans
    if (kDebugMode) {
      final configuration = RequestConfiguration(
        testDeviceIds: const ["ACDE6C26ACF49DF92BD048225A3E6966"],
      );
      await MobileAds.instance.updateRequestConfiguration(configuration);
    }
    AdHelper.markInitialized();
  } catch (e, stack) {
    debugPrint('AdMob initialization failed — $e');
    FirebaseCrashlytics.instance.recordError(e, stack, fatal: false);
  }

  // IAP is disabled for now (ad-only launch). Re-enable when adding in-app purchases.
  // try {
  //   await IAPService.instance.initialize();
  // } catch (e, stack) {
  //   debugPrint('IAP initialization failed — $e');
  //   FirebaseCrashlytics.instance.recordError(e, stack, fatal: false);
  // }

  // Initialize Remote Config (uses defaults immediately, fetches with short timeout)
  try {
    await RemoteConfigService.instance.initialize();
  } catch (e, stack) {
    debugPrint('Remote Config initialization failed — $e');
    FirebaseCrashlytics.instance.recordError(e, stack, fatal: false);
  }
}

class FinCalcApp extends StatelessWidget {
  const FinCalcApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = AppSettings.instance;
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: settings.themeMode,
      builder: (_, mode, __) => ValueListenableBuilder<String>(
        valueListenable: settings.language,
        builder: (_, lang, __) => MaterialApp(
          title: 'Financial Calculator',
          debugShowCheckedModeBanner: false,
          themeMode: mode,

          // Locale
          locale: AppSettings.localeMap[lang],
          supportedLocales: AppSettings.localeMap.values.toList(),
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          builder: (context, child) =>
              Responsive.applyGlobal(context, child ?? const SizedBox.shrink()),
          home: const HomeScreen(),
        ),
      ),
    );
  }
}