import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vd_gem/core/api/api_client.dart';
import 'package:vd_gem/core/services/anonymous_auth_service.dart';
import 'package:vd_gem/core/services/connectivity_service.dart';
import 'package:vd_gem/core/services/favorites_service.dart';

/// Faux serveur des favoris, fidèle au backend Laravel actuel :
/// `POST /favorites/{type}/{id}` **bascule** le favori (toggleFavorite) et
/// renvoie `is_favorited` ; `DELETE` le retire.
class _FakeServer implements HttpClientAdapter {
  bool offline = false;
  bool mainEndpointDown = false;
  bool writesFail = false;
  final Set<int> missingIds = {};

  /// Favoris côté serveur, par type d'API ('pois', 'events', 'tours', 'activities').
  final Map<String, Set<int>> stored = {};
  final List<String> calls = [];

  static const _typeOf = {
    'pois': 'poi',
    'events': 'event',
    'tours': 'tour',
    'activities': 'activity',
  };

  void reset() {
    offline = false;
    mainEndpointDown = false;
    writesFail = false;
    missingIds.clear();
    stored.clear();
    calls.clear();
  }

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
    final parts = options.path.split('/'); // ['', 'favorites', type, id]
    final (int status, Object body) = switch (options.method) {
      'GET' when options.path == '/favorites' && mainEndpointDown => (500, {'success': false}),
      'GET' when options.path == '/favorites' => (
          200,
          {
            'success': true,
            'data': {
              'favorites': [
                for (final e in stored.entries)
                  for (final id in e.value) {'id': id, 'type': _typeOf[e.key]},
              ],
            },
          },
        ),
      'GET' when options.path == '/favorites/pois' => (
          200,
          {
            'success': true,
            'data': {
              'pois': [
                for (final id in stored['pois'] ?? <int>{}) {'id': id},
              ],
            },
          },
        ),
      'POST' || 'DELETE' when writesFail => (503, {'success': false}),
      'POST' || 'DELETE' when missingIds.contains(int.parse(parts[3])) => (404, {'success': false}),
      'POST' => _toggle(parts[2], int.parse(parts[3])),
      'DELETE' => (
          200,
          {
            'success': true,
            'data': {'is_favorited': false, 'removed': stored[parts[2]]?.remove(int.parse(parts[3])) ?? false},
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

  (int, Object) _toggle(String type, int id) {
    final set = stored.putIfAbsent(type, () => {});
    final nowFavorited = set.contains(id) ? !set.remove(id) : set.add(id);
    return (
      200,
      {
        'success': true,
        'data': {'is_favorited': nowFavorited, 'action': nowFavorited ? 'added' : 'removed'},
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
    favorites.startPendingSync();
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
    server.reset();
    ConnectivityService().debugSetOnline(true);
  });

  group('Ajout et retrait', () {
    test('un lieu ajouté est favori, et l\'est aussi sur le serveur', () async {
      expect(await favorites.addPoiToFavorites(42), isTrue);
      expect(await favorites.isPoiFavorite(42), isTrue);
      expect(server.stored['pois'], contains(42));

      expect(await favorites.removePoiFromFavorites(42), isTrue);
      expect(await favorites.isPoiFavorite(42), isFalse);
      expect(server.stored['pois'], isNot(contains(42)));
    });

    test('ajouter deux fois le même lieu ne le duplique pas', () async {
      await favorites.addPoiToFavorites(42);
      expect(await favorites.addPoiToFavorites(42), isFalse);
      expect(await favorites.getFavoritesCount(), 1);
    });

    test('toggle bascule l\'état d\'un événement', () async {
      await favorites.toggleEventFavorite(3);
      expect(await favorites.isEventFavorite(3), isTrue);
      await favorites.toggleEventFavorite(3);
      expect(await favorites.isEventFavorite(3), isFalse);
    });

    test('POST qui bascule : un favori déjà présent sur le serveur n\'est pas retiré',
        () async {
      // Ajouté depuis un autre appareil : le serveur l'a, le téléphone non.
      server.stored['pois'] = {5};

      await favorites.addPoiToFavorites(5);

      expect(server.stored['pois'], contains(5),
          reason: 'le backend bascule ; l\'app doit renvoyer l\'ajout');
    });

    test('élément supprimé du serveur (404) : pas mis en attente', () async {
      server.missingIds.add(99);
      await favorites.addPoiToFavorites(99);
      expect(await favorites.pendingChangesCount(), 0);
    });
  });

  group('File des modifications faites hors ligne', () {
    test('un ajout hors ligne est gardé localement et mis en attente', () async {
      server.offline = true;

      expect(await favorites.addPoiToFavorites(7), isTrue);

      favorites.clearCache();
      expect(await favorites.isPoiFavorite(7), isTrue);
      expect(await favorites.pendingChangesCount(), 1);
    });

    test('au retour du réseau, la file est envoyée au serveur', () async {
      server.offline = true;
      await favorites.addPoiToFavorites(7);
      await favorites.addEventToFavorites(8);

      server.offline = false;
      await favorites.flushPendingChanges();

      expect(server.stored['pois'], contains(7));
      expect(server.stored['events'], contains(8));
      expect(await favorites.pendingChangesCount(), 0);
    });

    test('ajouter puis retirer hors ligne : une seule modification (retrait)', () async {
      server
        ..stored['pois'] = {7}
        ..offline = true;
      await favorites.syncFromAPI(); // sans effet : hors ligne
      await favorites.addPoiToFavorites(7);
      await favorites.removePoiFromFavorites(7);
      expect(await favorites.pendingChangesCount(), 1);

      server.offline = false;
      await favorites.flushPendingChanges();

      expect(server.stored['pois'], isNot(contains(7)));
    });

    test('toujours hors ligne : la file est conservée pour plus tard', () async {
      server.offline = true;
      await favorites.addPoiToFavorites(7);

      await favorites.flushPendingChanges();

      expect(await favorites.pendingChangesCount(), 1);
    });

    test('la synchronisation du démarrage n\'écrase pas un ajout fait hors ligne', () async {
      server.offline = true;
      await favorites.addPoiToFavorites(7);
      server.offline = false;

      await favorites.syncFromAPI();

      favorites.clearCache();
      expect(await favorites.isPoiFavorite(7), isTrue);
      expect(server.stored['pois'], contains(7));
    });

    test('envoi encore impossible mais liste reçue : l\'ajout en attente est réappliqué',
        () async {
      server.offline = true;
      await favorites.addPoiToFavorites(7);
      server
        ..offline = false
        ..writesFail = true;

      await favorites.syncFromAPI();

      favorites.clearCache();
      expect(await favorites.isPoiFavorite(7), isTrue);
      expect(await favorites.pendingChangesCount(), 1);
    });

    test('le retour du réseau déclenche l\'envoi automatique', () async {
      server.offline = true;
      ConnectivityService().debugSetOnline(false);
      await favorites.addPoiToFavorites(7);

      server.offline = false;
      ConnectivityService().debugSetOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(server.stored['pois'], contains(7));
      expect(await favorites.pendingChangesCount(), 0);
    });
  });

  group('Synchronisation depuis le serveur (démarrage)', () {
    test('reprend la liste du serveur, rangée par type', () async {
      server.stored
        ..['pois'] = {1}
        ..['events'] = {2}
        ..['tours'] = {3}
        ..['activities'] = {4};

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
        ..stored['pois'] = {11};

      await favorites.syncFromAPI();

      favorites.clearCache();
      expect(await favorites.isPoiFavorite(11), isTrue);
      expect(await favorites.isEventFavorite(20), isTrue);
    });

    test('prévient les écrans qui affichent les favoris', () async {
      server.stored['pois'] = {1};
      final notified = favorites.favoritesStream.first;

      await favorites.syncFromAPI();

      await expectLater(notified, completes);
    });
  });
}
