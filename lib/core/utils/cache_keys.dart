/// Classe centralisée pour gérer toutes les clés de cache
/// Évite les erreurs de typo et facilite la maintenance
class CacheKeys {
  // Préfixes
  static const String _poisPrefix = 'pois';
  static const String _eventsPrefix = 'events';
  static const String _eventDetailPrefix = 'event_detail';
  static const String _poiDetailPrefix = 'poi_detail';
  static const String _nearbyPrefix = 'nearby';
  static const String _categoryPrefix = 'category';
  static const String _offlinePrefix = 'offline';
  static const String _toursPrefix = 'tours';
  static const String _activitiesPrefix = 'activities';
  static const String _favoritesPrefix = 'favorites';
  static const String _reservationsPrefix = 'reservations';
  static const String _regionsPrefix = 'regions';
  static const String _operatorsPrefix = 'operators';
  static const String _reviewsPrefix = 'reviews';

  // ========== Clés par requête ==========

  /// Clé de cache propre à **une requête** : préfixe + empreinte des paramètres
  /// qui influencent la réponse + langue.
  ///
  /// Deux requêtes différentes (ex. « 15 lieux » de l'accueil et « 100 lieux »
  /// de Découvrir) ne doivent jamais partager la même entrée, sinon l'une
  /// affiche les données de l'autre. Les paramètres `null` ou vides sont
  /// ignorés et l'ordre n'a pas d'importance.
  static String forQuery(
    String prefix,
    Map<String, Object?> params, {
    required String languageCode,
  }) {
    final parts = params.entries
        .where((e) => e.value != null && '${e.value}'.isNotEmpty)
        .map((e) => '${e.key}=${e.value}')
        .toList()
      ..sort();
    return '${prefix}_${_fingerprint(parts.join('&'))}_$languageCode';
  }

  /// Empreinte courte et stable d'une valeur (par exemple d'un jeton), pour la
  /// mettre dans une clé sans l'y écrire en clair.
  static String fingerprint(String input) => _fingerprint(input);

  /// Empreinte FNV-1a 32 bits, en hexadécimal (8 caractères) : stable d'un
  /// lancement à l'autre (contrairement à `hashCode`) et courte.
  static String _fingerprint(String input) {
    var hash = 0x811c9dc5;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(8, '0');
  }

  // ========== POIs ==========

  /// Clé pour les POIs d'une région spécifique
  static String poisByRegion(String region) => '${_poisPrefix}_$region';

  /// Clé pour tous les POIs
  static String get allPois => _poisPrefix;

  /// Clé pour les POIs vedettes
  static String get featuredPois => '${_poisPrefix}_featured';

  /// Clé pour les POIs d'une catégorie
  static String poisByCategory(String categorySlug) => '${_poisPrefix}_category_$categorySlug';

  /// Clé pour un POI spécifique (détail)
  static String poiDetail(int poiId) => '${_poiDetailPrefix}_$poiId';

  /// Clé pour les POIs à proximité
  static String nearbyPois(double lat, double lng, {int radiusKm = 5}) =>
      '${_nearbyPrefix}_${lat.toStringAsFixed(3)}_${lng.toStringAsFixed(3)}_${radiusKm}km';

  // ========== Events ==========

  /// Clé pour les événements avec langue
  static String events({String? languageCode}) =>
      languageCode != null ? '${_eventsPrefix}_$languageCode' : _eventsPrefix;

  /// Clé pour les événements à venir
  static String upcomingEvents({String? languageCode}) =>
      '${_eventsPrefix}_upcoming${languageCode != null ? '_$languageCode' : ''}';

  /// Clé pour les événements en cours
  static String ongoingEvents({String? languageCode}) =>
      '${_eventsPrefix}_ongoing${languageCode != null ? '_$languageCode' : ''}';

  /// Clé pour un événement spécifique (détail)
  static String eventDetail(int eventId) => '${_eventDetailPrefix}_$eventId';

  /// Clé pour les événements par catégorie
  static String eventsByCategory(String categorySlug, {String? languageCode}) =>
      '${_eventsPrefix}_category_$categorySlug${languageCode != null ? '_$languageCode' : ''}';

  // ========== Tours ==========

