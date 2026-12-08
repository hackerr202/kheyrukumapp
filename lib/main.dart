import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'core/localization/app_localizations.dart';
import 'core/localization/locale_notifier.dart';
import 'core/routes/app_routes.dart';
import 'core/services/auth_session_service.dart';
import 'core/services/connectivity_service.dart';
import 'core/services/local_storage_service.dart';
import 'core/services/push_notification_service.dart';
import 'core/services/supabase_service.dart';
import 'core/theme/app_theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Only fast local disk & OS interface checks block runApp() (~10ms total).
  await Future.wait([
    LocalStorageService.instance.initialize().catchError((e) {
      debugPrint('[main] LocalStorage initialization note: $e');
    }),
    ConnectivityService.instance.initialize().catchError((e) {
      debugPrint('[main] Connectivity initialization note: $e');
    }),
    AppTheme.loadSavedTheme().catchError((e) {
      debugPrint('[main] Theme load note: $e');
    }),
    LocaleNotifier.instance.loadSavedLocale().catchError((e) {
      debugPrint('[main] Locale load note: $e');
    }),
  ]);

  // Restore last signed-in user profile strictly from disk so cold start
  // navigates straight to Dashboard even offline or on slow networks.
  try {
    await AuthSessionService.instance.loadCachedProfileForLastUser();
  } catch (e) {
    debugPrint('[main] Cached profile restore note: $e');
  }

  // Never block startup on Supabase/Firebase when offline; cap online pre-warm.
  if (ConnectivityService.instance.isOnline) {
    try {
      await SupabaseService.initialize()
          .timeout(const Duration(milliseconds: 350), onTimeout: () {});
    } catch (e) {
      debugPrint('[main] Supabase pre-warm note: $e');
    }
  } else {
    unawaited(SupabaseService.initialize());
  }

  runApp(const KheyrukumApp());
  unawaited(_initBackgroundServices());
}

Future<void> _initBackgroundServices() async {
  if (!kIsWeb) {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    } catch (e) {
      debugPrint('[main] Firebase background init note: $e');
    }
  }

  try {
    await PushNotificationService.instance.initialize();
  } catch (e) {
    debugPrint('[main] Push notification background init note: $e');
  }
}

class KheyrukumApp extends StatelessWidget {
  const KheyrukumApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AppTheme.themeModeNotifier,
      builder: (context, themeMode, _) {
        return ValueListenableBuilder<Locale>(
          valueListenable: LocaleNotifier.instance,
          builder: (context, appLocale, _) {
            return MaterialApp(
              navigatorKey: AppRoutes.navigatorKey,
              title: 'Kheyrukum - خيركم',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.themeFor(Brightness.light, appLocale),
              darkTheme: AppTheme.themeFor(Brightness.dark, appLocale),
              themeMode: themeMode,
              locale: appLocale,
              supportedLocales: const [
                Locale('en'),
                Locale('ar'),
                Locale('am'),
              ],
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
                FallbackMaterialLocalizationsDelegate(),
                FallbackCupertinoLocalizationsDelegate(),
              ],
              builder: (context, child) {
                final isDark = Theme.of(context).brightness == Brightness.dark;
                return AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness:
                        isDark ? Brightness.light : Brightness.dark,
                    statusBarBrightness:
                        isDark ? Brightness.dark : Brightness.light,
                    systemNavigationBarColor: Colors.transparent,
                    systemNavigationBarIconBrightness:
                        isDark ? Brightness.light : Brightness.dark,
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              initialRoute: AppRoutes.splash,
              routes: AppRoutes.routes,
            );
          },
        );
      },
    );
  }
}
