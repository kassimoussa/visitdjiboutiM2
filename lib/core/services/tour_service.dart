import '../api/api_client.dart';
import '../api/api_constants.dart';
import '../models/tour.dart';
import '../models/tour_reservation.dart';
import '../utils/cache_keys.dart';
import 'cache_service.dart';
import 'localization_service.dart';

class TourService {
  static final TourService _instance = TourService._internal();
  factory TourService() => _instance;
  TourService._internal();

  final ApiClient _apiClient = ApiClient();
  final CacheService _cacheService = CacheService();
  final LocalizationService _localizationService = LocalizationService();

  Future<TourListResponse> getTours({
    String? search,
    int? operatorId,
    TourType? type,
    TourDifficulty? difficulty,
    int? minPrice,
    int? maxPrice,
    int? maxDurationHours,
    String? dateFrom,
    bool? featured,
    double? latitude,
    double? longitude,
    int? radius,
    String sortBy = 'created_at',
    String sortOrder = 'desc',
    int perPage = 15,
    int page = 1,
    bool useCache = true,
  }) async {
    // print('[TOUR SERVICE] Requête API vers: ${ApiConstants.tours}');

    final queryParameters = <String, dynamic>{
      'sort_by': sortBy,
      'sort_order': sortOrder,
      'per_page': perPage,
      'page': page,
    };

    if (search != null && search.isNotEmpty) {
      queryParameters['search'] = search;
    }
    if (operatorId != null) {
      queryParameters['operator_id'] = operatorId;
    }
    if (type != null) {
      queryParameters['type'] = type.name;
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
    if (maxDurationHours != null) {
      queryParameters['max_duration_hours'] = maxDurationHours;
    }
    if (dateFrom != null) {
      queryParameters['date_from'] = dateFrom;
    }
    if (featured != null) {
      queryParameters['featured'] = featured ? 1 : 0;
    }
    if (latitude != null) {
      queryParameters['latitude'] = latitude;
    }
    if (longitude != null) {
      queryParameters['longitude'] = longitude;
    }
    if (radius != null) {
      queryParameters['radius'] = radius;
    }

    Future<Map<String, dynamic>> fetch() async {
      final response = await _apiClient.get(
        ApiConstants.tours,
        queryParameters: queryParameters,
      );
      if (response.statusCode == 200) {
        return response.data as Map<String, dynamic>;
      }
      throw Exception('Erreur lors du chargement des tours: ${response.statusCode}');
    }

    // Seules les requêtes simples (page 1, sans recherche ni position GPS) sont
    // mises en cache, avec une clé par requête et par langue.
    final cacheable = page == 1 && (search == null || search.isEmpty) && latitude == null;
    if (!cacheable) {
      return TourListResponse.fromJson(await fetch());
    }

    final cacheKey = CacheKeys.forQuery(
      'tours_list',
      {...queryParameters}..remove('page'),
      languageCode: _localizationService.currentLanguageCode,
    );
    return _cacheService.fetchCached<TourListResponse>(
      key: cacheKey,
      fetch: fetch,
      parse: TourListResponse.fromJson,
      useCache: useCache,
      ttl: const Duration(minutes: 30),
    );
  }

  Future<Tour> getTourDetails(dynamic id) async {
    final lang = _localizationService.currentLanguageCode;
    try {
      // Réseau d'abord (détails à jour) ; la dernière fiche connue sert de secours.
      return await _cacheService.fetchCached<Tour>(
        key: 'tours_detail_${id}_$lang',
        fetch: () async {
          final response = await _apiClient.get('${ApiConstants.tours}/$id');
          if (response.statusCode == 200) {
            return response.data as Map<String, dynamic>;
          }
          throw Exception('Tour non trouvé: ${response.statusCode}');
        },
        parse: (body) => Tour.fromJson(
          (body['data'] as Map<String, dynamic>)['tour'] as Map<String, dynamic>,
        ),
        useCache: false,
      );
    } catch (e) {
      // Fiche jamais ouverte en ligne : on utilise les informations de la liste
      // où ce circuit est apparu (moins complètes, mais mieux que rien).
      final item = await _cacheService.findInCachedLists(
        prefix: 'tours_list',
        languageCode: lang,
        items: (data) => data is Map && data['data'] is Map
            ? (data['data'] as Map)['tours'] as List<dynamic>?
            : null,
        match: (item) => '${item['id']}' == '$id' || item['slug'] == id,
      );
      if (item != null) {
        try {
          return Tour.fromJson(item);
        } catch (_) {
          // Liste illisible : on retombe sur l'erreur d'origine
        }
      }
      rethrow;
    }
  }

  /// Récupérer les tours mis en avant (featured).
  ///
  /// S'appuie sur [getTours], qui met chaque requête en cache (par langue) et
  /// retombe sur la dernière réponse connue si le réseau échoue.
  Future<TourListResponse> getFeaturedTours({
    int limit = 10,
    int page = 1,
    bool useCache = true,
  }) async {
    var response = await getTours(
      featured: true,
      perPage: limit,
      page: page,
      sortBy: 'created_at',
      sortOrder: 'desc',
      useCache: useCache,
    );

    // Fallback : si aucun tour featured, charger tous les tours
    if (response.success && response.data.tours.isEmpty) {
      response = await getTours(
        perPage: limit,
        page: page,
        sortBy: 'created_at',
        sortOrder: 'desc',
        useCache: useCache,
      );
    }

    return response;
  }

  /// Créer une réservation pour un tour
  Future<TourReservationResponse> createReservation({
    required int tourId,
    required int numberOfPeople,
    String? guestName,
    String? guestEmail,
    String? guestPhone,
    String? notes,
  }) async {
    // print('[TOUR SERVICE] Création réservation tour: $tourId');

    final requestData = <String, dynamic>{
      'number_of_people': numberOfPeople,
    };

    if (notes != null && notes.isNotEmpty) {
      requestData['notes'] = notes;
    }

    // Pour utilisateurs non authentifiés (invités)
    if (guestName != null) {
      requestData['guest_name'] = guestName;
    }
    if (guestEmail != null) {
      requestData['guest_email'] = guestEmail;
    }
    if (guestPhone != null) {
      requestData['guest_phone'] = guestPhone;
    }

    // print('[TOUR SERVICE] Données réservation: $requestData');

    try {
      final response = await _apiClient.post(
        ApiConstants.tourReservationCreate(tourId),
        data: requestData,
      );

      // print('[TOUR SERVICE] Statut réservation: ${response.statusCode}');
      // print('[ TOUR SERVICE] Réponse réservation: ${response.data}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        final reservationResponse = TourReservationResponse.fromJson(response.data);
        // print('[ TOUR SERVICE] Réservation créée: ID ${reservationResponse.reservation.id}');
        return reservationResponse;
      } else {
        throw Exception('Erreur lors de la réservation: ${response.statusCode}');
      }
    } catch (e) {
      // print('[ TOUR SERVICE] Erreur réservation: $e');
      rethrow;
    }
  }

