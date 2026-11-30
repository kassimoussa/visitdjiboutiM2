import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kDebugMode;
import 'api_constants.dart';
import '../services/anonymous_auth_service.dart';
import '../services/localization_service.dart';

import 'package:vd_gem/core/utils/app_logger.dart';
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  late final Dio _dio;
  final LocalizationService _localizationService = LocalizationService();

  Dio get dio => _dio;

  void init() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseUrl,
        headers: {
          ...ApiConstants.defaultHeaders,
          'Accept-Language': _localizationService.getApiLanguageHeader(),
        },
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 10),
        sendTimeout: const Duration(seconds: 10),
      ),
    );

    // Intercepteur pour l'authentification
    // ⚠️ Ne jamais logger options.headers : il contient le token Bearer.
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final String? token = AnonymousAuthService().authToken;

          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          // Toujours mettre à jour la langue pour chaque requête
          options.headers['Accept-Language'] = _localizationService.getApiLanguageHeader();

          logDebug(
            '[API REQUEST] ${options.method} ${options.path}'
            '${token == null ? ' (sans authentification)' : ''}',
          );
          return handler.next(options);
        },
        onResponse: (response, handler) {
          logDebug('[API RESPONSE] ${response.statusCode} ${response.requestOptions.path}');
          return handler.next(response);
        },
        onError: (error, handler) {
          logDebug(
            '[API ERROR] ${error.response?.statusCode ?? '-'} '
            '${error.requestOptions.path} : ${error.message}',
          );
          return handler.next(error);
        },
      ),
    );

    // Logs détaillés (corps des requêtes/réponses) : uniquement en debug,
    // et jamais les headers (token Authorization).
    if (kDebugMode) {
      _dio.interceptors.add(
        LogInterceptor(
          request: false,
          requestHeader: false,
          responseHeader: false,
          requestBody: true,
          responseBody: true,
          logPrint: (object) => logDebug('[API] $object'),
        ),
      );
    }
  }

  void setLanguage(String language) {
    _dio.options.headers['Accept-Language'] = language;
  }

  /// Met à jour le header Accept-Language avec les préférences actuelles
  void updateLanguageHeader() {
    final languageHeader = _localizationService.getApiLanguageHeader();
    _dio.options.headers['Accept-Language'] = languageHeader;
    logDebug('[API] Language header updated to: $languageHeader');
  }

  // HTTP Methods convenience functions
  Future<Response<dynamic>> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _dio.get(path, queryParameters: queryParameters, options: options);
  }

  Future<Response<dynamic>> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _dio.post(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<dynamic>> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _dio.put(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<dynamic>> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _dio.patch(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  Future<Response<dynamic>> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) {
    return _dio.delete(
      path,
      data: data,
      queryParameters: queryParameters,
      options: options,
    );
  }

  /// Envoyer le token FCM au backend
  Future<bool> sendFCMToken(String fcmToken, String pushProvider) async {
    try {
      logDebug('[API] Envoi du token FCM au backend...');

      final response = await post(
        ApiConstants.deviceUpdate,
        data: {
          'push_token': fcmToken,
          'push_provider': pushProvider,
          'notification_permission': true,
        },
      );

      if (response.statusCode == 200) {
        logDebug('[API] Token FCM envoyé avec succès');
        return true;
      } else {
        logDebug('[API] Erreur lors de l\'envoi du token: ${response.statusCode}');
        return false;
      }
    } catch (e) {
      logDebug('[API] Exception lors de l\'envoi du token FCM: $e');
      return false;
    }
  }
}
