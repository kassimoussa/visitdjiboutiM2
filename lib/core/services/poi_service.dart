import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../api/api_constants.dart';
import '../models/api_response.dart';
import '../models/poi.dart';
import '../models/poi_list_response.dart';
import '../models/pagination.dart';
import '../utils/cache_keys.dart';
import 'cache_service.dart';
import 'connectivity_service.dart';
import 'localization_service.dart';

class PoiService {
  static final PoiService _instance = PoiService._internal();
  factory PoiService() => _instance;
  PoiService._internal();

  final ApiClient _apiClient = ApiClient();
  final CacheService _cacheService = CacheService();
  final ConnectivityService _connectivityService = ConnectivityService();
  final LocalizationService _localizationService = LocalizationService();

  /// Clé de cache d'une requête de liste de POIs. Chaque combinaison de
  /// paramètres a sa propre entrée (accueil : 15 lieux, Découvrir : 100 lieux,
  /// page région : tri par nom…), sinon un écran afficherait la liste d'un autre.
  String _poisCacheKey({
    String? region,
    bool? featured,
    required String sortBy,
    required String sortOrder,
    required int perPage,
  }) {
    return CacheKeys.forQuery(
      region != null ? 'pois_$region' : 'pois_all',
      {
        'featured': featured == true ? 1 : null,
        'sort_by': sortBy,
        'sort_order': sortOrder,
        'per_page': perPage,
      },
      languageCode: _localizationService.currentLanguageCode,
    );
  }

  /// Reconstruit une liste de POIs depuis une entrée de cache (null si vide ou
  /// illisible).
  PoiListData? _poiListFromCache(List<dynamic>? cached, String? region) {
    if (cached == null) return null;
    try {
      final pois = <Poi>[];
      for (final json in cached) {
        if (json is Map<String, dynamic>) {
          pois.add(Poi.fromJson(json));
        }
      }
      if (pois.isEmpty) return null;
      return PoiListData(
        pois: pois,
        pagination: Pagination(
          currentPage: 1,
          lastPage: 1,
          perPage: pois.length,
          total: pois.length,
          from: 1,
          to: pois.length,
        ),
        filters: PoiFilters(
          regions: region != null ? [region] : [],
          categories: [],
        ),
      );
    } catch (e) {
      return null;
    }
  }

  Future<ApiResponse<PoiListData>> getPois({
    String? search,
    int? categoryId,
    String? region,
    bool? featured,
    String sortBy = 'created_at',
    String sortOrder = 'desc',
    int perPage = 50,
    int page = 1,
    bool useCache = true,
    bool cacheOnly = false,
  }) async {
    // Seules les requêtes « simples » (sans recherche ni catégorie, page 1) sont mises en cache.
    final cacheable = search == null && categoryId == null && page == 1;
    final cacheKey = _poisCacheKey(
      region: region,
      featured: featured,
      sortBy: sortBy,
      sortOrder: sortOrder,
      perPage: perPage,
    );
    // Donnée (même périmée) à afficher si le réseau échoue.
    List<dynamic>? stale;

    ApiResponse<PoiListData>? fallback() {
      final data = _poiListFromCache(stale, region);
      if (data == null) return null;
      return ApiResponse<PoiListData>(
        success: true,
        message: 'Données depuis le cache (connexion indisponible)',
        data: data,
      );
    }

    if (cacheOnly) {
      // Dernière version connue, même périmée, sans réseau
      final data = cacheable
          ? _poiListFromCache(
              await _cacheService.getStaleData<List<dynamic>>(cacheKey),
              region,
            )
          : null;
      return data != null
          ? ApiResponse<PoiListData>(success: true, data: data)
          : ApiResponse<PoiListData>(success: false, message: 'Pas de cache');
    }

    try {
      if (cacheable) {
        // 1. Cache valide ou, hors ligne, dernière version connue même périmée
        if (_connectivityService.isOffline || useCache) {
          final cached = await _cacheService.getCachedData<List<dynamic>>(
            cacheKey,
            allowExpiredIfOffline: true,
          );
          final data = _poiListFromCache(cached, region);
          if (data != null) {
            return ApiResponse<PoiListData>(
              success: true,
              message: _connectivityService.isOffline
                  ? 'Mode hors ligne - Données depuis le cache'
                  : 'Données chargées depuis le cache',
              data: data,
            );
          }
        }
        // 2. Donnée périmée gardée en secours
        stale = await _cacheService.getStaleData<List<dynamic>>(cacheKey);
      }

      // Hors ligne et rien à afficher
      if (_connectivityService.isOffline) {
        return ApiResponse<PoiListData>(
          success: false,
          message: 'Mode hors ligne - Aucune donnée en cache disponible. Connectez-vous pour télécharger les données.',
        );
      }

      final queryParams = <String, dynamic>{
        'sort_by': sortBy,
        'sort_order': sortOrder,
        'per_page': perPage,
        'page': page,
      };

      if (search != null && search.isNotEmpty) {
        queryParams['search'] = search;
      }
      if (categoryId != null) {
        queryParams['category_id'] = categoryId;
      }
      if (region != null && region.isNotEmpty) {
        queryParams['region'] = region;
      }
      if (featured == true) {
        queryParams['featured'] = '1';
      }

      final request = _apiClient.dio.get(
        ApiConstants.pois,
        queryParameters: queryParams,
      );
      // Avec une donnée de secours, on ne fait pas patienter l'utilisateur.
      final response = await (stale != null
          ? request.timeout(CacheService.staleFallbackTimeout)
          : request);

      // Parse la réponse API
      final rawData = response.data as Map<String, dynamic>;
      final success = rawData['success'] as bool;
      final message = rawData['message'] as String?;

      if (success && rawData.containsKey('data')) {
        final dataSection = rawData['data'] as Map<String, dynamic>;

        if (dataSection.containsKey('pois')) {
          try {
            final poiListData = PoiListData.fromJson(dataSection);

            // Mettre en cache les données si c'est une requête cacheable.
            // `useCache: false` force seulement le réseau (rafraîchissement) :
            // le résultat est quand même enregistré, il servira hors ligne.
            if (cacheable) {
              final poisJson = poiListData.pois.map((poi) => poi.toJson()).toList();
              await _cacheService.cacheData(
                cacheKey,
                poisJson,
                cacheDuration: const Duration(hours: 2),
              );
            }

            return ApiResponse<PoiListData>(
              success: success,
              message: message,
              data: poiListData,
            );
          } catch (e) {
            return ApiResponse<PoiListData>(
              success: false,
              message: 'Erreur de parsing des données: $e',
            );
          }
        }
      }

      return ApiResponse<PoiListData>(
        success: success,
        message: message ?? 'Réponse invalide',
      );
    } on DioException catch (e) {
      return fallback() ??
          ApiResponse<PoiListData>(
            success: false,
            message: _handleDioError(e),
          );
    } catch (e) {
      // Inclut le dépassement de délai (TimeoutException)
      return fallback() ??
          ApiResponse<PoiListData>(
            success: false,
            message: 'Une erreur inattendue s\'est produite',
          );
    }
  }

