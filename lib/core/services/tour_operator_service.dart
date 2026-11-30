import 'package:dio/dio.dart';
import '../models/tour_operator.dart';
import '../models/api_response.dart';
import '../api/api_client.dart';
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
    String path,
  ) {
    return _cacheService.fetchCached<Map<String, dynamic>>(
      key: CacheKeys.forQuery(
        keyPrefix,
        keyParams,
        languageCode: _localizationService.currentLanguageCode,
      ),
      fetch: () async {
        final response = await _apiClient.dio.get(path);
        if (response.statusCode == 200) {
          return response.data as Map<String, dynamic>;
        }
        throw Exception('Erreur de chargement ($path): ${response.statusCode}');
      },
      parse: (body) => body,
      ttl: const Duration(minutes: 30),
    );
  }

  /// Récupère tous les opérateurs touristiques
  Future<ApiResponse<List<TourOperator>>> getTourOperators() async {
    try {
      final body = await _cachedGet('operators_list', const {}, '/tour-operators');
      final List<dynamic> data = body['data'] ?? [];
      final List<TourOperator> operators = [];

      for (var json in data) {
        try {
          operators.add(TourOperator.fromJson(json as Map<String, dynamic>));
        } catch (e) {
          // Ignorer les opérateurs avec des données invalides
          continue;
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