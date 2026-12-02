import 'dart:async';
import 'poi_service.dart';
import 'cache_service.dart';
import 'localization_service.dart';

class PreloadService {
  static final PreloadService _instance = PreloadService._internal();
  factory PreloadService() => _instance;
  PreloadService._internal();

  final PoiService _poiService = PoiService();
  final CacheService _cacheService = CacheService();
  final LocalizationService _localizationService = LocalizationService();

  bool _isPreloading = false;
  final List<String> _criticalRegions = ['Djibouti', 'Tadjourah', 'Ali Sabieh'];

  /// Précharge les pages des régions principales.
  ///
  /// Le contenu de l'accueil est préchargé par le splash
  /// (`HomeContentService.warmUp`) et rechargé par l'accueil lui-même au
  /// changement de langue. Avant le 02/12/2026, ce service le rechargeait
  /// aussi, en double, au même moment que l'accueil.
  Future<void> preloadCriticalData({bool forceRefresh = false}) async {
    if (_isPreloading) return;
    
    _isPreloading = true;

    try {
      await _preloadCriticalRegions(forceRefresh: forceRefresh);

      // print('[PRELOAD] Préchargement terminé avec succès');
    } catch (e) {
      // print('[PRELOAD] Erreur lors du préchargement: $e');
    } finally {
      _isPreloading = false;
    }
  }

  /// Précharge les régions les plus importantes
  Future<void> _preloadCriticalRegions({bool forceRefresh = false}) async {
    final futures = _criticalRegions.map((region) async {
      try {
        // Mêmes paramètres que la page région (RegionPage)
        await _poiService.getPois(
          region: region,
          perPage: 20,
          sortBy: 'name',
          sortOrder: 'asc',
          useCache: !forceRefresh,
        );
        // print('[PRELOAD] Région $region préchargée');
      } catch (e) {
        // print('[PRELOAD] Échec préchargement région $region: $e');
      }
    });

    await Future.wait(futures, eagerError: false);
  }

  /// Précharge une région spécifique (appelée quand l'utilisateur navigue)
  Future<void> preloadRegionOnDemand(String region) async {
    if (_criticalRegions.contains(region)) return; // Déjà préchargé
    
    try {
      // print('[PRELOAD] Préchargement à la demande: $region');
      await _poiService.getPois(
        region: region,
        perPage: 20,
        sortBy: 'name',
        sortOrder: 'asc',
        useCache: true,
      );
    } catch (e) {
      // print('[PRELOAD] Échec préchargement à la demande $region: $e');
    }
  }

  Timer? _cleanupTimer;
  bool _initialized = false;

  /// Nettoie le cache expiré en arrière-plan
  void backgroundCacheCleanup() {
    // Un seul minuteur, même si cette méthode est appelée plusieurs fois.
    _cleanupTimer ??= Timer.periodic(const Duration(hours: 4), (timer) async {
      try {
        await _cacheService.clearExpiredCache();
        // print('[PRELOAD] Nettoyage automatique du cache effectué');
      } catch (e) {
        // print('[PRELOAD] Erreur nettoyage cache: $e');
      }
    });
  }

  /// Précharge intelligente basée sur l'utilisation
  Future<void> smartPreload(List<String> userFavoriteRegions) async {
    final regionsToPreload = userFavoriteRegions
        .where((region) => !_criticalRegions.contains(region))
        .take(3) // Limiter à 3 régions supplémentaires
        .toList();

    if (regionsToPreload.isEmpty) return;

    // print('[PRELOAD] Préchargement intelligent pour: $regionsToPreload');
    
    for (final region in regionsToPreload) {
      await preloadRegionOnDemand(region);
      // Petite pause pour éviter de surcharger le réseau
      await Future.delayed(const Duration(milliseconds: 500));
    }
  }

  /// Initialise le service de préchargement
  void initialize() {
    // Idempotent : un second appel créerait un minuteur et un écouteur de
    // langue supplémentaires (rechargements en double à chaque changement).
    if (_initialized) return;
    _initialized = true;

    // Démarrer le nettoyage automatique du cache
    backgroundCacheCleanup();
    
    // Écouter les changements de langue pour recharger automatiquement
    _localizationService.addListener(_onLanguageChanged);
    
    // Régions préchargées après le démarrage, pour ne pas concurrencer le
    // contenu de l'accueil (splash puis HomePage).
    Future.delayed(const Duration(seconds: 8), () {
      preloadCriticalData();
    });
  }
  
  /// Callback appelé quand la langue change
  void _onLanguageChanged() {
    // print('[PRELOAD] Langue changée détectée - rechargement des données');
    // Recharger en arrière-plan sans bloquer
    Future.delayed(const Duration(milliseconds: 500), () {
      reloadForLanguageChange();
    });
  }

  /// Obtient le statut du préchargement
  bool get isPreloading => _isPreloading;

  /// Recharge les données critiques dans une nouvelle langue
  Future<void> reloadForLanguageChange() async {
    // print('[PRELOAD] Rechargement des données pour changement de langue...');
    
    // Forcer le rechargement même si déjà en cours
    _isPreloading = false;
    
    // Relancer le préchargement des données critiques avec forceRefresh
    await preloadCriticalData(forceRefresh: true);
    
    // print('[PRELOAD] Rechargement terminé pour la nouvelle langue');
  }
}