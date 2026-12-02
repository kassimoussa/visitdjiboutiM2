import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

import '../../core/services/anonymous_auth_service.dart';
import '../../core/services/app_startup.dart';
import '../../core/services/home_content_service.dart';
import 'main_navigation_page.dart';
import 'auth/auth_decision_page.dart';
import '../../../core/utils/responsive.dart';

import 'package:vd_gem/core/utils/app_logger.dart';

import '../../core/utils/l10n_helper.dart';
import '../../generated/l10n/app_localizations.dart';

class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  /// Logo texte animé (les lettres apparaissent une à une, 1,2 s à vitesse
  /// d'origine, sans boucle),
  /// 260 dp de large, centré sur tout l'écran. Le splash natif est un écran
  /// blanc sans logo (pubspec.yaml) : sinon le logo s'afficherait, disparaîtrait
  /// puis s'écrirait. L'image fixe ne sert que si l'animation ne charge pas.
  static const _logoAnimation = 'assets/animations/splash_logo.json';
  static const _logoAsset = 'assets/images/logo_texte.png';
  static const _logoWidth = 260.0;

  /// Ralentissement de l'animation du logo (1.0 = vitesse d'origine du fichier,
  /// soit 1,2 s ; 2.0 = deux fois plus lente, soit 2,4 s).
  static const _logoSlowdown = 2.0;
  static const _bandsAnimation = 'assets/animations/splash_bandes.json';

  /// Le splash se déroule en deux temps :
  ///  1. le logo seul, pendant son animation (1,2 s × [_logoSlowdown]) ;
  ///  2. le slogan, les bandes de chargement et le texte d'étape, pendant au
  ///     moins [_minLoadingPhase] (une boucle complète des bandes).
  /// Le travail réseau (utilisateur, favoris, préchargement) démarre dès le
  /// début, en parallèle de la phase 1 : il est en général fini quand la
  /// phase 2 commence, qui ne dure alors que son minimum.
  static const _minLoadingPhase = Duration(milliseconds: 2000);

  /// Si l'animation du logo ne démarre pas (fichier illisible : l'image fixe la
  /// remplace), la phase de chargement commence quand même après ce délai.
  static const _logoStartTimeout = Duration(milliseconds: 2500);

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  late final AnimationController _logoController = AnimationController(
    vsync: this,
  );

  final AnonymousAuthService _authService = AnonymousAuthService();

  /// Durée maximale d'attente du préchargement du contenu de l'accueil.
  static const _maxSplash = Duration(milliseconds: 2000);
  bool _isInitialized = false;

  /// Vrai quand le logo a fini son animation : le slogan, les bandes et le
  /// texte de chargement apparaissent alors (phase 2).
  bool _showLoading = false;
  bool _logoStarted = false;
  final Completer<void> _logoPhase = Completer<void>();
  Timer? _logoStartTimer;
  // Texte d'étape, traduit à l'affichage (langue courante).
  String Function(AppLocalizations) _currentStatus = (l) =>
      l.splashInitializing;

  @override
  void initState() {
    super.initState();
    _setupAnimations();
    _logoStartTimer = Timer(_logoStartTimeout, () {
      if (!_logoStarted) _endLogoPhase();
    });
    _initializeApp();
  }

  /// Fin de la phase « logo » : lance la phase « chargement ».
  void _endLogoPhase() {
    if (_logoPhase.isCompleted) return;
    _logoStartTimer?.cancel();
    _logoPhase.complete();
    if (mounted) setState(() => _showLoading = true);
  }

  void _setupAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _fadeController,
      curve: Curves.easeIn,
    );
    _fadeController.forward();
  }

  Future<void> _initializeApp() async {
    // La phase « chargement » dure au moins [_minLoadingPhase] à partir de la fin
    // du logo (et non à partir de la fin du travail réseau).
    final loadingPhase = _logoPhase.future.then(
      (_) => Future<void>.delayed(_minLoadingPhase),
    );

    try {
      // Phase 1: Initialisation de l'utilisateur anonyme
      setState(() {
        _currentStatus = (l) => l.splashInitializingUser;
      });

      // Borné dans le temps (AppStartup.userTimeout) : réseau lent ou absent
      // => on continue en mode dégradé au lieu de rester bloqué ici.
      final initSuccess = await AppStartup.initializeUser();

      // Notifications : initialisées sans fenêtre de permission (celle-ci est
      // demandée plus tard, une fois l'app affichée). Lancé après l'utilisateur
      // car l'envoi du token au backend nécessite l'authentification.
      unawaited(AppStartup.initializeNotifications());

      // Rafraîchit le contenu quand le réseau revient (au plus toutes les 10 min).
      unawaited(AppStartup.startAutoSync());

      // Favoris : synchronisés pendant le délai d'affichage ci-dessous, donc sans
      // attente supplémentaire dans le cas normal (plafonnée à 3 s sinon).
      final favoritesSync = initSuccess
          ? AppStartup.syncFavorites()
          : Future<void>.value();

      if (initSuccess) {
        logDebug('Utilisateur anonyme initialisé avec succès');
        logDebug('ID: ${_authService.currentAnonymousUser?.anonymousId}');
      } else {
        logDebug(
          'Échec de l\'initialisation utilisateur anonyme - continuant en mode dégradé',
        );
      }

      // Phase 2: préchargement du contenu de l'accueil (mêmes requêtes que
      // HomePage, donc mêmes entrées de cache) et des miniatures des
      // premières cartes. Avant le 02/12/2026, le splash attendait 2 s fixes
      // en chargeant 50 lieux et 20 événements qu'aucun écran n'affichait.
      if (!mounted) return;
      setState(() {
        _currentStatus = (l) => l.splashLoadingContent;
      });

      // Le splash part dès que le préchargement et les favoris sont prêts :
      // au plus tôt après [_minSplash] (animation du logo), au plus tard
      // après [_maxSplash]. Ce qui n'est pas fini continue en arrière-plan.
      final ready = Future.wait([HomeContentService.warmUp(), favoritesSync]);
      await Future.wait([
        loadingPhase,
        ready.timeout(_maxSplash, onTimeout: () => const []),
      ]);
      if (!mounted) return;

      setState(() {
        _isInitialized = true;
        _currentStatus = (l) => l.splashReady;
      });

      // Naviguer vers la page principale
      await Future.delayed(const Duration(milliseconds: 300));

      if (mounted) {
        final isLoggedIn = _authService.isLoggedIn;
        final isGuestDeclared = await _authService.isGuestModeConfirmed();
        if (!mounted) return;

        Navigator.of(context).pushReplacement(
          PageRouteBuilder(
            pageBuilder: (context, animation, secondaryAnimation) {
              return (isLoggedIn || isGuestDeclared)
                  ? const MainNavigationPage()
                  : const AuthDecisionPage();
            },
            transitionsBuilder:
                (context, animation, secondaryAnimation, child) {
                  return FadeTransition(opacity: animation, child: child);
                },
            transitionDuration: const Duration(milliseconds: 500),
          ),
        );
      }
    } catch (e) {
      logDebug('Erreur lors de linitialisation: $e');

      setState(() {
        _isInitialized = true;
      });

      // Continuer vers la page principale même en cas d'erreur
      await Future.delayed(const Duration(milliseconds: 1000));

      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const MainNavigationPage()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = currentL10n(context);
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Logo centré sur tout l'écran (pas dans la SafeArea).
          Center(
            child: Semantics(
              label: l10n.appTitle,
              image: true,
              child: Lottie.asset(
                _logoAnimation,
                width: _logoWidth,
                controller: _logoController,
                onLoaded: (composition) {
                  _logoStarted = true;
                  _logoController.duration =
                      composition.duration * _logoSlowdown;
                  // Le logo reste affiché à sa dernière image ; la phase de
                  // chargement commence quand l'animation se termine.
                  _logoController.forward().whenComplete(_endLogoPhase);
                },
                errorBuilder: (context, error, stackTrace) => Image.asset(
                  _logoAsset,
                  width: _logoWidth,
                  errorBuilder: (context, error, stackTrace) => Text(
                    l10n.appTitle,
                    style: const TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1D2233),
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Slogan et chargement, sous le logo : seulement après son animation.
          if (_showLoading)
            Align(
              alignment: const Alignment(0, 0.45),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 400),
                curve: Curves.easeIn,
                builder: (context, opacity, child) =>
                    Opacity(opacity: opacity, child: child),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Text(
                        l10n.splashTagline,
                        style: const TextStyle(
                          fontSize: 15,
                          color: Color(0xFF6B7280),
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: 28),
                    if (!_isInitialized) ...[
                      // Les 4 bandes du logo qui se remplissent en boucle.
                      Lottie.asset(
                        _bandsAnimation,
                        width: 170,
                        repeat: true,
                        errorBuilder: (context, error, stackTrace) =>
                            const SizedBox(
                              width: 28,
                              height: 28,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Color(0xFF0072CE),
                                ),
                              ),
                            ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        _currentStatus(l10n),
                        style: TextStyle(
                          color: const Color(0xFF6B7280),
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ] else ...[
                      const Icon(
                        Icons.check_circle,
                        color: Color(0xFF009639),
                        size: 28,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        l10n.splashReady,
                        style: TextStyle(
                          color: const Color(0xFF009639),
                          fontSize: 14.sp,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

          // Pied de page
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 24),
                child: FadeTransition(
                  opacity: _fadeAnimation,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.splashCountryName,
                        style: TextStyle(
                          color: const Color(0xFF6B7280),
                          fontSize: 13.sp,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Version 1.0.0',
                        style: TextStyle(
                          color: Colors.grey.shade400,
                          fontSize: 11.sp,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _logoStartTimer?.cancel();
    _fadeController.dispose();
    _logoController.dispose();
    super.dispose();
  }
}