  /// Clé pour tous les tours
  static String get allTours => _toursPrefix;

  /// Clé pour les tours vedettes
  static String get featuredTours => '${_toursPrefix}_featured';

  /// Clé pour un tour spécifique
  static String tourDetail(int tourId) => 'tour_detail_$tourId';

  // ========== Activities ==========

  /// Clé pour toutes les activités
  static String get allActivities => _activitiesPrefix;

  /// Clé pour les activités vedettes
  static String get featuredActivities => '${_activitiesPrefix}_featured';

  /// Clé pour une activité spécifique
  static String activityDetail(int activityId) => 'activity_detail_$activityId';

  // ========== Categories ==========

  /// Clé pour toutes les catégories
  static String get allCategories => _categoryPrefix;

  /// Clé pour les catégories de POIs
  static String get poiCategories => '${_categoryPrefix}_pois';

  /// Clé pour les catégories d'événements
  static String get eventCategories => '${_categoryPrefix}_events';

  // ========== Favorites ==========

  /// Clé pour les POIs favoris
  static String get favoritePois => '${_favoritesPrefix}_pois';

  /// Clé pour les événements favoris
  static String get favoriteEvents => '${_favoritesPrefix}_events';

  /// Clé pour les statistiques des favoris
  static String get favoritesStats => '${_favoritesPrefix}_stats';

  // ========== Reservations ==========

  /// Clé pour toutes les réservations
  static String get allReservations => _reservationsPrefix;

  /// Clé pour les réservations par statut
  static String reservationsByStatus(String status) => '${_reservationsPrefix}_$status';

  // ========== Offline Mode ==========

  /// Clé pour les favoris hors ligne
  static String get offlineFavorites => '${_offlinePrefix}_favorites';

  /// Clé pour les POIs hors ligne d'une région
  static String offlinePoisByRegion(String region) => '${_offlinePrefix}_pois_$region';

  /// Clé pour tous les événements hors ligne
  static String get offlineEvents => '${_offlinePrefix}_events';

  /// Clé pour les tours hors ligne
  static String get offlineTours => '${_offlinePrefix}_tours';

  // ========== Reviews ==========

  /// Clé pour les avis d'un POI
  static String poiReviews(int poiId, {int page = 1}) => 'reviews_poi_${poiId}_page_$page';

  /// Clé pour les avis de l'utilisateur
  static String get myReviews => 'reviews_my';

  // ========== Utilities ==========

  /// Vérifie si une clé appartient à un préfixe
  static bool hasPrefix(String key, String prefix) => key.startsWith(prefix);

  /// Extrait tous les préfixes utilisés
  static List<String> getAllPrefixes() => [
    _poisPrefix,
    _eventsPrefix,
    _eventDetailPrefix,
    _poiDetailPrefix,
    _nearbyPrefix,
    _categoryPrefix,
    _offlinePrefix,
    _toursPrefix,
    _activitiesPrefix,
    _favoritesPrefix,
    _reservationsPrefix,
    _regionsPrefix,
    _operatorsPrefix,
    _reviewsPrefix,
  ];

  /// Vérifie si une clé est une clé de cache valide
  static bool isValidCacheKey(String key) {
    return getAllPrefixes().any((prefix) => key.startsWith(prefix));
  }

  /// Obtient le type de données depuis la clé
  static String getDataType(String key) {
    if (key.startsWith(_poisPrefix)) return 'POIs';
    if (key.startsWith(_eventsPrefix)) return 'Events';
    if (key.startsWith(_toursPrefix)) return 'Tours';
    if (key.startsWith(_activitiesPrefix)) return 'Activities';
    if (key.startsWith(_categoryPrefix)) return 'Categories';
    if (key.startsWith(_favoritesPrefix)) return 'Favorites';
    if (key.startsWith(_reservationsPrefix)) return 'Reservations';
    if (key.startsWith(_offlinePrefix)) return 'Offline Data';
    if (key.startsWith(_regionsPrefix)) return 'Regions';
    if (key.startsWith(_operatorsPrefix)) return 'Operators';
    if (key.startsWith(_reviewsPrefix)) return 'Reviews';
    if (key.startsWith(_nearbyPrefix)) return 'Nearby';
    return 'Unknown';
  }
}
