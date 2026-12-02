import 'dart:async';

import 'package:flutter_cache_manager/flutter_cache_manager.dart';

import '../models/api_response.dart';
import '../models/country_presentation.dart';
import '../models/event_list_response.dart';
import '../models/poi_list_response.dart';
import '../models/simple_activity.dart';
import '../models/tour.dart';
import '../utils/app_logger.dart';
import 'activity_service.dart';
import 'country_presentation_service.dart';
import 'event_service.dart';
import 'poi_service.dart';
import 'tour_service.dart';

/// Les 5 requêtes de l'écran d'accueil (carte de présentation du pays, lieux,
/// événements, circuits, activités), définies à un seul endroit.
///
/// Le splash ([warmUp]) et `HomePage` passent tous les deux par ici : chaque
/// requête a sa propre entrée de cache (clé = paramètres + langue), donc un
/// préchargement avec des paramètres différents ne servirait à rien.
///
/// [cacheOnly] renvoie la dernière version connue, même périmée, sans réseau :
/// l'accueil l'affiche immédiatement, puis la remplace par la version à jour.
class HomeContentService {
  HomeContentService._();

  /// Nombre de lieux demandés (l'accueil en affiche [featuredPoiCount] au hasard).
  static const int poiCount = 15;
  static const int featuredPoiCount = 8;

  /// Miniatures préchargées pendant le splash (premières cartes visibles).
  static const int warmUpImages = 12;

  /// Carte « Présentation du pays » (la page dédiée réutilise le même contenu).
  static Future<CountryPresentation> countryPresentation({
    bool useCache = true,
    bool cacheOnly = false,
  }) =>
      CountryPresentationService().getCountryPresentation(
        useCache: useCache,
        cacheOnly: cacheOnly,
      );

  static Future<ApiResponse<PoiListData>> pois({
    bool useCache = true,
    bool cacheOnly = false,
  }) =>
      PoiService().getPois(
        perPage: poiCount,
        useCache: useCache,
        cacheOnly: cacheOnly,
      );

  static Future<ApiResponse<EventListData>> upcomingEvents({
    bool useCache = true,
    bool cacheOnly = false,
  }) =>
      EventService().getEvents(
        status: 'upcoming',
        perPage: 5,
        sortBy: 'start_date',
        sortOrder: 'asc',
        useCache: useCache,
        cacheOnly: cacheOnly,
      );

  static Future<TourListResponse> featuredTours({
    bool useCache = true,
    bool cacheOnly = false,
  }) =>
      TourService().getFeaturedTours(
        limit: 5,
        useCache: useCache,
        cacheOnly: cacheOnly,
      );

  static Future<List<SimpleActivity>> featuredActivities({
    bool useCache = true,
    bool cacheOnly = false,
  }) =>
      ActivityService().getFeaturedActivities(
        limit: 5,
        useCache: useCache,
        cacheOnly: cacheOnly,
      );

  /// Préchargement pendant le splash : met à jour le cache des 5 sections
  /// (réseau seulement si le cache est périmé) puis télécharge les miniatures
  /// des premières cartes dans le cache d'images.
  ///
  /// Ne lance jamais d'erreur. Le splash n'attend pas plus que son délai
  /// d'affichage : ce qui n'est pas fini continue en arrière-plan et l'accueil
  /// réutilise le résultat (cache).
  static Future<void> warmUp() async {
    final images = <String>[];
    // Photo de la carte de présentation : toujours préchargée, même au-delà de
    // [warmUpImages] (c'est la première chose visible sur l'accueil).
    final priorityImages = <String>[];

    Future<void> safe(Future<void> Function() step) async {
      try {
        await step();
      } catch (e) {
        logDebug('[HOME WARM-UP] $e');
      }
    }

    await Future.wait([
      safe(() async {
        final presentation = await countryPresentation();
        final photo = presentation.card.photo;
        if (photo != null) priorityImages.add(photo.detailUrl);
      }),
      safe(() async {
        final r = await pois();
        if (r.isSuccess && r.hasData) {
          images.addAll(r.data!.pois.map((p) => p.imageUrl));
        }
      }),
      safe(() async {
        final r = await featuredTours();
        images.addAll(r.data.tours.map((t) => t.firstImageUrl));
      }),
      safe(() async {
        final list = await featuredActivities();
        images.addAll(list.map((a) => a.imageUrl ?? ''));
      }),
      safe(() async {
        final r = await upcomingEvents();
        if (r.isSuccess && r.hasData) {
          images.addAll(r.data!.events.map((e) => e.imageUrl));
        }
      }),
    ]);

    final urls = <String>{
      ...priorityImages,
      ...images.where((u) => u.isNotEmpty).take(warmUpImages),
    };
    // Miniatures (~17 Ko) : 4 à la fois. getSingleFile ne retélécharge pas
    // une image déjà en cache.
    final queue = urls.toList();
    Future<void> worker() async {
      while (queue.isNotEmpty) {
        final url = queue.removeAt(0);
        await safe(() => DefaultCacheManager().getSingleFile(url));
      }
    }

    await Future.wait(List.generate(4, (_) => worker()));
  }
}
