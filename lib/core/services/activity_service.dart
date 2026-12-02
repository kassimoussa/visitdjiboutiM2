import '../api/api_client.dart';
import '../api/api_constants.dart';
import '../models/activity.dart';
import '../models/simple_activity.dart';
import '../models/activity_registration.dart';
import '../utils/cache_keys.dart';
import 'cache_service.dart';
import 'localization_service.dart';

class ActivityService {
  static final ActivityService _instance = ActivityService._internal();
  factory ActivityService() => _instance;
  ActivityService._internal();

  final ApiClient _apiClient = ApiClient();
  final CacheService _cacheService = CacheService();
  final LocalizationService _localizationService = LocalizationService();

  /// Récupérer la liste des activités avec filtres
  Future<ActivityListResponse> getActivities({
    String? search,
    String? region,
    ActivityDifficulty? difficulty,
    int? minPrice,
    int? maxPrice,
    bool? hasSpots,
    String sortBy = 'created_at',
    String sortOrder = 'desc',
    int perPage = 15,
    int page = 1,
    bool useCache = true,
  }) async {
    // print('[ACTIVITY SERVICE] Requête API vers: ${ApiConstants.activities}');

    final queryParameters = <String, dynamic>{
      'sort_by': sortBy,
      'sort_order': sortOrder,
      'per_page': perPage,
      'page': page,
    };

    if (search != null && search.isNotEmpty) {
      queryParameters['search'] = search;
    }
    if (region != null && region.isNotEmpty) {
      queryParameters['region'] = region;
    }
    if (difficulty != null) {
      queryParameters['difficulty'] = difficulty.name;
    }
    if (minPrice != null) {
      queryParameters['min_price'] = minPrice;
    }
    if (maxPrice != null) {
      queryParameters['max_price'] = maxPrice;
    }
    if (hasSpots != null) {
      queryParameters['has_spots'] = hasSpots ? 1 : 0;
    }

    Future<Map<String, dynamic>> fetch() async {
      final response = await _apiClient.get(
        ApiConstants.activities,
        queryParameters: queryParameters,
      );
      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Erreur lors du chargement des activités: ${response.statusCode}');
    }

    // Seules les requêtes simples (page 1, sans recherche) sont mises en cache,
    // avec une clé par requête et par langue.
    final cacheable = page == 1 && (search == null || search.isEmpty);
    if (!cacheable) {
      return ActivityListResponse.fromJson(await fetch());
    }

    final cacheKey = CacheKeys.forQuery(
      'activities_list',
      {...queryParameters}..remove('page'),
      languageCode: _localizationService.currentLanguageCode,
    );
    return _cacheService.fetchCached<ActivityListResponse>(
      key: cacheKey,
      fetch: fetch,
      parse: ActivityListResponse.fromJson,
      useCache: useCache,
      ttl: const Duration(minutes: 30),
    );
  }

  /// Récupérer les détails d'une activité
  Future<Activity> getActivityDetails(dynamic id) async {
    final lang = _localizationService.currentLanguageCode;
    try {
      // Réseau d'abord (détails à jour) ; la dernière fiche connue sert de secours.
      return await _cacheService.fetchCached<Activity>(
        key: 'activities_detail_${id}_$lang',
        fetch: () async {
          final response = await _apiClient.get(ApiConstants.activityById(id));
          if (response.statusCode == 200) {
            return response.data as Map<String, dynamic>;
          }
          throw Exception('Activité non trouvée: ${response.statusCode}');
        },
        parse: (body) => Activity.fromJson(body['data'] as Map<String, dynamic>),
        useCache: false,
      );
    } catch (e) {
      // Fiche jamais ouverte en ligne : on utilise les informations de la liste
      // où cette activité est apparue (moins complètes, mais mieux que rien).
      final item = await _cacheService.findInCachedLists(
        prefix: 'activities_list',
        languageCode: lang,
        items: (data) => data is Map ? data['data'] as List<dynamic>? : null,
        match: (item) => '${item['id']}' == '$id' || item['slug'] == id,
      );
      if (item != null) {
        try {
          return Activity.fromJson(item);
        } catch (_) {
          // Liste illisible : on retombe sur l'erreur d'origine
        }
      }
      rethrow;
    }
  }

  /// Récupérer les activités à proximité (GPS)
  Future<List<Activity>> getNearbyActivities({
    required double latitude,
    required double longitude,
    int radius = 50,
    int perPage = 15,
  }) async {
    // print('[ACTIVITY SERVICE] Récupération activités à proximité');

    final queryParameters = <String, dynamic>{
      'latitude': latitude,
      'longitude': longitude,
      'radius': radius,
      'per_page': perPage,
    };

    try {
      final response = await _apiClient.get(
        ApiConstants.activitiesNearby,
        queryParameters: queryParameters,
      );

      if (response.statusCode == 200) {
        final data = response.data['data'] as List;
        final activities = data.map((item) => Activity.fromJson(item)).toList();
        // print('[ACTIVITY SERVICE] Activités à proximité: ${activities.length}');
        return activities;
      } else {
        throw Exception('Erreur lors du chargement des activités à proximité');
      }
    } catch (e) {
      // print('[ACTIVITY SERVICE] Erreur: $e');
      rethrow;
    }
  }