  /// Fiche détaillée déjà en cache (même périmée), sans appel réseau, pour un
  /// affichage immédiat pendant que [getPoiById] récupère la version à jour.
  Future<Poi?> getCachedPoiDetail(dynamic id) async {
    try {
      final cacheKey =
          'poi_detail_${id}_${_localizationService.currentLanguageCode}';
      final cached =
          await _cacheService.getStaleData<Map<String, dynamic>>(cacheKey);
      return cached == null ? null : Poi.fromJson(cached);
    } catch (e) {
      return null;
    }
  }

  Future<ApiResponse<Poi>> getPoiById(dynamic id) async {
    final currentLang = _localizationService.currentLanguageCode;
    final cacheKey = 'poi_detail_${id}_$currentLang';
    Map<String, dynamic>? stale;

    Future<ApiResponse<Poi>?> fallback(String message) async {
      // 1. Fiche déjà ouverte en ligne ; 2. sinon, les informations de la liste
      //    où ce lieu est apparu (fiche moins complète, mais mieux que rien).
      final cached = stale ??
          await _cacheService.findInCachedLists(
            prefix: 'pois',
            languageCode: currentLang,
            items: (data) => data is List
                ? data
                : (data is Map ? data['pois'] as List<dynamic>? : null),
            match: (item) => '${item['id']}' == '$id' || item['slug'] == id,
          );
      if (cached == null) return null;
      try {
        return ApiResponse<Poi>(
          success: true,
          message: message,
          data: Poi.fromJson(cached),
        );
      } catch (e) {
        return null;
      }
    }

    try {
      // Dernière version connue (même périmée), utile hors ligne ou si le réseau échoue
      stale = await _cacheService.getStaleData<Map<String, dynamic>>(cacheKey);

      if (_connectivityService.isOffline) {
        return await fallback('Mode hors ligne - Données depuis le cache') ??
            ApiResponse<Poi>(
              success: false,
              message: 'Mode hors ligne - Détails du POI non disponibles. Connectez-vous pour les télécharger.',
            );
      }

      final request = _apiClient.dio.get(ApiConstants.poisById(id));
      final response = await (stale != null
          ? request.timeout(CacheService.staleFallbackTimeout)
          : request);

      final poiData = response.data['data']['poi'] as Map<String, dynamic>;
      final poi = Poi.fromJson(poiData);

      // Mettre en cache pour usage hors ligne
      await _cacheService.cacheData(cacheKey, poiData);

      return ApiResponse<Poi>(
        success: response.data['success'],
        message: response.data['message'],
        data: poi,
      );
    } on DioException catch (e) {
      // Réponse définitive du serveur (fiche supprimée, accès refusé) : pas de repli
      if (CacheService.isAuthoritativeError(e)) {
        return ApiResponse<Poi>(
          success: false,
          message: _handleDioError(e),
        );
      }
      return await fallback('Données depuis le cache (connexion indisponible)') ??
          ApiResponse<Poi>(
            success: false,
            message: _handleDioError(e),
          );
    } catch (e) {
      return await fallback('Données depuis le cache (connexion indisponible)') ??
          ApiResponse<Poi>(
            success: false,
            message: 'Une erreur inattendue s\'est produite',
          );
    }
  }

