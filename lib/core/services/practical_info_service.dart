import '../api/api_client.dart';
import '../api/api_constants.dart';
import '../models/api_response.dart';
import '../models/practical_info.dart';
import '../utils/retry_helper.dart';
import 'cache_service.dart';
import 'connectivity_service.dart';
import 'localization_service.dart';

/// Récupère le contenu de l'écran « Infos pratiques » depuis l'API.
///
/// Stratégie : réseau d'abord (contenu toujours à jour), puis repli sur la
/// dernière version mise en cache — y compris hors ligne ou si le serveur est
/// indisponible. Le cache est propre à chaque langue.
class PracticalInfoService {
  static final PracticalInfoService _instance = PracticalInfoService._internal();
  factory PracticalInfoService() => _instance;
  PracticalInfoService._internal();

  final ApiClient _apiClient = ApiClient();
  final CacheService _cacheService = CacheService();
  final ConnectivityService _connectivityService = ConnectivityService();
  final LocalizationService _localizationService = LocalizationService();

  String get _cacheKey =>
      'practical_info_${_localizationService.currentLanguageCode}';

  Future<ApiResponse<PracticalInfo>> getPracticalInfo() async {
    final cacheKey = _cacheKey;

    if (_connectivityService.isOffline) {
      final cached = await _readCache(cacheKey);
      if (cached != null) {
        return ApiResponse<PracticalInfo>(
          success: true,
          message: 'Mode hors ligne - Données depuis le cache',
          data: cached,
        );
      }
      return ApiResponse<PracticalInfo>(
        success: false,
        message: 'Mode hors ligne - Infos pratiques non disponibles.',
      );
    }

    try {
      final response = await RetryHelper.apiCall(
        apiRequest: () => _apiClient.dio.get(ApiConstants.practicalInfo),
        maxAttempts: 2,
        operationName: 'Chargement infos pratiques',
      );

      final raw = response.data;
      if (raw is Map<String, dynamic> && raw['success'] == true) {
        final data = raw['data'];
        final json = data is Map<String, dynamic> ? data['practical_info'] : null;
        if (json is Map<String, dynamic>) {
          final info = PracticalInfo.fromJson(json);
          // 7 jours : disponible hors ligne même si le serveur est injoignable.
          await _cacheService.cacheData(cacheKey, json, isOfflineData: true);
          return ApiResponse<PracticalInfo>(success: true, data: info);
        }
      }

      return await _fallbackToCache(
        cacheKey,
        raw is Map<String, dynamic> ? raw['message']?.toString() : null,
      );
    } catch (e) {
      return await _fallbackToCache(cacheKey, RetryHelper.getErrorMessage(e));
    }
  }

  Future<PracticalInfo?> _readCache(String cacheKey) async {
    final cached = await _cacheService.getCachedData<Map<String, dynamic>>(
      cacheKey,
      allowExpiredIfOffline: true,
    );
    if (cached == null) return null;
    try {
      return PracticalInfo.fromJson(cached);
    } catch (_) {
      return null;
    }
  }

  Future<ApiResponse<PracticalInfo>> _fallbackToCache(
    String cacheKey,
    String? errorMessage,
  ) async {
    final cached = await _readCache(cacheKey);
    if (cached != null) {
      return ApiResponse<PracticalInfo>(
        success: true,
        message: 'Données depuis le cache',
        data: cached,
      );
    }
    return ApiResponse<PracticalInfo>(
      success: false,
      message: errorMessage ?? 'Erreur lors du chargement des infos pratiques',
    );
  }
}