  /// Récupérer les activités mises en avant (pour page d'accueil).
  ///
  /// Mises en cache par langue ; si le réseau échoue, la dernière liste connue
  /// est retournée (liste vide s'il n'y en a pas).
  Future<List<SimpleActivity>> getFeaturedActivities({
    int limit = 5,
    bool useCache = true,
    bool cacheOnly = false,
  }) async {
    try {
      final cacheKey = CacheKeys.forQuery(
        'activities_featured',
        {'per_page': limit},
        languageCode: _localizationService.currentLanguageCode,
      );
      return await _cacheService.fetchCached<List<SimpleActivity>>(
        key: cacheKey,
        fetch: () async {
          final response = await _apiClient.get(
            ApiConstants.activities,
            queryParameters: {
              'featured': 1,
              'per_page': limit,
            },
          );
          if (response.statusCode == 200) {
            return response.data as Map<String, dynamic>;
          }
          throw Exception('Erreur lors du chargement des activités: ${response.statusCode}');
        },
        parse: (body) => (body['data'] as List)
            .map((item) => SimpleActivity.fromJson(item as Map<String, dynamic>))
            .toList(),
        useCache: useCache,
        cacheOnly: cacheOnly,
        ttl: const Duration(minutes: 30),
      );
    } catch (e) {
      return [];
    }
  }

  /// S'inscrire à une activité
  Future<ActivityRegistrationResponse> registerToActivity({
    required int activityId,
    required int numberOfPeople,
    String? preferredDate,
    String? specialRequirements,
    String? medicalConditions,
    String? guestName,
    String? guestEmail,
    String? guestPhone,
  }) async {
    // print('[ACTIVITY SERVICE] Inscription à l\'activité: $activityId');

    final body = <String, dynamic>{
      'number_of_people': numberOfPeople,
    };

    if (preferredDate != null && preferredDate.isNotEmpty) {
      body['preferred_date'] = preferredDate;
    }
    if (specialRequirements != null && specialRequirements.isNotEmpty) {
      body['special_requirements'] = specialRequirements;
    }
    if (medicalConditions != null && medicalConditions.isNotEmpty) {
      body['medical_conditions'] = medicalConditions;
    }
    if (guestName != null && guestName.isNotEmpty) {
      body['guest_name'] = guestName;
    }
    if (guestEmail != null && guestEmail.isNotEmpty) {
      body['guest_email'] = guestEmail;
    }
    if (guestPhone != null && guestPhone.isNotEmpty) {
      body['guest_phone'] = guestPhone;
    }

    // print('[ACTIVITY SERVICE] Body inscription: $body');

    try {
      final response = await _apiClient.post(
        ApiConstants.activityRegister(activityId),
        data: body,
      );

      // print('[ACTIVITY SERVICE] Statut inscription: ${response.statusCode}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final registrationResponse = ActivityRegistrationResponse.fromJson(response.data);
        // print('[ACTIVITY SERVICE] Inscription créée: ID ${registrationResponse.data.id}');
        return registrationResponse;
      } else {
        throw Exception('Erreur lors de l\'inscription: ${response.statusCode}');
      }
    } catch (e) {
      // print('[ACTIVITY SERVICE] Erreur inscription: $e');
      rethrow;
    }
  }

  /// Récupérer mes inscriptions
  Future<ActivityRegistrationListResponse> getMyRegistrations({
    String? status,
    int perPage = 15,
    int page = 1,
  }) async {
    // print('[ACTIVITY SERVICE] Récupération de mes inscriptions');

    final queryParameters = <String, dynamic>{
      'per_page': perPage,
      'page': page,
    };

    if (status != null && status.isNotEmpty) {
      queryParameters['status'] = status;
    }

    try {
      final response = await _apiClient.get(
        ApiConstants.activityRegistrations,
        queryParameters: queryParameters,
      );

      // print('[ACTIVITY SERVICE] Statut réponse inscriptions: ${response.statusCode}');

      if (response.statusCode == 200) {
        final registrationListResponse = ActivityRegistrationListResponse.fromJson(response.data);
        // print('[ACTIVITY SERVICE] Inscriptions récupérées: ${registrationListResponse.data.length}');
        return registrationListResponse;
      } else {
        throw Exception('Erreur lors du chargement des inscriptions');
      }
    } catch (e) {
      // print('[ACTIVITY SERVICE] Erreur: $e');
      rethrow;
    }
  }

  /// Annuler une inscription
  Future<bool> cancelRegistration({
    required int registrationId,
    String? reason,
  }) async {
    // print('[ACTIVITY SERVICE] Annulation inscription: $registrationId');

    final body = <String, dynamic>{};
    if (reason != null && reason.isNotEmpty) {
      body['reason'] = reason;
    }

    try {
      final response = await _apiClient.patch(
        ApiConstants.activityRegistrationCancel(registrationId),
        data: body,
      );

      // print('[ACTIVITY SERVICE] Statut annulation: ${response.statusCode}');

      if (response.statusCode == 200) {
        // print('[ACTIVITY SERVICE] Inscription annulée avec succès');
        return true;
      } else {
        throw Exception('Erreur lors de l\'annulation');
      }
    } catch (e) {
      // print('[ACTIVITY SERVICE] Erreur annulation: $e');
      rethrow;
    }
  }

  /// Supprimer une inscription définitivement
  Future<bool> deleteRegistrationPermanently({
    required int registrationId,
  }) async {
    // print('[ACTIVITY SERVICE] Suppression définitive inscription: $registrationId');

    try {
      final response = await _apiClient.delete(
        ApiConstants.activityRegistrationDelete(registrationId),
      );

      // print('[ACTIVITY SERVICE] Statut suppression définitive: ${response.statusCode}');

      if (response.statusCode == 200) {
        // print('[ACTIVITY SERVICE] Inscription supprimée définitivement avec succès');
        return true;
      } else {
        throw Exception('Erreur lors de la suppression définitive');
      }
    } catch (e) {
      // print('[ACTIVITY SERVICE] Erreur suppression définitive: $e');
      rethrow;
    }
  }
}
