import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../utils/app_logger.dart';
import 'anonymous_auth_service.dart';
import 'connectivity_service.dart';
import 'favorites_service.dart';
import 'fcm_service.dart';
import 'sync_service.dart';

/// Initialisations réseau du démarrage.
///
/// Elles s'exécutent **après** `runApp`, depuis `SplashPage`, et chacune est
/// bornée dans le temps : une connexion lente ou absente ne doit jamais
/// empêcher l'ouverture de l'application. L'app démarre alors en mode
/// dégradé (contenu en cache, sans authentification) et réessaie dès que la
/// connexion revient.
class AppStartup {
  AppStartup._();

  /// Durée maximale d'attente de l'utilisateur anonyme au démarrage.
  static const Duration userTimeout = Duration(seconds: 6);

  /// Durée maximale d'attente de la synchronisation des favoris.
  static const Duration favoritesTimeout = Duration(seconds: 3);

  /// Délai avant une nouvelle tentative si la connexion semble active mais que
  /// l'utilisateur n'a pas pu être créé.
  static const Duration _retryDelay = Duration(seconds: 15);

  static StreamSubscription<bool>? _retrySubscription;
  static Timer? _retryTimer;
  static bool _retrying = false;

  /// Prépare l'utilisateur (anonyme ou déjà connecté).
  ///
  /// Retourne `true` si l'utilisateur est prêt. Ne lève jamais d'exception et
  /// n'attend jamais plus de [timeout] : en cas d'échec ou de délai dépassé,
  /// retourne `false` et programme une nouvelle tentative dès le retour de la
  /// connexion. Si l'appel réseau finit par aboutir après le délai, l'utilisateur
  /// est tout de même enregistré et les requêtes suivantes l'utilisent.
  static Future<bool> initializeUser({
    // Paramètres d'injection réservés aux tests.
    Future<bool> Function()? initializer,
    Duration? timeout,
  }) async {
    final initialize =
        initializer ?? AnonymousAuthService().initializeAnonymousUser;
    var ready = false;
    try {
      ready = await initialize().timeout(timeout ?? userTimeout);
    } on TimeoutException {
      logDebug('[STARTUP] Utilisateur : délai dépassé, démarrage en mode dégradé');
    } catch (e) {
      logDebug('[STARTUP] Utilisateur : erreur ($e), démarrage en mode dégradé');
    }
    if (!ready && initializer == null) _scheduleRetry();
    return ready;
  }

  /// Synchronise les favoris avec l'API, sans jamais attendre plus de
  /// [favoritesTimeout]. Sans effet utile si l'utilisateur n'est pas prêt.
  static Future<void> syncFavorites({
    // Paramètres d'injection réservés aux tests.
    Future<void> Function()? sync,
    Duration? timeout,
  }) async {
    final run = sync ?? FavoritesService().syncFromAPI;
    try {
      await run().timeout(timeout ?? favoritesTimeout);
    } on TimeoutException {
      logDebug('[STARTUP] Favoris : délai dépassé, synchronisation poursuivie en arrière-plan');
    } catch (e) {
      logDebug('[STARTUP] Favoris : erreur ($e)');
    }
  }

  /// Initialise les notifications **sans** afficher la fenêtre de permission
  /// (voir [FCMService.requestPermissionAndRegister] pour la demander plus tard).
  static Future<void> initializeNotifications() async {
    try {
      await FCMService().initialize();
    } catch (e) {
      logDebug('[STARTUP] Notifications : erreur ($e)');
    }
  }

  /// Active la synchronisation automatique du contenu au retour du réseau.
  static Future<void> startAutoSync() async {
    try {
      // Favoris modifiés hors ligne : renvoyés au serveur au retour du réseau.
      FavoritesService().startPendingSync();
      await SyncService().initialize();
    } catch (e) {
      logDebug('[STARTUP] Synchronisation automatique : erreur ($e)');
    }
  }

  // ---------------------------------------------------------------------------
  // Nouvelle tentative après un démarrage dégradé
  // ---------------------------------------------------------------------------

  static void _scheduleRetry() {
    _retrySubscription ??= ConnectivityService()
        .connectivityStream
        .where((online) => online)
        .listen((_) => _retry());
    _retryTimer ??= Timer(_retryDelay, _retry);
  }

  static Future<void> _retry() async {
    if (_retrying) return;
    _retrying = true;
    try {
      final auth = AnonymousAuthService();
      final ready = auth.authToken != null || await auth.initializeAnonymousUser();
      if (ready) {
        logDebug('[STARTUP] Utilisateur prêt après nouvelle tentative');
        cancelRetry();
        unawaited(syncFavorites());
        unawaited(FCMService().syncTokenWithBackend());
      }
    } catch (e) {
      logDebug('[STARTUP] Nouvelle tentative échouée ($e)');
    } finally {
      _retrying = false;
    }
  }

  /// Arrête les nouvelles tentatives programmées.
  @visibleForTesting
  static void cancelRetry() {
    _retrySubscription?.cancel();
    _retrySubscription = null;
    _retryTimer?.cancel();
    _retryTimer = null;
  }
}
