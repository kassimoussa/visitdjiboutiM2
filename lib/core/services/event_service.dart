import 'package:dio/dio.dart';
import '../api/api_client.dart';
import '../api/api_constants.dart';
import '../models/api_response.dart';
import '../models/event.dart';
import '../models/event_list_response.dart';
import '../models/event_registration.dart';
import '../models/pagination.dart';
import '../utils/cache_keys.dart';
import 'cache_service.dart';
import 'connectivity_service.dart';
import 'localization_service.dart';

class EventService {
  static final EventService _instance = EventService._internal();
  factory EventService() => _instance;
  EventService._internal();

  final ApiClient _apiClient = ApiClient();
  final CacheService _cacheService = CacheService();
  final ConnectivityService _connectivityService = ConnectivityService();
  final LocalizationService _localizationService = LocalizationService();

  /// Récupère la liste des événements avec filtres
  /// Reconstruit une liste d'événements depuis une entrée de cache (null si
  /// illisible).
  EventListData? _eventListFromCache(List<dynamic>? cached) {
    if (cached == null) return null;
    try {
      final events = cached.map((json) => Event.fromJson(json)).toList();
      return EventListData(
        events: events,
        pagination: Pagination(
          currentPage: 1,
          lastPage: 1,
          perPage: events.length,
          total: events.length,
          from: 1,
          to: events.length,
        ),
        filters: const EventFilters(categories: []),
      );
    } catch (e) {
      return null;
    }
  }

