import 'dart:async';
import 'dart:math' as math;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'l10n_helper.dart';

/// Helper pour gérer les retries avec exponential backoff
class RetryHelper {
  /// Exécute une fonction avec retry logic
  ///
  /// [operation] - La fonction à exécuter
  /// [maxAttempts] - Nombre maximum de tentatives (défaut: 3)
  /// [initialDelay] - Délai initial en millisecondes (défaut: 1000ms)
  /// [maxDelay] - Délai maximum en millisecondes (défaut: 10000ms)
  /// [backoffMultiplier] - Multiplicateur pour exponential backoff (défaut: 2)
  /// [shouldRetry] - Fonction pour déterminer si on doit réessayer (optionnel)
  static Future<T> execute<T>({
    required Future<T> Function() operation,
    int maxAttempts = 3,
    int initialDelay = 1000,
    int maxDelay = 10000,
    double backoffMultiplier = 2.0,
    bool Function(Object error)? shouldRetry,
  }) async {
    int attempt = 0;

    while (true) {
      attempt++;

      try {
        return await operation();
      } catch (error) {
        final isLastAttempt = attempt >= maxAttempts;

        // Vérifier si on doit réessayer
        final shouldRetryError = shouldRetry?.call(error) ?? _defaultShouldRetry(error);

        if (isLastAttempt || !shouldRetryError) {
          // print('[RETRY] Échec après $attempt tentative(s): $error');
          rethrow;
        }

        // Attendre avant de réessayer (exponential backoff)
        await Future.delayed(
          retryDelay(
            attempt: attempt,
            initialDelay: initialDelay,
            maxDelay: maxDelay,
            backoffMultiplier: backoffMultiplier,
          ),
        );
      }
    }
  }

  /// Délai avant la nouvelle tentative qui suit l'échec n° [attempt] (1, 2…) :
  /// `initialDelay × multiplier^(attempt-1)`, plafonné à [maxDelay].
  /// Avec les valeurs par défaut : 1 s, 2 s, 4 s, 8 s, 10 s…
  ///
  /// (Avant le 01/12/2026, la formule donnait 0 ms puis 2 s, 4 s : la première
  /// nouvelle tentative partait sans attendre.)
  @visibleForTesting
  static Duration retryDelay({
    required int attempt,
    int initialDelay = 1000,
    int maxDelay = 10000,
    double backoffMultiplier = 2.0,
  }) {
    final ms = initialDelay * math.pow(backoffMultiplier, attempt - 1);
    return Duration(milliseconds: math.min(ms, maxDelay).toInt());
  }

  /// Détermine si une erreur mérite une nouvelle tentative (réseau, 5xx…).
  @visibleForTesting
  static bool shouldRetryByDefault(Object error) => _defaultShouldRetry(error);

