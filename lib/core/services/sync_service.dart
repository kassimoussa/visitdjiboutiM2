import 'dart:async';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'connectivity_service.dart';
import 'cache_service.dart';
import 'poi_service.dart';
import 'event_service.dart';
import 'tour_service.dart';
import '../models/country_presentation.dart';
import 'activity_service.dart';
import 'country_presentation_service.dart';

class SyncService {
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final ConnectivityService _connectivityService = ConnectivityService();
  final CacheService _cacheService = CacheService();
  final PoiService _poiService = PoiService();
  final EventService _eventService = EventService();
  final TourService _tourService = TourService();
  final ActivityService _activityService = ActivityService();

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  final StreamController<SyncStatus> _syncController = StreamController<SyncStatus>.broadcast();
  Stream<SyncStatus> get syncStream => _syncController.stream;

  StreamSubscription<bool>? _connectivitySubscription;

  /// Dernière synchronisation automatique (pour ne pas en enchaîner plusieurs
  /// quand le réseau « clignote »).
  DateTime? _lastAutoSync;
  static const Duration _autoSyncMinInterval = Duration(minutes: 10);

  /// Démarre la synchronisation automatique au retour du réseau (sans effet si
  /// déjà démarrée).
  Future<void> initialize() async {
    _connectivitySubscription ??= _connectivityService.connectivityStream.listen((isOnline) {
      if (isOnline) {
        _triggerAutoSync();
      }
    });
  }

  /// Rafraîchit le contenu (listes, sans images ni fiches détaillées) quand la
  /// connexion revient, au plus une fois toutes les 10 minutes.
  void _triggerAutoSync() async {
    await Future.delayed(const Duration(seconds: 2)); // Attendre que la connexion soit stable
    if (!_connectivityService.isOnline || _isSyncing) return;

    final last = _lastAutoSync;
    if (last != null && DateTime.now().difference(last) < _autoSyncMinInterval) return;
    _lastAutoSync = DateTime.now();

    await syncData();
  }

  /// Régions de Djibouti, telles que nommées par l'API.
  static const List<String> _allRegions = [
    'Djibouti',
    'Ali Sabieh',
    'Dikhil',
    'Tadjourah',
    'Obock',
    'Arta',
  ];

  /// Nombre maximum d'images pré-téléchargées par un téléchargement hors ligne :
  /// 80 éléments × 2 variantes (miniature ~17 Ko + version moyenne ~110 Ko),
  /// soit ~10 Mo, contre ~24 Mo pour 80 originaux avant le 02/12/2026.
  static const int _maxImages = 160;

  /// Nombre maximum de fiches détaillées pré-téléchargées.
  static const int _maxDetails = 80;

  /// Rafraîchit le contenu depuis le réseau (sans images).
  Future<SyncResult> syncData({bool forceSync = false}) async {
    if (_isSyncing && !forceSync) {
      return SyncResult(success: false, message: 'Synchronisation déjà en cours');
    }

    if (_connectivityService.isOffline) {
      return SyncResult(success: false, message: 'Mode hors ligne - Synchronisation impossible');
    }

    _isSyncing = true;
    _syncController.add(SyncStatus.syncing);

    final syncResult = SyncResult();

    try {
      await _refreshContent(syncResult);

      // Supprimer les données trop anciennes pour servir de secours
      await _cleanupOldCache();

      _syncController.add(SyncStatus.completed);
      return syncResult;
    } catch (e) {
      _syncController.add(SyncStatus.error);

      return SyncResult(
        success: false,
        message: 'Erreur de synchronisation: $e',
        syncedItems: syncResult.syncedItems,
      );
    } finally {
      _isSyncing = false;
    }
  }

  /// Télécharge le contenu **et ses images** pour une utilisation hors ligne.
  ///
  /// Les données sont enregistrées dans le cache normal de l'app, sous les
  /// mêmes clés que celles lues par les écrans : elles s'affichent donc
  /// automatiquement quand le réseau est absent.
  Future<SyncResult> downloadForOffline({
    List<String>? regions,
    bool withImages = true,
    bool withDetails = true,
  }) async {
    if (_connectivityService.isOffline) {
      return SyncResult(success: false, message: 'Connexion requise pour télécharger');
    }

    _isSyncing = true;
    _syncController.add(SyncStatus.downloading);

    final syncResult = SyncResult();

    try {
      final content = await _refreshContent(syncResult, regions: regions);
      if (withDetails) await _downloadDetails(content.ids, syncResult);
      // Photos de la présentation du pays d'abord : elles passent avant la limite
      // de [_maxImages].
      if (withImages) {
        await _downloadImages(
          {...content.priorityImageUrls, ...content.imageUrls},
          syncResult,
        );
      }

      _syncController.add(SyncStatus.completed);
      return syncResult;
    } catch (e) {
      _syncController.add(SyncStatus.error);
      return SyncResult(success: false, message: 'Erreur téléchargement: $e');
    } finally {
      _isSyncing = false;
    }
  }

