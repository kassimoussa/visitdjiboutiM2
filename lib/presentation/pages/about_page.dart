import 'package:flutter/material.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../../generated/l10n/app_localizations.dart';
import '../../core/utils/responsive.dart';

class AboutPage extends StatefulWidget {
  const AboutPage({super.key});

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  String _version = '1.0.0';
  int _versionTaps = 0;

  /// Outil interne caché : 7 touchers sur la version ouvrent un menu pour
  /// vérifier que Crashlytics reçoit bien les erreurs d'un build release.
  void _onVersionTap() {
    _versionTaps++;
    if (_versionTaps < 7) return;
    _versionTaps = 0;
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Test Crashlytics'),
        content: const Text(
          "Outil de test interne. Le crash natif ferme l'application ; "
          'le rapport apparaît dans la console Firebase au lancement suivant.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              FirebaseCrashlytics.instance.recordError(
                StateError('Erreur de test Crashlytics (non fatale)'),
                StackTrace.current,
                reason: 'Test manuel depuis la page À propos',
              );
            },
            child: const Text('Erreur Dart'),
          ),
          TextButton(
            onPressed: () => FirebaseCrashlytics.instance.crash(),
            child: const Text('Crash natif'),
          ),
        ],
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final packageInfo = await PackageInfo.fromPlatform();
    if (mounted) {
      setState(() {
        _version = packageInfo.version;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    Responsive.init(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.drawerAbout),
        backgroundColor: const Color(0xFF3860F8),
        foregroundColor: Colors.white,
        centerTitle: true,
        elevation: 0,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: Responsive.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Logo
              // Logo
              Container(
                width: 120.w,
                height: 120.h,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(60.r),
                ),
                child: Image.asset(
                  'assets/images/logo_visitdjibouti.png',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 120.w,
                      height: 120.h,
                      decoration: BoxDecoration(
                        color: const Color(0xFF3860F8).withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(60.r),
                      ),
                      child: Center(
                        child: Text('🇩🇯', style: TextStyle(fontSize: 60.sp)),
                      ),
                    );
                  },
                ),
              ),

              SizedBox(height: ResponsiveConstants.largeSpace),

              // App Name
              Text(
                AppLocalizations.of(context)!.appTitle,
                style: TextStyle(
                  fontSize: ResponsiveConstants.headline5,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF3860F8),
                ),
                textAlign: TextAlign.center,
              ),

              SizedBox(height: ResponsiveConstants.smallSpace),

              // Version
              // 7 touchers sur la version : test Crashlytics (outil interne)
              GestureDetector(
                onTap: _onVersionTap,
                child: Text(
                  AppLocalizations.of(context)!.aboutVersion(_version),
                  style: TextStyle(
                    fontSize: ResponsiveConstants.body1,
                    color: Colors.grey[600],
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              SizedBox(height: ResponsiveConstants.extraLargeSpace),

              // Description
              Container(
                padding: Responsive.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF3860F8).withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Text(
                  AppLocalizations.of(context)!.aboutDescription,
                  style: TextStyle(
                    fontSize: ResponsiveConstants.body1,
                    height: 1.5,
                    color: const Color(0xFF1D2233),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              SizedBox(height: ResponsiveConstants.extraLargeSpace),

              // Copyright
              Text(
                AppLocalizations.of(
                  context,
                )!.aboutCopyright(DateTime.now().year.toString()),
                style: TextStyle(
                  fontSize: ResponsiveConstants.body2,
                  color: Colors.grey[500],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
