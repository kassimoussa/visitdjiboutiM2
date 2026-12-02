import '../api/api_client.dart';
import '../api/api_constants.dart';
import '../models/country_presentation.dart';
import '../utils/cache_keys.dart';
import 'cache_service.dart';
import 'localization_service.dart';

/// Récupère le contenu de « Présentation du pays » depuis l'API
/// (`GET /country-presentation`, traduit côté serveur selon `Accept-Language`).
///
/// Cache propre à chaque langue (1 h de validité, puis repli sur la dernière
/// version connue, comme pour les autres contenus : voir `CacheService.fetchCached`).
class CountryPresentationService {
  static final CountryPresentationService _instance =
      CountryPresentationService._internal();
  factory CountryPresentationService() => _instance;
  CountryPresentationService._internal();

  final ApiClient _apiClient = ApiClient();
  final CacheService _cacheService = CacheService();
  final LocalizationService _localizationService = LocalizationService();

  /// Le serveur envoie `Cache-Control: max-age=3600`.
  static const Duration cacheDuration = Duration(hours: 1);

  /// Retourne le contenu, ou lance une exception s'il n'est disponible ni en
  /// ligne ni en cache.
  ///
  /// [useCache] `false` force le réseau (le résultat est tout de même mis en
  /// cache). [cacheOnly] renvoie la dernière version en cache, même périmée,
  /// sans réseau (lance [StateError] s'il n'y en a pas) : l'accueil l'affiche
  /// tout de suite, puis la remplace par la version à jour.
  Future<CountryPresentation> getCountryPresentation({
    bool useCache = true,
    bool cacheOnly = false,
  }) {
    return _cacheService.fetchCached<CountryPresentation>(
      key: CacheKeys.forQuery(
        'country_presentation',
        const {},
        languageCode: _localizationService.currentLanguageCode,
      ),
      fetch: () async {
        final response = await _apiClient.dio.get(ApiConstants.countryPresentation);
        final raw = response.data;
        if (raw is Map<String, dynamic> && raw['success'] == true) {
          final data = raw['data'];
          if (data is Map<String, dynamic> &&
              data['country_presentation'] is Map<String, dynamic>) {
            return raw;
          }
        }
        throw Exception('Réponse invalide (${ApiConstants.countryPresentation})');
      },
      parse: (body) => CountryPresentation.fromJson(
        (body['data'] as Map<String, dynamic>)['country_presentation']
            as Map<String, dynamic>,
      ),
      useCache: useCache,
      ttl: cacheDuration,
      cacheOnly: cacheOnly,
    );
  }
}