  Future<ApiResponse<List<Poi>>> getNearbyPois({
    required double latitude,
    required double longitude,
    int radius = 10,
    int limit = 20,
  }) async {
    try {
      // Vérifier le cache si hors ligne
      final currentLang = _localizationService.currentLanguageCode;
      final cacheKey = 'nearby_pois_${latitude.toStringAsFixed(3)}_${longitude.toStringAsFixed(3)}_${radius}_$currentLang';
      if (_connectivityService.isOffline) {
        final cachedData = await _cacheService.getCachedData<List<dynamic>>(cacheKey, allowExpiredIfOffline: true);
        if (cachedData != null) {
          final pois = cachedData.map((poi) => Poi.fromJson(poi)).toList();
          // print('[POI_SERVICE] POIs à proximité chargés depuis le cache (mode hors ligne)');
          return ApiResponse<List<Poi>>(
            success: true,
            message: 'Mode hors ligne - Données depuis le cache',
            data: pois,
          );
        }
        
        return ApiResponse<List<Poi>>(
          success: false,
          message: 'Mode hors ligne - POIs à proximité non disponibles. Connectez-vous pour les télécharger.',
        );
      }

      final response = await _apiClient.dio.get(
        ApiConstants.poisNearby,
        queryParameters: {
          'latitude': latitude,
          'longitude': longitude,
          'radius': radius,
          'limit': limit,
        },
      );

      final poisData = response.data['data']['pois'] as List;
      final pois = poisData.map((poi) => Poi.fromJson(poi)).toList();
      
      // Mettre en cache
      await _cacheService.cacheData(cacheKey, poisData);

      return ApiResponse<List<Poi>>(
        success: response.data['success'],
        message: response.data['message'],
        data: pois,
      );
    } on DioException catch (e) {
      return ApiResponse<List<Poi>>(
        success: false,
        message: _handleDioError(e),
      );
    } catch (e) {
      return ApiResponse<List<Poi>>(
        success: false,
        message: 'Une erreur inattendue s\'est produite',
      );
    }
  }

  Future<ApiResponse<PoiListData>> getPoisByCategory(
    int categoryId, {
    int perPage = 50,
    int page = 1,
  }) async {
    final currentLang = _localizationService.currentLanguageCode;
    final cacheKey = 'pois_category_${categoryId}_page_${page}_${perPage}_$currentLang';
    Map<String, dynamic>? stale;

    ApiResponse<PoiListData>? fallback(String message) {
      final cached = stale;
      if (cached == null) return null;
      try {
        return ApiResponse<PoiListData>(
          success: true,
          message: message,
          data: PoiListData.fromJson(cached),
        );
      } catch (e) {
        return null;
      }
    }

    try {
      stale = await _cacheService.getStaleData<Map<String, dynamic>>(cacheKey);

      if (_connectivityService.isOffline) {
        return fallback('Mode hors ligne - Données depuis le cache') ??
            ApiResponse<PoiListData>(
              success: false,
              message: 'Mode hors ligne - POIs de cette catégorie non disponibles. Connectez-vous pour les télécharger.',
            );
      }

      final request = _apiClient.dio.get(
        ApiConstants.poisByCategory(categoryId),
        queryParameters: {
          'per_page': perPage,
          'page': page,
        },
      );
      final response = await (stale != null
          ? request.timeout(CacheService.staleFallbackTimeout)
          : request);

      final result = ApiResponse<PoiListData>.fromJson(
        response.data,
        (json) => PoiListData.fromJson(json as Map<String, dynamic>),
      );

      // Mettre en cache si succès
      if (result.isSuccess && result.data != null) {
        await _cacheService.cacheData(cacheKey, response.data['data']);
      }

      return result;
    } on DioException catch (e) {
      return fallback('Données depuis le cache (connexion indisponible)') ??
          ApiResponse<PoiListData>(
            success: false,
            message: _handleDioError(e),
          );
    } catch (e) {
      return fallback('Données depuis le cache (connexion indisponible)') ??
          ApiResponse<PoiListData>(
            success: false,
            message: 'Une erreur inattendue s\'est produite',
          );
    }
  }

  String _handleDioError(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Délai de connexion dépassé. Vérifiez votre connexion internet.';
      case DioExceptionType.connectionError:
        return 'Problème de connexion. Vérifiez votre connexion internet.';
      case DioExceptionType.badResponse:
        if (error.response?.data is Map<String, dynamic>) {
          final data = error.response!.data as Map<String, dynamic>;
          return data['message'] ?? 'Erreur serveur ${error.response?.statusCode}';
        }
        return 'Erreur serveur ${error.response?.statusCode}';
      case DioExceptionType.cancel:
        return 'Requête annulée';
      case DioExceptionType.unknown:
      default:
        return 'Erreur de connexion. Vérifiez votre connexion internet.';
    }
  }
}