  Future<ApiResponse<EventListData>> getEvents({
    String? search,
    int? categoryId,
    String? dateFrom,
    String? dateTo,
    String? status, // upcoming, ongoing
    bool? featured,
    String? location,
    String sortBy = 'start_date',
    String sortOrder = 'asc',
    int perPage = 15,
    int page = 1,
    bool useCache = true,
    bool cacheOnly = false,
  }) async {
    // Seules les requêtes sans recherche ni catégorie, page 1, sont mises en cache.
    final cacheable = search == null && categoryId == null && page == 1;
    // Une clé par requête : l'accueil (« à venir », 5) et la page Événements
    // (tout) ne doivent pas partager la même entrée.
    final cacheKey = CacheKeys.forQuery(
      'events',
      {
        'status': status,
        'featured': featured == true ? 1 : null,
        'location': location,
        'date_from': dateFrom,
        'date_to': dateTo,
        'sort_by': sortBy,
        'sort_order': sortOrder,
        'per_page': perPage,
      },
      languageCode: _localizationService.currentLanguageCode,
    );
    // Donnée (même périmée) à afficher si le réseau échoue.
    List<dynamic>? stale;

    ApiResponse<EventListData>? fallback() {
      final data = _eventListFromCache(stale);
      if (data == null) return null;
      return ApiResponse<EventListData>(
        success: true,
        message: 'Données depuis le cache (connexion indisponible)',
        data: data,
      );
    }

    if (cacheOnly) {
      // Dernière version connue, même périmée, sans réseau
      final data = cacheable
          ? _eventListFromCache(
              await _cacheService.getStaleData<List<dynamic>>(cacheKey),
            )
          : null;
      return data != null
          ? ApiResponse<EventListData>(success: true, data: data)
          : ApiResponse<EventListData>(success: false, message: 'Pas de cache');
    }

    try {
      if (cacheable) {
        // 1. Cache valide ou, hors ligne, dernière version connue même périmée
        if (_connectivityService.isOffline || useCache) {
          final cached = await _cacheService.getCachedData<List<dynamic>>(
            cacheKey,
            allowExpiredIfOffline: true,
          );
          final data = _eventListFromCache(cached);
          if (data != null) {
            return ApiResponse<EventListData>(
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
        return ApiResponse<EventListData>(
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
      if (dateFrom != null && dateFrom.isNotEmpty) {
        queryParams['date_from'] = dateFrom;
      }
      if (dateTo != null && dateTo.isNotEmpty) {
        queryParams['date_to'] = dateTo;
      }
      if (status != null && status.isNotEmpty) {
        queryParams['status'] = status;
      }
      if (location != null && location.isNotEmpty) {
        queryParams['location'] = location;
      }
      if (featured == true) {
        queryParams['featured'] = '1';
      }

      final request = _apiClient.dio.get(
        ApiConstants.events,
        queryParameters: queryParams,
      );
      // Avec une donnée de secours, on ne fait pas patienter l'utilisateur.
      final response = await (stale != null
          ? request.timeout(CacheService.staleFallbackTimeout)
          : request);

      final rawData = response.data as Map<String, dynamic>;
      final success = rawData['success'] as bool;
      final message = rawData['message'] as String?;

      if (success && rawData.containsKey('data')) {
        final dataSection = rawData['data'] as Map<String, dynamic>;

        if (dataSection.containsKey('events')) {
          try {
            final eventListData = EventListData.fromJson(dataSection);

            // `useCache: false` force seulement le réseau (rafraîchissement) :
            // le résultat est quand même enregistré, il servira hors ligne.
            if (cacheable) {
              await _cacheService.cacheData(
                cacheKey,
                eventListData.events.map((event) => event.toJson()).toList(),
                cacheDuration: const Duration(minutes: 30),
              );
            }

            return ApiResponse<EventListData>(
              success: success,
              message: message,
              data: eventListData,
            );
          } catch (e) {
            return ApiResponse<EventListData>(
              success: false,
              message: 'Erreur de parsing des données: $e',
            );
          }
        }
      }

      return ApiResponse<EventListData>(
        success: success,
        message: message ?? 'Réponse invalide',
      );
    } on DioException catch (e) {
      return fallback() ??
          ApiResponse<EventListData>(
            success: false,
            message: _handleDioError(e),
          );
    } catch (e) {
      // Inclut le dépassement de délai (TimeoutException)
      return fallback() ??
          ApiResponse<EventListData>(
            success: false,
            message: 'Une erreur inattendue s\'est produite',
          );
    }
  }

  /// Récupère les détails d'un événement par ID ou slug
  Future<ApiResponse<Event>> getEventById(dynamic id) async {
    final currentLang = _localizationService.currentLanguageCode;
    final cacheKey = 'event_detail_${id}_$currentLang';
    Map<String, dynamic>? stale;

    Future<ApiResponse<Event>?> fallback(String message) async {
      // 1. Fiche déjà ouverte en ligne ; 2. sinon, les informations de la liste
      //    où cet événement est apparu (fiche moins complète, mais mieux que rien).
      final cached = stale ??
          await _cacheService.findInCachedLists(
            prefix: 'events',
            languageCode: currentLang,
            items: (data) => data is List ? data : null,
            match: (item) => '${item['id']}' == '$id' || item['slug'] == id,
          );
      if (cached == null) return null;
      try {
        return ApiResponse<Event>(
          success: true,
          message: message,
          data: Event.fromJson(cached),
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
            ApiResponse<Event>(
              success: false,
              message: 'Mode hors ligne - Détails de l\'événement non disponibles. Connectez-vous pour les télécharger.',
            );
      }

      final request = _apiClient.dio.get(ApiConstants.eventsById(id));
      final response = await (stale != null
          ? request.timeout(CacheService.staleFallbackTimeout)
          : request);

      final eventData = response.data['data']['event'] as Map<String, dynamic>;
      final event = Event.fromJson(eventData);

      // Mettre en cache pour usage hors ligne
      await _cacheService.cacheData(cacheKey, eventData);

      return ApiResponse<Event>(
        success: response.data['success'],
        message: response.data['message'],
        data: event,
      );
    } on DioException catch (e) {
      // Réponse définitive du serveur (fiche supprimée, accès refusé) : pas de repli
      if (CacheService.isAuthoritativeError(e)) {
        return ApiResponse<Event>(
          success: false,
          message: _handleDioError(e),
        );
      }
      return await fallback('Données depuis le cache (connexion indisponible)') ??
          ApiResponse<Event>(
            success: false,
            message: _handleDioError(e),
          );
    } catch (e) {
      return await fallback('Données depuis le cache (connexion indisponible)') ??
          ApiResponse<Event>(
            success: false,
            message: 'Une erreur inattendue s\'est produite',
          );
    }
  }

  /// Enregistre un utilisateur pour un événement
  Future<ApiResponse<EventRegistrationResponse>> registerForEvent(
    int eventId,
    EventRegistrationRequest request,
  ) async {
    try {
      final response = await _apiClient.dio.post(
        ApiConstants.eventRegistration(eventId),
        data: request.toJson(),
      );

      final registrationData = response.data['data'] as Map<String, dynamic>;
      final registrationResponse = EventRegistrationResponse.fromJson(registrationData);

      return ApiResponse<EventRegistrationResponse>(
        success: response.data['success'],
        message: response.data['message'],
        data: registrationResponse,
      );
    } on DioException catch (e) {
      return ApiResponse<EventRegistrationResponse>(
        success: false,
        message: _handleDioError(e),
      );
    } catch (e) {
      return ApiResponse<EventRegistrationResponse>(
        success: false,
        message: 'Une erreur inattendue s\'est produite',
      );
    }
  }

  /// Annule l'inscription à un événement (nécessite authentification)
  Future<ApiResponse<void>> cancelEventRegistration(int eventId) async {
    try {
      final response = await _apiClient.dio.delete(
        ApiConstants.eventRegistrationCancel(eventId),
      );

      return ApiResponse<void>(
        success: response.data['success'],
        message: response.data['message'],
      );
    } on DioException catch (e) {
      return ApiResponse<void>(
        success: false,
        message: _handleDioError(e),
      );
    } catch (e) {
      return ApiResponse<void>(
        success: false,
        message: 'Une erreur inattendue s\'est produite',
      );
    }
  }

  /// Récupère les événements populaires/featured
  Future<ApiResponse<EventListData>> getFeaturedEvents({
    int perPage = 10,
  }) async {
    return getEvents(
      featured: true,
      sortBy: 'start_date',
      sortOrder: 'asc',
      perPage: perPage,
    );
  }

  /// Récupère les événements à venir
  Future<ApiResponse<EventListData>> getUpcomingEvents({
    int perPage = 15,
  }) async {
    return getEvents(
      status: 'upcoming',
      sortBy: 'start_date',
      sortOrder: 'asc',
      perPage: perPage,
    );
  }

  /// Récupère les événements en cours
  Future<ApiResponse<EventListData>> getOngoingEvents({
    int perPage = 15,
  }) async {
    return getEvents(
      status: 'ongoing',
      sortBy: 'start_date',
      sortOrder: 'asc',
      perPage: perPage,
    );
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