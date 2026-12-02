import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vd_gem/core/api/api_client.dart';
import 'package:vd_gem/core/services/activity_service.dart';
import 'package:vd_gem/core/services/connectivity_service.dart';
import 'package:vd_gem/core/services/country_presentation_service.dart';
import 'package:vd_gem/core/services/home_content_service.dart';
import 'package:vd_gem/core/services/localization_service.dart';
import 'package:vd_gem/core/services/poi_service.dart';
import 'package:vd_gem/core/services/region_service.dart';
import 'package:vd_gem/core/services/review_service.dart';
import 'package:vd_gem/core/services/sync_service.dart';
import 'package:vd_gem/core/services/tour_operator_service.dart';
import 'package:vd_gem/core/services/tour_service.dart';

/// Faux réseau : répond avec de vraies réponses de l'API (fixtures), ou échoue.
class _FakeNetwork implements HttpClientAdapter {
  bool failing = false;

  /// Si défini, le « serveur » répond avec ce code HTTP (ex. 404).
  int? statusOverride;
  int calls = 0;

  static Map<String, dynamic> _fixture(String name) =>
      jsonDecode(File('test/fixtures/$name.json').readAsStringSync())
          as Map<String, dynamic>;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (failing) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'Pas de connexion',
      );
    }
    if (statusOverride != null) {
      return ResponseBody.fromString(
        jsonEncode({'success': false, 'message': 'Réponse ${statusOverride!}'}),
        statusOverride!,
        headers: {
          Headers.contentTypeHeader: [Headers.jsonContentType],
        },
      );
    }
    final path = options.path;
    final body = switch (path) {
      '/pois' => _fixture('api_pois'),
      '/tours' => _fixture('api_tours'),
      '/activities' => _fixture('api_activities'),
      '/regions' => _fixture('api_regions'),
      '/tour-operators' => _fixture('api_tour_operators'),
      '/country-presentation' => _fixture('country_presentation_fr'),
      _ when path.endsWith('/reviews') => _fixture('api_reviews'),
      // Fiches détaillées : on réutilise le premier élément de chaque fixture
      _ when path.startsWith('/pois/') => {
          'success': true,
          'data': {'poi': (_fixture('api_pois')['data'] as Map)['pois'][0]},
        },
      _ when path.startsWith('/tours/') => {
          'success': true,
          'data': {'tour': (_fixture('api_tours')['data'] as Map)['tours'][0]},
        },
      _ when path.startsWith('/activities/') => {
          'success': true,
          'data': (_fixture('api_activities')['data'] as List)[0],
        },
      _ => throw StateError('Route non prévue dans le test : $path'),
    };
    return ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// Rend toutes les entrées de cache « périmées » (plus vieilles que leur durée de
/// validité) sans les supprimer, comme après quelques heures sans ouvrir l'app.
Future<void> _ageCache(Duration age) async {
  final prefs = await SharedPreferences.getInstance();
  for (final key in prefs.getKeys()) {
    final raw = prefs.getString(key);
    if (raw == null || !raw.contains('"timestamp"')) continue;
    final item = jsonDecode(raw) as Map<String, dynamic>;
    item['timestamp'] = DateTime.now().subtract(age).millisecondsSinceEpoch;
    await prefs.setString(key, jsonEncode(item));
  }
}

