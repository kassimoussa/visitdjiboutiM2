import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vd_gem/core/services/cache_service.dart';
import 'package:vd_gem/core/services/connectivity_service.dart';
import 'package:vd_gem/core/utils/cache_keys.dart';

/// Écrit directement une entrée de cache avec un âge donné.
Future<void> _putEntry(
  String key,
  Object data, {
  required Duration age,
  Duration ttl = const Duration(minutes: 10),
}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
    key,
    jsonEncode({
      'data': data,
      'timestamp': DateTime.now().subtract(age).millisecondsSinceEpoch,
      'duration': ttl.inMilliseconds,
      'isOfflineData': false,
    }),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ConnectivityService().debugSetOnline(true);
  });

  group('CacheKeys.forQuery', () {
    test('ne dépend pas de l\'ordre des paramètres', () {
      final a = CacheKeys.forQuery('pois_all', {'per_page': 15, 'sort_by': 'name'}, languageCode: 'fr');
      final b = CacheKeys.forQuery('pois_all', {'sort_by': 'name', 'per_page': 15}, languageCode: 'fr');
      expect(a, b);
    });

    test('deux requêtes différentes ont deux clés différentes', () {
      final home = CacheKeys.forQuery('pois_all', {'per_page': 15}, languageCode: 'fr');
      final discover = CacheKeys.forQuery('pois_all', {'per_page': 100}, languageCode: 'fr');
      final featured = CacheKeys.forQuery('pois_all', {'per_page': 15, 'featured': true}, languageCode: 'fr');
      expect({home, discover, featured}, hasLength(3));
    });

    test('la langue fait partie de la clé', () {
      final fr = CacheKeys.forQuery('events', {'per_page': 5}, languageCode: 'fr');
      final ar = CacheKeys.forQuery('events', {'per_page': 5}, languageCode: 'ar');
      expect(fr, isNot(ar));
      expect(fr, endsWith('_fr'));
    });

    test('ignore les paramètres null ou vides', () {
      final a = CacheKeys.forQuery('tours', {'per_page': 5, 'search': null, 'type': ''}, languageCode: 'en');
      final b = CacheKeys.forQuery('tours', {'per_page': 5}, languageCode: 'en');
      expect(a, b);
    });

    test('garde le préfixe (purges par préfixe) et reste une clé de cache valide', () {
      final key = CacheKeys.forQuery('pois_Djibouti', {'per_page': 20}, languageCode: 'fr');
      expect(key, startsWith('pois_'));
      expect(CacheKeys.isValidCacheKey(key), isTrue);
    });

    test('empreinte stable d\'un lancement à l\'autre', () {
      // Valeurs figées (FNV-1a 32 bits calculé indépendamment) : si elles changent,
      // tous les caches déjà présents sur les appareils sont perdus.
      expect(
        CacheKeys.forQuery('pois_all', {'per_page': 15}, languageCode: 'fr'),
        'pois_all_01f0ad93_fr',
      );
      expect(
        CacheKeys.forQuery('pois_all', {'per_page': 15, 'featured': true}, languageCode: 'fr'),
        'pois_all_a49fc994_fr',
      );
    });
  });

  group('CacheService : données périmées conservées', () {
    test('une entrée périmée n\'est plus « valide » mais reste disponible en secours', () async {
      await _putEntry('pois_x', [1, 2], age: const Duration(hours: 3), ttl: const Duration(hours: 2));

      expect(await CacheService().getCachedData<List<dynamic>>('pois_x', allowExpiredIfOffline: false), isNull);
      expect(await CacheService().getStaleData<List<dynamic>>('pois_x'), [1, 2]);
      // Toujours là après la lecture (elle n'a pas été supprimée)
      expect((await SharedPreferences.getInstance()).containsKey('pois_x'), isTrue);
    });

    test('hors ligne, la donnée périmée est servie par getCachedData', () async {
      await _putEntry('pois_x', [1], age: const Duration(hours: 3), ttl: const Duration(hours: 2));
      ConnectivityService().debugSetOnline(false);

      expect(await CacheService().getCachedData<List<dynamic>>('pois_x'), [1]);
    });

    test('une entrée plus vieille que maxStaleAge est supprimée', () async {
      await _putEntry('pois_old', [9], age: CacheService.maxStaleAge + const Duration(days: 1));

      expect(await CacheService().getStaleData<List<dynamic>>('pois_old'), isNull);
      expect((await SharedPreferences.getInstance()).containsKey('pois_old'), isFalse);
    });

    test('clearExpiredCache garde le périmé récent et supprime le trop vieux', () async {
      await _putEntry('pois_recent', [1], age: const Duration(hours: 5), ttl: const Duration(hours: 2));
      await _putEntry('events_old', [2], age: CacheService.maxStaleAge + const Duration(days: 2));
      await _putEntry('activities_month', [4], age: const Duration(days: 30));
      await _putEntry('tours_list_ok', [3], age: const Duration(days: 2));

      await CacheService().clearExpiredCache();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('pois_recent'), isTrue, reason: 'périmé mais récent : sert hors ligne');
      expect(prefs.containsKey('tours_list_ok'), isTrue);
      expect(prefs.containsKey('activities_month'), isTrue, reason: 'un mois : encore utile hors ligne');
      expect(prefs.containsKey('events_old'), isFalse, reason: 'trop vieux');
    });
  });

  group('CacheService.fetchCached', () {
    Map<String, dynamic> body(int n) => {'items': List.generate(n, (i) => i)};
    int parse(Map<String, dynamic> b) => (b['items'] as List).length;

    test('réseau OK : retourne le résultat et le met en cache', () async {
      final result = await CacheService().fetchCached<int>(
        key: 'tours_list_a',
        fetch: () async => body(3),
        parse: parse,
      );
      expect(result, 3);
      expect(await CacheService().getStaleData<Map<String, dynamic>>('tours_list_a'), body(3));
    });

    test('cache valide : aucun appel réseau', () async {
      await _putEntry('tours_list_b', body(2), age: const Duration(minutes: 1));
      var calls = 0;

      final result = await CacheService().fetchCached<int>(
        key: 'tours_list_b',
        fetch: () async {
          calls++;
          return body(9);
        },
        parse: parse,
      );
      expect(result, 2);
      expect(calls, 0);
    });

    test('cache valide mais useCache=false : rafraîchit depuis le réseau', () async {
      await _putEntry('tours_list_c', body(2), age: const Duration(minutes: 1));

      final result = await CacheService().fetchCached<int>(
        key: 'tours_list_c',
        fetch: () async => body(7),
        parse: parse,
        useCache: false,
      );
      expect(result, 7);
    });

    test('réseau en échec : retombe sur la donnée périmée', () async {
      await _putEntry('tours_list_d', body(4), age: const Duration(hours: 5));

      final result = await CacheService().fetchCached<int>(
        key: 'tours_list_d',
        fetch: () async => throw Exception('pas de connexion'),
        parse: parse,
      );
      expect(result, 4);
    });

    test('réseau qui ne répond pas : retombe sur la donnée périmée après le délai', () async {
      await _putEntry('tours_list_e', body(5), age: const Duration(hours: 5));
      final never = Completer<Map<String, dynamic>>();
      final stopwatch = Stopwatch()..start();

      final result = await CacheService().fetchCached<int>(
        key: 'tours_list_e',
        fetch: () => never.future,
        parse: parse,
        staleTimeout: const Duration(milliseconds: 150),
      );
      expect(result, 5);
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('réseau en échec et rien en cache : l\'erreur est propagée', () async {
      await expectLater(
        CacheService().fetchCached<int>(
          key: 'tours_list_f',
          fetch: () async => throw Exception('pas de connexion'),
          parse: parse,
        ),
        throwsException,
      );
    });

    test('hors ligne : sert le cache sans toucher au réseau', () async {
      await _putEntry('tours_list_g', body(6), age: const Duration(days: 2));
      ConnectivityService().debugSetOnline(false);
      var calls = 0;

      final result = await CacheService().fetchCached<int>(
        key: 'tours_list_g',
        fetch: () async {
          calls++;
          return body(1);
        },
        parse: parse,
      );
      expect(result, 6);
      expect(calls, 0);
    });

    test('hors ligne sans cache : erreur explicite', () async {
      ConnectivityService().debugSetOnline(false);
      await expectLater(
        CacheService().fetchCached<int>(key: 'tours_list_h', fetch: () async => body(1), parse: parse),
        throwsException,
      );
    });

    test('un corps illisible n\'écrase pas le bon cache', () async {
      await _putEntry('tours_list_i', body(4), age: const Duration(hours: 5));

      final result = await CacheService().fetchCached<int>(
        key: 'tours_list_i',
        fetch: () async => {'oops': true}, // pas de clé 'items' → parse échoue
        parse: parse,
      );
      expect(result, 4, reason: 'retombe sur l\'ancienne donnée');
      expect(await CacheService().getStaleData<Map<String, dynamic>>('tours_list_i'), body(4));
    });
  });

  group('CacheService.fetchCached : pannes et réponses définitives', () {
    Map<String, dynamic> body(int n) => {'items': List.generate(n, (i) => i)};
    int parse(Map<String, dynamic> b) => (b['items'] as List).length;

    DioException http(int status) => DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: RequestOptions(path: '/x'), statusCode: status),
        );

    for (final status in [401, 403, 404, 410]) {
      test('HTTP $status : réponse définitive, pas de repli sur l\'ancienne version', () async {
        await _putEntry('reservations_x', body(3), age: const Duration(hours: 5));

        await expectLater(
          CacheService().fetchCached<int>(
            key: 'reservations_x',
            fetch: () async => throw http(status),
            parse: parse,
          ),
          throwsA(isA<DioException>()),
        );
      });
    }

    test('HTTP 500 : panne du serveur, on retombe sur l\'ancienne version', () async {
      await _putEntry('tours_list_s', body(3), age: const Duration(hours: 5));

      final result = await CacheService().fetchCached<int>(
        key: 'tours_list_s',
        fetch: () async => throw http(500),
        parse: parse,
      );
      expect(result, 3);
    });

    test('coupure réseau : on retombe sur l\'ancienne version', () async {
      await _putEntry('tours_list_t', body(2), age: const Duration(hours: 5));

      final result = await CacheService().fetchCached<int>(
        key: 'tours_list_t',
        fetch: () async => throw DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.connectionError,
        ),
        parse: parse,
      );
      expect(result, 2);
    });
  });

  group('CacheService.findInCachedLists', () {
    test('retrouve un élément dans les listes de la bonne langue uniquement', () async {
      await _putEntry('pois_aaaa_fr', [{'id': 1, 'name': 'Lac Assal'}], age: const Duration(hours: 1));
      await _putEntry('pois_bbbb_en', [{'id': 1, 'name': 'Lake Assal'}], age: const Duration(hours: 1));

      final fr = await CacheService().findInCachedLists(
        prefix: 'pois',
        languageCode: 'fr',
        items: (d) => d is List ? d : null,
        match: (i) => i['id'] == 1,
      );
      expect(fr?['name'], 'Lac Assal');
    });

    test('retourne null s\'il n\'y a rien', () async {
      final none = await CacheService().findInCachedLists(
        prefix: 'pois',
        languageCode: 'fr',
        items: (d) => d is List ? d : null,
        match: (i) => i['id'] == 42,
      );
      expect(none, isNull);
    });

    test('clearReservationCache supprime les réservations et rien d\'autre', () async {
      await _putEntry('reservations_list_x_fr', [1], age: const Duration(hours: 1));
      await _putEntry('pois_x_fr', [2], age: const Duration(hours: 1));

      await CacheService().clearReservationCache();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.containsKey('reservations_list_x_fr'), isFalse);
      expect(prefs.containsKey('pois_x_fr'), isTrue);
    });
  });
}