  /// Détermine par défaut si une erreur devrait être retried
  static bool _defaultShouldRetry(Object error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.connectionError:
          return true; // Retry pour erreurs de connexion

        case DioExceptionType.badResponse:
          // Retry seulement pour les erreurs serveur (5xx)
          final statusCode = error.response?.statusCode;
          return statusCode != null && statusCode >= 500;

        case DioExceptionType.cancel:
          return false; // Ne pas retry si annulé

        case DioExceptionType.badCertificate:
          return false; // Ne pas retry pour problème de certificat

        case DioExceptionType.unknown:
          return true; // Retry pour erreurs inconnues
      }
    }

    // Retry pour TimeoutException et SocketException
    return error.toString().contains('Timeout') ||
        error.toString().contains('Socket') ||
        error.toString().contains('Network');
  }

  /// Wrapper spécifique pour les requêtes API
  static Future<T> apiCall<T>({
    required Future<T> Function() apiRequest,
    int maxAttempts = 3,
    String? operationName,
  }) async {
    return execute<T>(
      operation: () async {
        if (operationName != null) {
          // print('[API RETRY] Exécution: $operationName');
        }
        return await apiRequest();
      },
      maxAttempts: maxAttempts,
      initialDelay: 1000, // 1 seconde
      maxDelay: 8000, // 8 secondes max
      backoffMultiplier: 2.0,
      shouldRetry: (error) {
        final shouldRetry = _defaultShouldRetry(error);
        if (operationName != null && shouldRetry) {
          // print('[API RETRY] $operationName - Erreur détectée, retry...');
        }
        return shouldRetry;
      },
    );
  }

  /// Retry avec callback de progression
  static Future<T> executeWithProgress<T>({
    required Future<T> Function() operation,
    required void Function(int attempt, int maxAttempts) onRetry,
    int maxAttempts = 3,
    int initialDelay = 1000,
  }) async {
    int attempt = 0;

    while (true) {
      attempt++;

      try {
        onRetry(attempt, maxAttempts);
        return await operation();
      } catch (error) {
        final isLastAttempt = attempt >= maxAttempts;

        if (isLastAttempt || !_defaultShouldRetry(error)) {
          rethrow;
        }

        await Future.delayed(
          retryDelay(attempt: attempt, initialDelay: initialDelay),
        );
      }
    }
  }

  /// Crée un message d'erreur lisible depuis une DioException
  static String getErrorMessage(Object error) {
    final l10n = currentL10n();
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
          return l10n.retryConnectionTimeout;
        case DioExceptionType.sendTimeout:
          return l10n.retrySendTimeout;
        case DioExceptionType.receiveTimeout:
          return l10n.retryReceiveTimeout;
        case DioExceptionType.connectionError:
          return l10n.retryConnectionError;
        case DioExceptionType.badResponse:
          final statusCode = error.response?.statusCode;
          if (statusCode != null) {
            if (statusCode >= 500) {
              return l10n.retryServerError;
            } else if (statusCode == 401 || statusCode == 403) {
              return l10n.retrySessionExpired;
            } else if (statusCode == 404) {
              return l10n.retryNotFound;
            } else if (statusCode >= 400) {
              return l10n.retryBadRequest;
            }
          }
          return l10n.retryBadResponse;
        case DioExceptionType.cancel:
          return l10n.retryCancelled;
        case DioExceptionType.badCertificate:
          return l10n.retryBadCertificate;
        case DioExceptionType.unknown:
          if (error.message?.contains('Network') ?? false) {
            return l10n.retryNetworkError;
          }
          return l10n.retryUnknownError;
      }
    }

    // Fallback générique - ne jamais exposer les détails techniques
    return l10n.retryGenericError;
  }

  /// Vérifie si une erreur est une erreur réseau
  static bool isNetworkError(Object error) {
    if (error is DioException) {
      return error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.sendTimeout ||
          error.type == DioExceptionType.receiveTimeout ||
          error.type == DioExceptionType.connectionError;
    }

    final errorStr = error.toString();
    return errorStr.contains('Network') ||
        errorStr.contains('Socket') ||
        errorStr.contains('Connection');
  }

  /// Vérifie si une erreur est une erreur serveur (5xx)
  static bool isServerError(Object error) {
    if (error is DioException && error.response != null) {
      final statusCode = error.response!.statusCode;
      return statusCode != null && statusCode >= 500;
    }
    return false;
  }
}

/// Extension pour faciliter l'utilisation de retry sur Future
extension RetryExtension<T> on Future<T> Function() {
  /// Exécute cette fonction avec retry logic
  Future<T> withRetry({
    int maxAttempts = 3,
    int initialDelay = 1000,
  }) {
    return RetryHelper.execute(
      operation: this,
      maxAttempts: maxAttempts,
      initialDelay: initialDelay,
    );
  }

  /// Exécute cette fonction avec retry logic pour API
  Future<T> withApiRetry({
    int maxAttempts = 3,
    String? operationName,
  }) {
    return RetryHelper.apiCall(
      apiRequest: this,
      maxAttempts: maxAttempts,
      operationName: operationName,
    );
  }
}
