import 'package:flutter_cache_manager/flutter_cache_manager.dart';

/// Cache des images (page Réglages).
///
/// Le préchargement des images au démarrage est fait par
/// `HomeContentService.warmUp()` (miniatures des cartes de l'accueil). Avant le
/// 02/12/2026, ce service chargeait 50 lieux et 20 événements avec des
/// paramètres qu'aucun écran n'utilisait.
class ImagePreloaderService {
  static final ImagePreloaderService _instance = ImagePreloaderService._internal();
  factory ImagePreloaderService() => _instance;
  ImagePreloaderService._internal();

  /// Vide le cache d'images (pour économiser l'espace)
  Future<void> clearImageCache() async {
    try {
      await DefaultCacheManager().emptyCache();
    } catch (e) {
      // Échec sans conséquence : le cache sera vidé par le système
    }
  }

  /// Obtient la taille du cache d'images
  Future<String> getCacheSize() async {
    // La taille réelle n'est pas exposée par flutter_cache_manager
    return 'Cache actif';
  }
}
