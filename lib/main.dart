import 'package:flutter/foundation.dart' show kDebugMode, PlatformDispatcher;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vd_gem/presentation/pages/auth/forgot_password_page.dart';
import 'package:vd_gem/presentation/pages/auth/reset_password_otp_page.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:vd_gem/presentation/pages/splash_page.dart';
import 'package:vd_gem/presentation/pages/main_navigation_page.dart';
import 'package:vd_gem/presentation/pages/auth/signup_page.dart';
import 'package:vd_gem/presentation/pages/auth/login_page.dart';
import 'dart:async';
import 'package:vd_gem/presentation/widgets/error_state_widget.dart';

import 'package:vd_gem/presentation/pages/profile_page.dart';
import 'package:vd_gem/presentation/pages/legal/privacy_policy_page.dart';
import 'package:vd_gem/presentation/pages/legal/terms_conditions_page.dart';
import 'package:vd_gem/core/api/api_client.dart';
import 'package:vd_gem/core/services/localization_service.dart';
import 'package:vd_gem/core/services/api_language_sync_service.dart';
import 'package:vd_gem/core/services/preload_service.dart';
import 'package:vd_gem/core/services/connectivity_service.dart';
import 'package:vd_gem/core/services/fcm_service.dart';
import 'package:vd_gem/core/utils/responsive.dart';
import 'package:vd_gem/generated/l10n/app_localizations.dart';
import 'package:vd_gem/firebase_options.dart';
import 'package:vd_gem/core/utils/l10n_helper.dart';

// GlobalKey pour pouvoir naviguer depuis les services
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Handler pour les messages Firebase en background
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await firebaseMessagingBackgroundHandler(message);
}

void main() async {
  runZonedGuarded<Future<void>>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // Initialize Firebase
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Crashlytics : collecte désactivée en debug pour ne pas polluer la
      // console Firebase avec les erreurs de développement.
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
        !kDebugMode,
      );

      // Erreurs du framework Flutter (build, layout, rendu)
      FlutterError.onError = (FlutterErrorDetails details) {
        FlutterError.dumpErrorToConsole(details);
        FirebaseCrashlytics.instance.recordFlutterError(details);
      };

      // Erreurs asynchrones remontées par le moteur, hors de la zone
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };

      // Customize Error Widget (Replace Red/Grey Screen)
      ErrorWidget.builder = (FlutterErrorDetails details) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            // Écran construit hors des délégués de localisation :
            // traductions de la langue courante via currentL10n().
            body: ErrorStateWidget.generic(
              title: currentL10n().errorGenericTitle,
              message: currentL10n().errorCrashMessage,
            ),
          ),
        );
      };

      // Configure Firebase Messaging background handler
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      // Seules les initialisations LOCALES et rapides se font avant runApp.
      // Tout ce qui touche au réseau (utilisateur anonyme, favoris) ou à une
      // fenêtre système (permission de notifications) est fait ensuite depuis
      // SplashPage via AppStartup, avec des délais maximum : une connexion
      // lente ou absente ne doit jamais bloquer l'ouverture de l'app.

      // 1. Initialize LocalizationService FIRST (to load saved language)
      await LocalizationService().initialize();

      // 2. Initialize ApiClient AFTER localization (so it gets correct headers)
      ApiClient().init();

      // 3. Initialize API-UI language synchronization
      ApiLanguageSyncService().initialize();

      // 4. Force initial language sync (should be redundant now but keep it)
      ApiClient().updateLanguageHeader();

      // 5. Initialize simple connectivity service (lecture locale de l'état réseau)
      await ConnectivityService().initialize();

      // 6. Initialize preloading service (le préchargement réseau démarre
      //    après un délai, sans bloquer)
      PreloadService().initialize();

      runApp(const ProviderScope(child: VdGemApp()));
    },
    (error, stack) {
      // Erreurs Dart asynchrones non interceptées dans la zone
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    },
    // Filet de sécurité : en release, tout print() restant (code de l'app ou
    // plugin) est ignoré, pour ne rien exposer dans adb logcat / la console.
    // Pour logger en développement, utiliser logDebug() (core/utils/app_logger.dart).
    zoneSpecification: ZoneSpecification(
      print: (self, parent, zone, line) {
        if (kDebugMode) parent.print(zone, line);
      },
    ),
  );
}

class VdGemApp extends StatelessWidget {
  const VdGemApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: LocalizationService(),
      builder: (context, child) {
        // Initialiser la responsivité dès le premier build
        return Builder(
          builder: (context) {
            Responsive.init(context);
            return _buildApp(context);
          },
        );
      },
    );
  }

  Widget _buildApp(BuildContext context) {
    final localizationService = LocalizationService();

    return MaterialApp(
      title: 'Visit Djibouti',
      debugShowCheckedModeBanner: false,
      navigatorKey: navigatorKey, // Ajouter la clé globale
      // Localisation configuration
      locale: localizationService.currentLocale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: LocalizationService.supportedLocales,

      // Theme configuration
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF3860F8),
          brightness: Brightness.light,
        ),
        appBarTheme: AppBarTheme(
          elevation: 0,
          centerTitle: true,
          backgroundColor: const Color(0xFF3860F8),
          foregroundColor: Colors.white,
          titleTextStyle: TextStyle(
            fontSize: ResponsiveConstants.subtitle1,
            fontWeight: FontWeight.w600,
          ),
        ),
        cardTheme: CardThemeData(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(
              ResponsiveConstants.mediumRadius,
            ),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            minimumSize: Size(
              double.infinity,
              ResponsiveConstants.buttonHeight,
            ),
            textStyle: TextStyle(
              fontSize: ResponsiveConstants.body1,
              fontWeight: FontWeight.w600,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(
                ResponsiveConstants.smallRadius,
              ),
            ),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          contentPadding: Responsive.symmetric(horizontal: 16, vertical: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(
              ResponsiveConstants.smallRadius,
            ),
          ),
        ),
      ),

      home: const SplashPage(),
      routes: {
        '/main': (context) => const MainNavigationPage(),
        '/signup': (context) => const SignUpPage(),
        '/login': (context) => const LoginPage(),
        '/forgot-password': (context) => const ForgotPasswordPage(),
        '/reset-password-otp': (context) {
          final email = ModalRoute.of(context)!.settings.arguments as String;
          return ResetPasswordOtpPage(email: email);
        },
        '/profile': (context) => const ProfilePage(),
        '/privacy-policy': (context) => const PrivacyPolicyPage(),
        '/terms-conditions': (context) => const TermsConditionsPage(),
      },
    );
  }
}