  /// Récupérer la liste de mes réservations
  Future<TourReservationListResponse> getMyReservations({
    ReservationStatus? status,
    int page = 1,
    int perPage = 20,
  }) async {
    // print('[ TOUR SERVICE] Récupération mes réservations tours');

    final queryParameters = <String, dynamic>{
      'page': page,
      'per_page': perPage,
    };

    if (status != null) {
      queryParameters['status'] = status.name;
    }

    try {
      final response = await _apiClient.get(
        ApiConstants.tourReservations,
        queryParameters: queryParameters,
      );

      // print('[ TOUR SERVICE] Statut mes réservations: ${response.statusCode}');

      if (response.statusCode == 200) {
        try {
          // print('[ TOUR SERVICE] Parsing response data...');

          // Debug: afficher les données de la première réservation
          if (response.data['data'] != null &&
              response.data['data']['data'] is List &&
              (response.data['data']['data'] as List).isNotEmpty) {
            final firstReservation = (response.data['data']['data'] as List).first;
            // print('[ TOUR SERVICE] Première réservation tour keys: ${firstReservation['tour']?.keys.toList()}');
            // print('[ TOUR SERVICE] Tour title: ${firstReservation['tour']?['title']}');
            // print('[ TOUR SERVICE] Tour slug: ${firstReservation['tour']?['slug']}');
          }

          final reservationListResponse = TourReservationListResponse.fromJson(response.data);
          // print('[ TOUR SERVICE] Réservations chargées: ${reservationListResponse.data.data.length}');

          // Debug: afficher le titre du tour de la première réservation
          if (reservationListResponse.data.data.isNotEmpty) {
            final firstRes = reservationListResponse.data.data.first;
            // print('[ TOUR SERVICE] Première réservation tour title après parsing: ${firstRes.tour?.title}');
            // print('[ TOUR SERVICE] Première réservation displayTitle: ${firstRes.tour?.displayTitle}');
          }

          return reservationListResponse;
        } catch (parseError) {
          // print('[ TOUR SERVICE] Erreur parsing: $parseError');
          // print('[ TOUR SERVICE] Stack trace: $stackTrace');
          // print('[ TOUR SERVICE] Response data: ${response.data}');
          rethrow;
        }
      }
      else {
        throw Exception('Erreur lors du chargement des réservations: ${response.statusCode}');
      }
    } catch (e) {
      // print('[ TOUR SERVICE] Erreur mes réservations: $e');
      // print('[ TOUR SERVICE] Stack trace generale: $stackTrace');
      rethrow;
    }
  }