void main() {
  final network = _FakeNetwork();

  setUpAll(() {
    ApiClient().init();
    ApiClient().dio.httpClientAdapter = network;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    network
      ..failing = false
      ..statusOverride = null
      ..calls = 0;
    ConnectivityService().debugSetOnline(true);
    await LocalizationService().setLanguage('fr');
  });

  group('Lieux (PoiService)', () {
    test('réseau coupé après un premier chargement : les lieux restent affichés', () async {
      final online = await PoiService().getPois(perPage: 15);
      expect(online.isSuccess, isTrue);
      final count = online.data!.pois.length;
      expect(count, greaterThan(0));

      await _ageCache(const Duration(hours: 5)); // cache périmé (durée de validité : 2 h)
      network.failing = true;

      final offline = await PoiService().getPois(perPage: 15);
      expect(offline.isSuccess, isTrue, reason: 'doit retomber sur la donnée périmée');
      expect(offline.data!.pois, hasLength(count));
      expect(offline.message, contains('cache'));
    });

    test('appareil hors ligne : sert le cache sans appeler le réseau', () async {
      await PoiService().getPois(perPage: 15);
      await _ageCache(const Duration(hours: 5));
      network.calls = 0;
      ConnectivityService().debugSetOnline(false);

      final result = await PoiService().getPois(perPage: 15);
      expect(result.isSuccess, isTrue);
      expect(network.calls, 0);
    });

    test('deux requêtes différentes ne partagent pas leur cache', () async {
      await PoiService().getPois(perPage: 15); // ex. l'accueil
      network.failing = true;

      // ex. Découvrir (100 lieux) : jamais chargée, ne doit pas voir la liste de l'accueil
      final other = await PoiService().getPois(perPage: 100);
      expect(other.isSuccess, isFalse);
    });

    test('rien en cache et réseau coupé : échec propre (pas d\'exception)', () async {
      network.failing = true;
      final result = await PoiService().getPois(perPage: 15);
      expect(result.isSuccess, isFalse);
      expect(result.message, isNotEmpty);
    });

    test('cache par langue : le cache français n\'est pas servi en anglais', () async {
      await PoiService().getPois(perPage: 15);
      await LocalizationService().setLanguage('en');
      network.failing = true;

      final english = await PoiService().getPois(perPage: 15);
      expect(english.isSuccess, isFalse);

      // …et le cache français est toujours là (rien n'a été purgé)
      await LocalizationService().setLanguage('fr');
      final french = await PoiService().getPois(perPage: 15);
      expect(french.isSuccess, isTrue);
    });

    test('useCache:false force le réseau mais enregistre quand même le résultat', () async {
      await PoiService().getPois(perPage: 15, useCache: false);
      network.failing = true;

      final offline = await PoiService().getPois(perPage: 15);
      expect(offline.isSuccess, isTrue);
    });

    test('un rafraîchissement forcé qui échoue garde les données affichées', () async {
      await PoiService().getPois(perPage: 15);
      network.failing = true;

      final refreshed = await PoiService().getPois(perPage: 15, useCache: false);
      expect(refreshed.isSuccess, isTrue);
      expect(refreshed.data!.pois, isNotEmpty);
    });
  });

  group('Circuits (TourService)', () {
    test('circuits « à la une » toujours disponibles réseau coupé', () async {
      final online = await TourService().getFeaturedTours(limit: 5);
      expect(online.data.tours, isNotEmpty);

      await _ageCache(const Duration(hours: 5));
      network.failing = true;

      final offline = await TourService().getFeaturedTours(limit: 5);
      expect(offline.data.tours, hasLength(online.data.tours.length));
    });

    test('rien en cache et réseau coupé : l\'erreur est signalée', () async {
      network.failing = true;
      await expectLater(TourService().getFeaturedTours(limit: 5), throwsA(anything));
    });

    test('cache par langue', () async {
      await TourService().getFeaturedTours(limit: 5);
      await LocalizationService().setLanguage('ar');
      network.failing = true;

      await expectLater(TourService().getFeaturedTours(limit: 5), throwsA(anything));
    });
  });

  group('Activités (ActivityService)', () {
    test('activités « à la une » toujours disponibles réseau coupé', () async {
      final online = await ActivityService().getFeaturedActivities(limit: 5);
      expect(online, isNotEmpty);

      await _ageCache(const Duration(hours: 5));
      network.failing = true;

      final offline = await ActivityService().getFeaturedActivities(limit: 5);
      expect(offline, hasLength(online.length));
    });

    test('rien en cache et réseau coupé : liste vide, sans exception', () async {
      network.failing = true;
      expect(await ActivityService().getFeaturedActivities(limit: 5), isEmpty);
    });

    test('liste complète (page Activités) disponible réseau coupé', () async {
      final online = await ActivityService().getActivities(perPage: 50);
      expect(online.data, isNotEmpty);

      await _ageCache(const Duration(hours: 5));
      network.failing = true;

      final offline = await ActivityService().getActivities(perPage: 50);
      expect(offline.data, hasLength(online.data.length));
    });
  });

  group('Téléchargement hors ligne (SyncService)', () {
    test('le contenu téléchargé s\'affiche ensuite sans réseau', () async {
      final result = await SyncService().downloadForOffline(
        regions: ['Djibouti'],
        withImages: false,
      );
      expect(result.syncedItems['pois'], greaterThan(0));
      expect(result.syncedItems['tours'], greaterThan(0));
      expect(result.syncedItems['activities'], greaterThan(0));

      // Plus de réseau, cache périmé : c'est ce que l'utilisateur trouve en avion
      await _ageCache(const Duration(days: 2));
      network.failing = true;

      // Les requêtes exactes des écrans (accueil, Découvrir, page région…)
      expect((await PoiService().getPois(perPage: 15)).isSuccess, isTrue, reason: 'accueil');
      expect((await PoiService().getPois(perPage: 100)).isSuccess, isTrue, reason: 'Découvrir');
      expect((await PoiService().getPois(useCache: true)).isSuccess, isTrue, reason: 'carte');
      expect(
        (await PoiService().getPois(region: 'Djibouti', perPage: 20, sortBy: 'name', sortOrder: 'asc')).isSuccess,
        isTrue,
        reason: 'page région',
      );
      expect((await TourService().getFeaturedTours(limit: 5)).data.tours, isNotEmpty, reason: 'circuits accueil');
      expect((await TourService().getTours(perPage: 20)).data.tours, isNotEmpty, reason: 'page Circuits');
      expect(await ActivityService().getFeaturedActivities(limit: 5), isNotEmpty, reason: 'activités accueil');
      expect((await ActivityService().getActivities(perPage: 50)).data, isNotEmpty, reason: 'page Activités');
      final presentation = await CountryPresentationService().getCountryPresentation();
      expect(presentation.sections, isNotEmpty, reason: 'présentation du pays');
    });

    test('la présentation du pays est téléchargée sans erreur', () async {
      final result = await SyncService().downloadForOffline(regions: ['Djibouti'], withImages: false);
      expect(result.errors.where((e) => e.startsWith('country_presentation')), isEmpty);
    });

    test('sans réseau, le téléchargement est refusé proprement', () async {
      ConnectivityService().debugSetOnline(false);
      final result = await SyncService().downloadForOffline(withImages: false);
      expect(result.success, isFalse);
    });

    test('une route en erreur n\'empêche pas les autres d\'être téléchargées', () async {
      // La fixture n'a pas de route /events : cette requête échoue, le reste doit passer.
      final result = await SyncService().downloadForOffline(
        regions: ['Djibouti'],
        withImages: false,
      );
      expect(result.hasErrors, isTrue);
      expect(result.syncedItems['pois'], greaterThan(0));
    });
  });

  group('Fiches détaillées hors ligne', () {
    final firstPoiId = (_FakeNetwork._fixture('api_pois')['data'] as Map)['pois'][0]['id'];
    final firstTourId = (_FakeNetwork._fixture('api_tours')['data'] as Map)['tours'][0]['id'];
    final firstActivityId = (_FakeNetwork._fixture('api_activities')['data'] as List)[0]['id'];

    test('lieu jamais ouvert : la fiche est construite depuis la liste en cache', () async {
      await PoiService().getPois(perPage: 15); // la liste est vue en ligne, pas la fiche
      network.failing = true;

      final detail = await PoiService().getPoiById(firstPoiId);
      expect(detail.isSuccess, isTrue);
      expect(detail.data!.id, firstPoiId);
    });

    test('lieu jamais vu du tout : échec propre', () async {
      network.failing = true;
      final detail = await PoiService().getPoiById(999999);
      expect(detail.isSuccess, isFalse);
    });

    test('lieu supprimé (404) : on n\'affiche pas l\'ancienne fiche', () async {
      await PoiService().getPoiById(firstPoiId); // fiche ouverte en ligne → en cache
      network.statusOverride = 404;

      final detail = await PoiService().getPoiById(firstPoiId);
      expect(detail.isSuccess, isFalse, reason: 'le serveur dit qu\'elle n\'existe plus');
    });

    test('circuit jamais ouvert : fiche construite depuis la liste', () async {
      await TourService().getTours(perPage: 20);
      network.failing = true;

      final tour = await TourService().getTourDetails(firstTourId);
      expect(tour.id, firstTourId);
    });

    test('circuit ouvert en ligne : la fiche complète est conservée', () async {
      final online = await TourService().getTourDetails(firstTourId);
      await _ageCache(const Duration(days: 2));
      network.failing = true;

      final offline = await TourService().getTourDetails(firstTourId);
      expect(offline.id, online.id);
    });

    test('activité jamais ouverte : fiche construite depuis la liste', () async {
      await ActivityService().getActivities(perPage: 50);
      network.failing = true;

      final activity = await ActivityService().getActivityDetails(firstActivityId);
      expect(activity.id, firstActivityId);
    });

    test('circuit inconnu et réseau coupé : l\'erreur est signalée', () async {
      network.failing = true;
      await expectLater(TourService().getTourDetails(999999), throwsA(anything));
    });
  });

  group('Services auparavant sans cache', () {
    test('régions disponibles réseau coupé', () async {
      final online = await RegionService().getRegions();
      await _ageCache(const Duration(hours: 3));
      network.failing = true;

      final offline = await RegionService().getRegions();
      expect(offline.data, hasLength(online.data.length));
    });

    test('tour-opérateurs disponibles réseau coupé', () async {
      final online = await TourOperatorService().getTourOperators();
      expect(online.isSuccess, isTrue);
      expect(online.data, isNotEmpty);

      await _ageCache(const Duration(hours: 3));
      network.failing = true;

      final offline = await TourOperatorService().getTourOperators();
      expect(offline.isSuccess, isTrue);
      expect(offline.data, hasLength(online.data!.length));
    });

    test('tour-opérateurs sans cache et sans réseau : échec propre', () async {
      network.failing = true;
      final result = await TourOperatorService().getTourOperators();
      expect(result.isSuccess, isFalse);
    });

    test('avis d\'un lieu disponibles réseau coupé', () async {
      await ReviewService().getPoiReviews(poiId: 27);
      network.failing = true;

      final offline = await ReviewService().getPoiReviews(poiId: 27);
      expect(offline.success, isTrue);
    });

    test('avis : un autre lieu ne voit pas le cache du premier', () async {
      await ReviewService().getPoiReviews(poiId: 27);
      network.failing = true;

      await expectLater(ReviewService().getPoiReviews(poiId: 28), throwsA(anything));
    });
  });

  group('Téléchargement et synchronisation automatique', () {
    test('le téléchargement inclut les fiches détaillées', () async {
      final result = await SyncService().downloadForOffline(regions: ['Djibouti'], withImages: false);
      expect(result.syncedItems['details'], greaterThan(0));

      // Fiche ouverte hors ligne, réseau coupé : fiche complète déjà téléchargée
      await _ageCache(const Duration(days: 2));
      network.failing = true;
      final firstPoiId = (_FakeNetwork._fixture('api_pois')['data'] as Map)['pois'][0]['id'];
      expect((await PoiService().getPoiById(firstPoiId)).isSuccess, isTrue);
    });

    test('au retour du réseau, le contenu est rafraîchi — une seule fois par tranche de 10 min', () async {
      await SyncService().initialize();
      await SyncService().initialize(); // idempotent : pas de double abonnement

      ConnectivityService().debugSetOnline(false);
      network.calls = 0;
      ConnectivityService().debugSetOnline(true); // le réseau revient
      await Future<void>.delayed(const Duration(milliseconds: 2800));
      final afterFirst = network.calls;
      expect(afterFirst, greaterThan(0), reason: 'le contenu doit être rafraîchi');

      // Le réseau « clignote » aussitôt : pas de nouvelle synchronisation
      ConnectivityService().debugSetOnline(false);
      ConnectivityService().debugSetOnline(true);
      await Future<void>.delayed(const Duration(milliseconds: 2800));
      expect(network.calls, afterFirst, reason: 'limité à une fois toutes les 10 minutes');
    });
  });

  group('Accueil : cache affiché sans attendre le réseau (cacheOnly)', () {
    test('rien en cache : aucune requête, rien à afficher', () async {
      final pois = await HomeContentService.pois(cacheOnly: true);
      expect(pois.isSuccess, isFalse);
      expect(await HomeContentService.featuredActivities(cacheOnly: true), isEmpty);
      await expectLater(
        HomeContentService.featuredTours(cacheOnly: true),
        throwsA(isA<StateError>()),
      );
      expect(network.calls, 0);
    });

    test('cache périmé : renvoyé tel quel, sans requête réseau', () async {
      // Mêmes requêtes que le préchargement du splash (hors images)
      final n = (await HomeContentService.pois()).data!.pois.length;
      await HomeContentService.featuredTours();
      await HomeContentService.featuredActivities();
      // Comme le lendemain : toutes les entrées ont dépassé leur durée.
      await _ageCache(const Duration(hours: 5));
      network.calls = 0;

      final pois = await HomeContentService.pois(cacheOnly: true);
      final tours = await HomeContentService.featuredTours(cacheOnly: true);
      final activities =
          await HomeContentService.featuredActivities(cacheOnly: true);

      expect(network.calls, 0, reason: 'aucun appel réseau en mode cacheOnly');
      expect(pois.data!.pois, hasLength(n));
      expect(tours.data.tours, isNotEmpty);
      expect(activities, isNotEmpty);

      // Le chargement normal, lui, va bien chercher la version à jour.
      await HomeContentService.pois();
      expect(network.calls, greaterThan(0));
    });
  });
}