  /// Recharge depuis le réseau les listes affichées par les écrans.
  ///
  /// Chaque requête a sa propre entrée de cache : les paramètres ci-dessous
  /// reprennent donc **exactement** ceux des écrans (accueil, Découvrir, carte,
  /// pages région, Événements, Circuits, Activités). S'ils changent dans un
  /// écran, les mettre à jour ici, sinon le contenu téléchargé ne lui servira pas.
  ///
  /// Retourne les URL des images principales, celles à télécharger en priorité
  /// (présentation du pays) et les identifiants rencontrés.
  Future<({Set<String> imageUrls, Set<String> priorityImageUrls, Map<String, Set<Object?>> ids})> _refreshContent(
    SyncResult result, {
    List<String>? regions,
  }) async {
    final imageUrls = <String>{};
    final priorityImageUrls = <String>{};
    final ids = <String, Set<Object?>>{
      'pois': {},
      'events': {},
      'tours': {},
      'activities': {},
    };

    /// Exécute une requête, compte les éléments uniques et collecte leurs images.
    Future<void> run(
      String type,
      Future<Iterable<Object?>> Function() query,
    ) async {
      try {
        for (final item in await query()) {
          ids[type]!.add((item as dynamic).id);
          imageUrls.addAll(_imageUrls(item));
        }
      } catch (e) {
        result.errors.add('$type: $e');
      }
    }

    await Future.wait([
      // Présentation du pays : carte de l'accueil + page dédiée, avec leurs photos
      () async {
        try {
          final presentation = await CountryPresentationService()
              .getCountryPresentation(useCache: false);
          priorityImageUrls.addAll(_countryImageUrls(presentation));
        } catch (e) {
          result.errors.add('country_presentation: $e');
        }
      }(),
      // Lieux : accueil, Découvrir, carte, pages région
      run('pois', () async => _poiList(await _poiService.getPois(perPage: 15, useCache: false))),
      run('pois', () async => _poiList(await _poiService.getPois(perPage: 100, useCache: false))),
      run('pois', () async => _poiList(await _poiService.getPois(useCache: false))),
      for (final region in regions ?? _allRegions)
        run(
          'pois',
          () async => _poiList(await _poiService.getPois(
            region: region,
            perPage: 20,
            sortBy: 'name',
            sortOrder: 'asc',
            useCache: false,
          )),
        ),
      // Événements : accueil (à venir) et page Événements
      run('events', () async => _eventList(await _eventService.getEvents(status: 'upcoming', perPage: 5, useCache: false))),
      run('events', () async => _eventList(await _eventService.getEvents(perPage: 10, useCache: false))),
      // Circuits : accueil et page Circuits
      run('tours', () async => (await _tourService.getFeaturedTours(limit: 5, useCache: false)).data.tours),
      run('tours', () async => (await _tourService.getTours(perPage: 20, useCache: false)).data.tours),
      // Activités : accueil et page Activités
      run('activities', () => _activityService.getFeaturedActivities(limit: 5, useCache: false)),
      run('activities', () async => (await _activityService.getActivities(perPage: 50, useCache: false)).data),
    ]);

    ids.forEach((type, set) => result.syncedItems[type] = set.length);
    return (
      imageUrls: imageUrls,
      priorityImageUrls: priorityImageUrls,
      ids: ids,
    );
  }

  /// Photos affichées par la carte et la page « Présentation du pays » : grand
  /// format (carte, en-tête, sections) et vignettes des crédits.
  Set<String> _countryImageUrls(CountryPresentation presentation) {
    final urls = <String>{
      if (presentation.card.photo != null) presentation.card.photo!.detailUrl,
      if (presentation.hero.photo != null) presentation.hero.photo!.detailUrl,
      for (final section in presentation.sections)
        for (final photo in section.photos) photo.detailUrl,
      for (final photo in presentation.credits.items) photo.imageUrl,
    };
    return urls..removeWhere((url) => url.isEmpty);
  }

  /// Éléments d'une réponse de liste de lieux ; une réponse « échec » est
  /// signalée comme une erreur (au lieu d'être comptée comme « 0 élément »).
  Iterable<Object?> _poiList(dynamic response) {
    if (!response.isSuccess || !response.hasData) {
      throw Exception(response.message ?? 'Réponse invalide');
    }
    return response.data!.pois as Iterable<Object?>;
  }