  /// Récupérer les détails d'une réservation
  Future<TourReservation> getReservationDetails(int reservationId) async {
    // print('[ TOUR SERVICE] Récupération détails réservation: $reservationId');

    try {
      final response = await _apiClient.get(
        ApiConstants.tourReservationById(reservationId),
      );

      // print('[ TOUR SERVICE] Statut détails réservation: ${response.statusCode}');

      if (response.statusCode == 200) {
        final data = response.data['data'] as Map<String, dynamic>;
        final reservation = TourReservation.fromJson(data);
        // print('[ TOUR SERVICE] Détails réservation chargés: ID ${reservation.id}');
        return reservation;
      } else {
        throw Exception('Réservation non trouvée: ${response.statusCode}');
      }
    } catch (e) {
      // print('[ TOUR SERVICE] Erreur détails réservation: $e');
      rethrow;
    }
  }

  /// Mettre à jour une réservation
  Future<TourReservationResponse> updateReservation({
    required int reservationId,
    int? numberOfPeople,
    String? notes,
  }) async {
    // print('[ TOUR SERVICE] Modification réservation: $reservationId');

    final requestData = <String, dynamic>{};

    if (numberOfPeople != null) {
      requestData['number_of_people'] = numberOfPeople;
    }
    if (notes != null) {
      requestData['notes'] = notes;
    }

    // print('[ TOUR SERVICE] Données modification: $requestData');

    try {
      final response = await _apiClient.patch(
        ApiConstants.tourReservationUpdate(reservationId),
        data: requestData,
      );

      // print('[ TOUR SERVICE] Statut modification: ${response.statusCode}');

      if (response.statusCode == 200) {
        final reservationResponse = TourReservationResponse.fromJson(response.data);
        // print('[ TOUR SERVICE] Réservation modifiée avec succès');
        return reservationResponse;
      } else {
        throw Exception('Erreur lors de la modification: ${response.statusCode}');
      }
    } catch (e) {
      // print('[ TOUR SERVICE] Erreur modification: $e');
      rethrow;
    }
  }

  /// Annuler une réservation
  Future<TourReservationResponse> cancelReservation(int reservationId) async {
    // print('[ TOUR SERVICE] Annulation réservation: $reservationId');

    try {
      final response = await _apiClient.patch(
        ApiConstants.tourReservationCancel(reservationId),
      );

      // print('[ TOUR SERVICE] Statut annulation: ${response.statusCode}');

      if (response.statusCode == 200) {
        final reservationResponse = TourReservationResponse.fromJson(response.data);
        // print('[ TOUR SERVICE] Réservation annulée avec succès');
        return reservationResponse;
      } else {
        throw Exception('Erreur lors de lannulation: ${response.statusCode}');
      }
    } catch (e) {
      // print('[ TOUR SERVICE] Erreur annulation: $e');
      rethrow;
    }
  }

  /// Supprimer une réservation définitivement
  Future<bool> deleteReservationPermanently({
    required int reservationId,
  }) async {
    // print('[ TOUR SERVICE] Suppression définitive réservation: $reservationId');

    try {
      final response = await _apiClient.delete(
        ApiConstants.tourReservationById(reservationId),
      );

      // print('[ TOUR SERVICE] Statut suppression définitive: ${response.statusCode}');

      if (response.statusCode == 200) {
        // print('[ TOUR SERVICE] Réservation supprimée définitivement avec succès');
        return true;
      }
      else {
        throw Exception('Erreur lors de la suppression définitive');
      }
    } catch (e) {
      // print('[ TOUR SERVICE] Erreur suppression définitive: $e');
      rethrow;
    }
  }
}