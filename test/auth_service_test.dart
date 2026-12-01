import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vd_gem/core/api/api_client.dart';
import 'package:vd_gem/core/models/anonymous_user.dart';
import 'package:vd_gem/core/services/anonymous_auth_service.dart';

/// Faux serveur : enregistre chaque requête et répond selon la route.
class _FakeServer implements HttpClientAdapter {
  final List<RequestOptions> requests = [];
  int loginStatus = 200;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final (int status, Map<String, dynamic> body) = switch (options.path) {
      '/auth/login' when loginStatus == 200 => (
          200,
          {
            'success': true,
            'message': 'Connexion réussie',
            'data': {
              'user': {
                'id': 7,
                'name': 'Amina',
                'email': 'amina@example.com',
                'created_at': '2026-01-01',
                'updated_at': '2026-01-01',
              },
              'token': 'token-du-compte',
              'token_type': 'Bearer',
            },
          },
        ),
      '/auth/login' => (loginStatus, {'success': false, 'message': 'Identifiants invalides'}),
      '/auth/logout' => (200, {'success': true}),
      _ => (200, {'success': true, 'data': <String, dynamic>{}}),
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _storedAnonymous = {
  'anonymous_id': 'anon-123',
  'anonymous_token': 'token-anonyme',
  'device_id': 'device-abc',
};

void main() {
  final server = _FakeServer();
  final auth = AnonymousAuthService();

  setUpAll(() {
    ApiClient().init();
    ApiClient().dio.httpClientAdapter = server;
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues(Map.of(_storedAnonymous));
    server.requests.clear();
    server.loginStatus = 200;
    auth.debugResetForTest();
  });

  group('Utilisateur anonyme', () {
    test('au relancement, il est retrouvé dans le stockage sécurisé, sans réseau', () async {
      final ok = await auth.initializeAnonymousUser();

      expect(ok, isTrue);
      expect(auth.isAnonymousUser, isTrue);
      expect(auth.currentAnonymousUser!.anonymousId, 'anon-123');
      expect(auth.currentAuthToken, 'token-anonyme');
      expect(server.requests, isEmpty,
          reason: 'ne doit pas recréer un utilisateur (favoris et réservations perdus)');
    });

    test('son jeton est envoyé dans l\'en-tête Authorization', () async {
      await auth.initializeAnonymousUser();

      await ApiClient().dio.get('/pois');

      expect(server.requests.single.headers['Authorization'], 'Bearer token-anonyme');
    });
  });

  group("Préférences de l'utilisateur anonyme", () {
    test('sont relues au relancement', () async {
      await auth.initializeAnonymousUser();
      final custom = UserPreferences(
        language: 'en',
        pushNotifications: false,
        emailNotifications: true,
        favoriteCategories: const [3, 5],
        preferredRegions: const ['Tadjourah'],
      );
      await auth.updatePreferences(custom);

      auth.debugResetForTest(); // « relancement » de l'app
      await auth.initializeAnonymousUser();

      expect(auth.preferences.language, 'en');
      expect(auth.preferences.pushNotifications, isFalse);
      expect(auth.preferences.favoriteCategories, [3, 5]);
      expect(auth.preferences.preferredRegions, ['Tadjourah']);
    });

    test('ancienne valeur illisible : valeurs par défaut, sans erreur', () async {
      SharedPreferences.setMockInitialValues({
        'user_preferences': '{language: en, push_notifications: false}',
      });

      await auth.initializeAnonymousUser();

      expect(auth.preferences.language, 'fr');
    });
  });

  group('Compte utilisateur', () {
    test('connexion réussie : le jeton du compte remplace le jeton anonyme', () async {
      await auth.initializeAnonymousUser();

      final response = await auth.login(email: 'amina@example.com', password: 'secret');

      expect(response.isSuccess, isTrue);
      expect(auth.isLoggedIn, isTrue);
      expect(auth.currentUser!.name, 'Amina');
      expect(auth.currentAuthToken, 'token-du-compte');

      await ApiClient().dio.get('/pois');
      expect(server.requests.last.headers['Authorization'], 'Bearer token-du-compte');
    });

    test('la session est retrouvée au relancement', () async {
      await auth.login(email: 'amina@example.com', password: 'secret');

      auth.debugResetForTest(); // « relancement » de l'app
      await auth.initializeAnonymousUser();

      expect(auth.isLoggedIn, isTrue);
      expect(auth.currentAuthToken, 'token-du-compte');
    });

    test('connexion refusée : rien n\'est stocké', () async {
      server.loginStatus = 401;
      await auth.initializeAnonymousUser();

      final response = await auth.login(email: 'amina@example.com', password: 'faux');

      expect(response.isSuccess, isFalse);
      expect(auth.isLoggedIn, isFalse);
      expect(auth.currentAuthToken, 'token-anonyme');
    });

    test('déconnexion : le jeton du compte et les réservations en cache sont effacés', () async {
      await auth.login(email: 'amina@example.com', password: 'secret');
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('reservations_cache_test', '{}');

      await auth.logout();

      expect(auth.isLoggedIn, isFalse);
      expect(auth.currentAuthToken, isNot('token-du-compte'));
      expect(prefs.containsKey('reservations_cache_test'), isFalse,
          reason: 'données personnelles en clair dans SharedPreferences');
      expect(
        server.requests.where((r) => r.path == '/auth/logout').single.headers['Authorization'],
        'Bearer token-du-compte',
      );
      auth.debugResetForTest();
      await auth.loadStoredUserData();
      expect(auth.isLoggedIn, isFalse, reason: 'la session ne doit pas revenir au relancement');
    });
  });
}
