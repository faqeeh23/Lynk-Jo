// lib/main.dart
// Clean Architecture: Entry point with initialization only

import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kDebugMode, kIsWeb;
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'core/config/firebase_google_auth_config.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'core/router/app_router.dart';
import 'core/providers/theme_provider.dart';
import 'core/providers/connectivity_provider.dart'; // F16
import 'core/services/notification_service.dart'
    show notificationService, firebaseMessagingBackgroundHandler;
import 'core/services/deep_link_service.dart';
import 'core/services/hive_cache_service.dart'; // F16
import 'core/services/offline_queue_service.dart'; // F16
import 'shared/widgets/in_app_notification_overlay.dart';
import 'shared/widgets/offline_banner.dart'; // F16
import 'package:flutter_screenutil/flutter_screenutil.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // 1. Initialize Firebase (hot restart: Dart [Firebase.apps] can be empty while
    // the native default app still exists → [duplicate-app]; treat as success.)
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      debugPrint('✅ Firebase initialized successfully');
    } else {
      debugPrint('ℹ️ Firebase default app already registered');
    }

    if (!kIsWeb) {
      // On Android debug, Firebase Measurement unmarshalls Google Sign-In Activity
      // extras and can throw BadParcelableException (GetSignInIntentRequest). Disabling
      // Analytics in debug avoids that; release keeps Analytics enabled.
      if (defaultTargetPlatform == TargetPlatform.android && kDebugMode) {
        try {
          await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(false);
          debugPrint('ℹ️ Firebase Analytics disabled (Android debug only)');
        } catch (e) {
          debugPrint('⚠️ Firebase Analytics toggle skipped: $e');
        }
      }

      try {
        // Android: native client id from google-services.json. iOS: explicit [clientId]
        // matches GoogleService-Info.plist so the id token audience aligns with Firebase.
        await GoogleSignIn.instance.initialize(
          serverClientId: kGoogleSignInServerClientId,
          clientId: defaultTargetPlatform == TargetPlatform.iOS
              ? kGoogleSignInIOSClientId
              : null,
        );
        debugPrint('✅ Google Sign-In initialized');
      } catch (e) {
        debugPrint('⚠️ Google Sign-In init skipped/failed: $e');
      }
    }

    // Initialize Crashlytics
    FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
    debugPrint('✅ Crashlytics initialized');
  } on FirebaseException catch (e) {
    if (e.code == 'duplicate-app') {
      debugPrint('ℹ️ Firebase already initialized (duplicate-app); continuing');
    } else {
      debugPrint('❌ Firebase initialization error: $e');
    }
  } catch (e) {
    final s = e.toString();
    if (s.contains('duplicate-app')) {
      debugPrint('ℹ️ Firebase already initialized (duplicate-app); continuing');
    } else {
      debugPrint('❌ Firebase initialization error: $e');
    }
  }

  // FCM background isolate entrypoint — register from here only (not from
  // [NotificationService.init]) to avoid duplicate-background-isolate warnings on hot restart.
  if (!kIsWeb) {
    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } catch (e) {
      debugPrint('ℹ️ FCM onBackgroundMessage registration skipped: $e');
    }
  }

  // 2. Initialize Notification Service
  try {
    notificationService.setNavigatorKey(rootNavigatorKey);
    await notificationService.init();
    debugPrint('✅ Notification Service initialized');
  } catch (e) {
    debugPrint("❌ Notification Init Error: $e");
  }

  // 3. Initialize Deep Link Service
  try {
    deepLinkService.setNavigatorKey(rootNavigatorKey);
    await deepLinkService.init();
    debugPrint('✅ Deep Link Service initialized');
  } catch (e) {
    debugPrint("❌ Deep Link Init Error: $e");
  }

  // 4. Initialize Hive Cache (F16: Offline Mode)
  try {
    await HiveCacheService().init();
    debugPrint('✅ Hive Cache initialized');
  } catch (e) {
    debugPrint('❌ Hive Cache init error: $e');
  }

  // 5. Initialize Offline Queue (F16)
  try {
    await OfflineQueueService().init();
    debugPrint('✅ Offline Queue initialized');
  } catch (e) {
    debugPrint('❌ Offline Queue init error: $e');
  }

  // 4. System UI Configuration - Professional touch
  // Make status bar transparent for seamless header integration
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  // Lock orientation to portrait mode (recommended for initial development)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(
    const ProviderScope(
      child: LynkApp(),
    ),
  );
}

class LynkApp extends ConsumerWidget {
  const LynkApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Read router from provider
    final router = ref.watch(routerProvider);
    final themeMode = ref.watch(themeModeProvider);
    // F16: keep connectivity sync notifier alive for the app's lifetime
    ref.watch(connectivitySyncProvider);

    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return MaterialApp.router(
          title: 'Lynk App',
          debugShowCheckedModeBanner: false,

          // Theme Configuration
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,

          // Router Configuration
          routerConfig: router,

          // Localization Configuration (RTL Enforcement)
          locale: const Locale('ar', 'JO'),
          supportedLocales: const [
            Locale('ar', 'JO'),
            Locale('ar'),
            Locale('en'), // Keep English as technical fallback
          ],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],

          // Force RTL Directionality + clamp text scaling for a11y safety.
          // Min 1.0: never shrink below design size.
          // Max 1.3: allow large-type users to benefit without breaking layouts.
          builder: (context, child) {
            final clamped = MediaQuery.of(context).copyWith(
              textScaler: MediaQuery.textScalerOf(context).clamp(
                minScaleFactor: 1.0,
                maxScaleFactor: 1.3,
              ),
            );
            return MediaQuery(
              data: clamped,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: OfflineBanner(
                  // F16
                  child: InAppNotificationOverlay(
                    key: inAppNotificationKey,
                    child: child!,
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }
}
