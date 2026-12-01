import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vd_gem/core/api/api_client.dart';
import 'package:vd_gem/core/services/anonymous_auth_service.dart';
import 'package:vd_gem/core/services/favorites_service.dart';

/// Faux serveur des favoris : répond, ou échoue comme sans réseau.
class _FakeServer implements HttpClientAdapter {
  bool offline = false;
  bool mainEndpointDown = false;
  List<Map<String, dynamic>> serverFavorites = [];
  final List<String> calls = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add('${options.method} ${options.path}');
    if (offline) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    }
    final (int status, Object body) = switch (options.path) {
      '/favorites' when mainEndpointDown => (500, {'success': false}),
      '/favorites' => (
          200,
          {
            'success': true,
            'data': {'favorites': serverFavorites},
          },
        ),
      '/favorites/pois' => (
          200,
          {
            'success': true,
            'data': {
              'pois': serverFavorites.where((f) => f['type'] == 'poi').toList(),
            },
          },
        ),
      _ => (200, {'success': true}),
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

void main() {
  final server = _FakeServer();
  final favorites = FavoritesService();

  setUpAll(() {
    ApiClient().init();
    ApiClient().dio.httpClientAdapter = server;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({
      'anonymous_id': 'anon-1',
      'anonymous_token': 'token-anonyme',
      'device_id': 'device-1',
    });
    AnonymousAuthService().debugResetForTest();
    await AnonymousAuthService().initializeAnonymousUser();
    favorites.clearCache();
    server
      ..offline = false
      ..mainEndpointDown = false
      ..serverFavorites = []
      ..calls.clear();
  });

  group('Ajout et retrait', () {
    test('un lieu ajouté est favori, puis ne l\'est plus après retrait', () async {
      expect(await favorites.isPoiFavorite(42), isFalse);

      expect(await favorites.addPoiToFavorites(42), isTrue);
      expect(await favorites.isPoiFavorite(42), isTrue);
      expect(server.calls, contains('POST /favorites/pois/42'));

      expect(await favorites.removePoiFromFavorites(42), isTrue);
      expect(await favorites.isPoiFavorite(42), isFalse);
    });

    test('ajouter deux fois le même lieu ne le duplique pas', () async {
      await favorites.addPoiToFavorites(42);
      expect(await favorites.addPoiToFavorites(42), isFalse);
      expect(await favorites.getFavoritesCount(), 1);
    });

    test('hors ligne, l\'ajout reste enregistré localement', () async {
      server.offline = true;

      expect(await favorites.addPoiToFavorites(7), isTrue);

      favorites.clearCache(); // relecture depuis le stockage
      expect(await favorites.isPoiFavorite(7), isTrue);
    });

    test('toggle bascule l\'état d\'un événement', () async {
      await favorites.toggleEventFavorite(3);
      expect(await favorites.isEventFavorite(3), isTrue);
      await favorites.toggleEventFavorite(3);
      expect(await favorites.isEventFavorite(3), isFalse);
    });
  });

  group('Synchronisation depuis le serveur (démarrage)', () {
    test('reprend la liste du serveur, rangée par type', () async {
      server.serverFavorites = [
        {'id': 1, 'type': 'poi'},
        {'id': 2, 'type': 'event'},
        {'id': 3, 'type': 'tour'},
        {'id': 4, 'type': 'activity'},
      ];

      await favorites.syncFromAPI();

      expect(await favorites.isPoiFavorite(1), isTrue);
      expect(await favorites.isEventFavorite(2), isTrue);
      expect(await favorites.isTourFavorite(3), isTrue);
      expect(await favorites.isActivityFavorite(4), isTrue);
    });

    test('serveur injoignable : les favoris locaux sont conservés (régression)', () async {
      await favorites.addPoiToFavorites(10);
      await favorites.addEventToFavorites(20);
      server.offline = true;

      await favorites.syncFromAPI();

      favorites.clearCache();
      expect(await favorites.isPoiFavorite(10), isTrue);
      expect(await favorites.isEventFavorite(20), isTrue);
    });

    test('seuls les lieux reçus (repli) : les autres catégories sont conservées', () async {
      await favorites.addEventToFavorites(20);
      server
        ..mainEndpointDown = true
        ..serverFavorites = [
          {'id': 11, 'type': 'poi'},
        ];

      await favorites.syncFromAPI();

      favorites.clearCache();
      expect(await favorites.isPoiFavorite(11), isTrue);
      expect(await favorites.isEventFavorite(20), isTrue);
    });

    test('prévient les écrans qui affichent les favoris', () async {
      server.serverFavorites = [
        {'id': 1, 'type': 'poi'},
      ];
      final notified = favorites.favoritesStream.first;

      await favorites.syncFromAPI();

      await expectLater(notified, completes);
    });
  });
}
