import 'package:dio/dio.dart';
import '../models/tour_operator.dart';
import '../models/api_response.dart';
import '../api/api_client.dart';
import '../utils/app_logger.dart';
import '../utils/cache_keys.dart';
import 'cache_service.dart';
import 'localization_service.dart';

/// Service pour gérer les opérateurs touristiques
class TourOperatorService {
  final ApiClient _apiClient = ApiClient();
  final CacheService _cacheService = CacheService();
  final LocalizationService _localizationService = LocalizationService();

  /// GET mis en cache (par langue) : cache valide d'abord, sinon réseau, et
  /// dernière réponse connue si le réseau échoue.
  Future<Map<String, dynamic>> _cachedGet(
    String keyPrefix,
    Map<String, Object?> keyParams,
    String path, {
    Map<String, dynamic>? queryParameters,
  }) {
    return _cacheService.fetchCached<Map<String, dynamic>>(
      key: CacheKeys.forQuery(
        keyPrefix,
        keyParams,
        languageCode: _localizationService.currentLanguageCode,
      ),
      fetch: () async {
        final response = await _apiClient.dio.get(
          path,
          queryParameters: queryParameters,
        );
        if (response.statusCode == 200) {
          return response.data as Map<String, dynamic>;
        }
        throw Exception('Erreur de chargement ($path): ${response.statusCode}');
      },
      parse: (body) => body,
      ttl: const Duration(minutes: 30),
    );
  }

  /// Taille de page demandée : le maximum accepté par l'API (au-delà, elle
  /// répond par une erreur de validation sur `per_page`). Sans ce paramètre
  /// l'API ne renvoie que 15 opérateurs par page.
  static const int pageSize = 50;

  /// Garde-fou : nombre maximum de pages lues (soit 1 000 opérateurs).
  static const int _maxPages = 20;

  Future<Map<String, dynamic>> _operatorsPage(int page) {
    final query = {'page': page, 'per_page': pageSize};
    return _cachedGet(
      'operators_list',
      query,
      '/tour-operators',
      queryParameters: query,
    );
  }

  /// Page de la liste, ou `null` si elle ne peut pas être chargée.
  Future<Map<String, dynamic>?> _tryOperatorsPage(int page) async {
    try {
      return await _operatorsPage(page);
    } catch (e) {
      logDebug('[OPERATORS] Page $page indisponible: $e');
      return null;
    }
  }

  /// Nombre total de pages annoncé par l'API (1 si absent).
  int _lastPage(Map<String, dynamic> body) {
    final pagination = body['pagination'];
    final last = pagination is Map ? pagination['last_page'] : null;
    final pages = last is int ? last : int.tryParse('$last') ?? 1;
    return pages.clamp(1, _maxPages);
  }

  /// Récupère **tous** les opérateurs touristiques (toutes les pages de l'API).
  ///
  /// La première page est obligatoire : sans elle, c'est un échec. Les suivantes
  /// sont lues en parallèle ; si l'une échoue (et n'a pas de version en cache),
  /// les opérateurs des autres pages s'affichent quand même et la page manquante
  /// est redemandée à la prochaine ouverture.
  Future<ApiResponse<List<TourOperator>>> getTourOperators() async {
    try {
      final first = await _operatorsPage(1);
      final bodies = <Map<String, dynamic>>[first];

      final lastPage = _lastPage(first);
      if (lastPage > 1) {
        final others = await Future.wait([
          for (var page = 2; page <= lastPage; page++) _tryOperatorsPage(page),
        ]);
        bodies.addAll(others.whereType<Map<String, dynamic>>());
      }

      final List<TourOperator> operators = [];
      final seenIds = <int>{};
      for (final body in bodies) {
        final List<dynamic> data = body['data'] ?? [];
        for (var json in data) {
          try {
            final operator = TourOperator.fromJson(json as Map<String, dynamic>);
            // Une page décalée entre deux requêtes peut répéter un opérateur
            if (seenIds.add(operator.id)) operators.add(operator);
          } catch (e) {
            // Ignorer les opérateurs avec des données invalides
            continue;
          }
        }
      }

      return ApiResponse<List<TourOperator>>(
        success: true,
        data: operators,
        message: 'Opérateurs chargés avec succès',
      );
    } on DioException catch (e) {
      return ApiResponse<List<TourOperator>>(
        success: false,
        message: _handleDioError(e),
      );
    } catch (e) {
      return ApiResponse<List<TourOperator>>(
        success: false,
        message: 'Opérateurs non disponibles. Vérifiez votre connexion internet.',
      );
    }
  }

  /// Récupère un opérateur par son ID
  Future<ApiResponse<TourOperator>> getTourOperatorById(int id) async {
    try {
      final body = await _cachedGet('operators_detail', {'id': id}, '/tour-operators/$id');

      return ApiResponse<TourOperator>(
        success: true,
        data: TourOperator.fromJson(body['data']),
        message: 'Opérateur chargé avec succès',
      );
    } on DioException catch (e) {
      return ApiResponse<TourOperator>(
        success: false,
        message: _handleDioError(e),
      );
    } catch (e) {
      return ApiResponse<TourOperator>(
        success: false,
        message: 'Opérateur non disponible. Vérifiez votre connexion internet.',
      );
    }
  }

  /// Génère des données de test vides (plus de données factices)
  Future<ApiResponse<List<TourOperator>>> getMockTourOperators() async {
    await Future.delayed(const Duration(milliseconds: 100));
    
    return ApiResponse<List<TourOperator>>(
      success: true,
      message: 'Opérateurs disponibles via les POIs',
      data: [],
    );
  }

  String _handleDioError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return 'Connexion lente. Veuillez réessayer.';
      case DioExceptionType.badResponse:
        return 'Erreur serveur (${e.response?.statusCode})';
      case DioExceptionType.cancel:
        return 'Requête annulée';
      default:
        return 'Erreur de connexion. Vérifiez votre internet.';
    }
  }
}