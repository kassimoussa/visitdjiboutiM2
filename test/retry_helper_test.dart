import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vd_gem/core/api/api_client.dart';
import 'package:vd_gem/core/services/localization_service.dart';
import 'package:vd_gem/core/utils/retry_helper.dart';

DioException _dio(DioExceptionType type, {int? status}) {
  final options = RequestOptions(path: '/test');
  return DioException(
    requestOptions: options,
    type: type,
    response: status == null
        ? null
        : Response(requestOptions: options, statusCode: status),
  );
}

void main() {
  // Le changement de langue met aussi à jour l'en-tête de l'API.
  setUpAll(() => ApiClient().init());

  group('Délai entre deux tentatives (exponential backoff)', () {
    test('1 s, 2 s, 4 s, 8 s avec les valeurs par défaut', () {
      expect(RetryHelper.retryDelay(attempt: 1), const Duration(seconds: 1));
      expect(RetryHelper.retryDelay(attempt: 2), const Duration(seconds: 2));
      expect(RetryHelper.retryDelay(attempt: 3), const Duration(seconds: 4));
      expect(RetryHelper.retryDelay(attempt: 4), const Duration(seconds: 8));
    });

    test('plafonné à maxDelay', () {
      expect(RetryHelper.retryDelay(attempt: 10), const Duration(seconds: 10));
      expect(
        RetryHelper.retryDelay(attempt: 5, maxDelay: 8000),
        const Duration(seconds: 8),
      );
    });

    test('la première nouvelle tentative attend (régression : 0 ms avant)', () {
      expect(RetryHelper.retryDelay(attempt: 1), greaterThan(Duration.zero));
    });
  });

  group('Erreurs qui méritent une nouvelle tentative', () {
    test('problèmes de réseau : oui', () {
      for (final type in [
        DioExceptionType.connectionTimeout,
        DioExceptionType.sendTimeout,
        DioExceptionType.receiveTimeout,
        DioExceptionType.connectionError,
      ]) {
        expect(RetryHelper.shouldRetryByDefault(_dio(type)), isTrue, reason: '$type');
      }
    });

    test('erreur serveur 5xx : oui ; erreur client 4xx : non', () {
      expect(
        RetryHelper.shouldRetryByDefault(_dio(DioExceptionType.badResponse, status: 503)),
        isTrue,
      );
      for (final status in [400, 401, 403, 404, 422]) {
        expect(
          RetryHelper.shouldRetryByDefault(_dio(DioExceptionType.badResponse, status: status)),
          isFalse,
          reason: 'HTTP $status',
        );
      }
    });

    test('requête annulée ou certificat invalide : non', () {
      expect(RetryHelper.shouldRetryByDefault(_dio(DioExceptionType.cancel)), isFalse);
      expect(RetryHelper.shouldRetryByDefault(_dio(DioExceptionType.badCertificate)), isFalse);
    });
  });

  group('execute()', () {
    test('réussit après des échecs réseau, sans dépasser maxAttempts', () async {
      var calls = 0;
      final result = await RetryHelper.execute<String>(
        operation: () async {
          calls++;
          if (calls < 3) throw _dio(DioExceptionType.connectionError);
          return 'ok';
        },
        initialDelay: 1,
      );
      expect(result, 'ok');
      expect(calls, 3);
    });

    test('abandonne après maxAttempts et relance la dernière erreur', () async {
      var calls = 0;
      await expectLater(
        RetryHelper.execute<void>(
          operation: () async {
            calls++;
            throw _dio(DioExceptionType.connectionError);
          },
          maxAttempts: 3,
          initialDelay: 1,
        ),
        throwsA(isA<DioException>()),
      );
      expect(calls, 3);
    });

    test('une erreur 404 n\'est pas retentée', () async {
      var calls = 0;
      await expectLater(
        RetryHelper.execute<void>(
          operation: () async {
            calls++;
            throw _dio(DioExceptionType.badResponse, status: 404);
          },
          initialDelay: 1,
        ),
        throwsA(isA<DioException>()),
      );
      expect(calls, 1);
    });
  });

  group('Messages d\'erreur traduits', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('suivent la langue choisie', () async {
      final error = _dio(DioExceptionType.connectionError);

      await LocalizationService().setLanguage('fr');
      expect(RetryHelper.getErrorMessage(error), contains('Erreur de connexion'));

      await LocalizationService().setLanguage('en');
      expect(RetryHelper.getErrorMessage(error), contains('Connection error'));

      await LocalizationService().setLanguage('ar');
      expect(RetryHelper.getErrorMessage(error), contains('خطأ في الاتصال'));
    });

    test('ne révèlent jamais le détail technique d\'une exception', () async {
      await LocalizationService().setLanguage('fr');
      final message = RetryHelper.getErrorMessage(Exception('SQLSTATE[42S02] secret'));
      expect(message, isNot(contains('SQLSTATE')));
      expect(message, isNotEmpty);
    });
  });
}