  Iterable<Object?> _eventList(dynamic response) {
    if (!response.isSuccess || !response.hasData) {
      throw Exception(response.message ?? 'Réponse invalide');
    }
    return response.data!.events as Iterable<Object?>;
  }

  /// Images principales d'un lieu, événement, circuit ou activité, dans les
  /// versions que les écrans affichent : la miniature (listes) et la version
  /// moyenne (fiche). Sans variante, l'original. Avant le 02/12/2026, seul
  /// l'original était téléchargé, alors qu'aucun écran ne l'affiche plus.
  List<String> _imageUrls(Object? item) {
    try {
      final image = (item as dynamic).featuredImage;
      if (image == null) return const [];
      final String? url, thumb, medium;
      if (image is Map) {
        url = image['url'] as String?;
        thumb = image['thumbnail_url'] as String?;
        medium = image['medium_url'] as String?;
      } else {
        url = (image as dynamic).url as String?;
        thumb = (image as dynamic).thumbnailUrl as String?;
        medium = _tryMedium(image);
      }
      String? pick(String? s) => (s == null || s.isEmpty) ? url : s;
      return {pick(thumb), pick(medium)}
          .whereType<String>()
          .where((u) => u.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  /// `mediumUrl` n'existe que sur [Media] : un autre type d'image ne doit pas
  /// faire perdre sa miniature.
  static String? _tryMedium(Object image) {
    try {
      return (image as dynamic).mediumUrl as String?;
    } catch (_) {
      return null;
    }
  }

  /// Télécharge les **fiches détaillées** (lieux, événements, circuits,
  /// activités) pour qu'elles s'ouvrent complètes hors ligne. Limité à
  /// [_maxDetails] fiches, 4 à la fois.
  Future<void> _downloadDetails(
    Map<String, Set<Object?>> ids,
    SyncResult result,
  ) async {
    final jobs = <Future<bool> Function()>[
      for (final id in ids['pois']!) () async => (await _poiService.getPoiById(id)).isSuccess,
      for (final id in ids['events']!) () async => (await _eventService.getEventById(id)).isSuccess,
      for (final id in ids['tours']!) () async {
        await _tourService.getTourDetails(id);
        return true;
      },
      for (final id in ids['activities']!) () async {
        await _activityService.getActivityDetails(id);
        return true;
      },
    ].take(_maxDetails).toList();

    var downloaded = 0;
    for (var i = 0; i < jobs.length; i += 4) {
      await Future.wait(jobs.skip(i).take(4).map((job) async {
        try {
          if (await job()) downloaded++;
        } catch (_) {
          // Une fiche qui échoue ne doit pas faire échouer le téléchargement
        }
      }));
    }
    result.syncedItems['details'] = downloaded;
  }

  /// Pré-télécharge les images (dans le cache d'images de l'app) pour qu'elles
  /// s'affichent hors ligne. Limité à [_maxImages], 4 à la fois.
  Future<void> _downloadImages(Set<String> urls, SyncResult result) async {
    final queue = urls.take(_maxImages).toList();
    var downloaded = 0;

    for (var i = 0; i < queue.length; i += 4) {
      final batch = queue.skip(i).take(4);
      await Future.wait(batch.map((url) async {
        try {
          await DefaultCacheManager().downloadFile(url);
          downloaded++;
        } catch (_) {
          // Une image qui échoue ne doit pas faire échouer le téléchargement
        }
      }));
    }
    result.syncedItems['images'] = downloaded;
  }

  /// Nettoie les anciennes données du cache
  Future<void> _cleanupOldCache() async {
    try {
      await _cacheService.clearExpiredCache();
    } catch (e) {
      // Nettoyage non essentiel : on ignore l'erreur
    }
  }

  /// Obtient les statistiques de synchronisation
  Future<Map<String, dynamic>> getSyncStats() async {
    final cacheStats = await _cacheService.getOfflineCacheStats();
    
    return {
      ...cacheStats,
      'lastSyncTime': 'Non disponible', // Sera implémenté plus tard
      'isOnline': _connectivityService.isOnline,
      'isSyncing': _isSyncing,
    };
  }

  /// Nettoie les ressources
  void dispose() {
    _connectivitySubscription?.cancel();
    _syncController.close();
  }
}

enum SyncStatus {
  idle,
  syncing,
  downloading,
  completed,
  error,
}

class SyncResult {
  final bool success;
  final String? message;
  final Map<String, int> syncedItems;
  final List<String> errors;

  SyncResult({
    this.success = true,
    this.message,
    Map<String, int>? syncedItems,
    List<String>? errors,
  }) : syncedItems = syncedItems ?? {},
       errors = errors ?? [];

  int get totalSyncedItems => syncedItems.values.fold(0, (sum, count) => sum + count);
  bool get hasErrors => errors.isNotEmpty;
}