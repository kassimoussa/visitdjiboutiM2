import '../api/api_client.dart';
import '../api/api_constants.dart';
import '../utils/cache_keys.dart';
import 'cache_service.dart';
import 'localization_service.dart';
import '../models/region.dart';
import '../models/poi.dart';
import '../models/event.dart';
import '../models/activity.dart';

class RegionService {
  static final RegionService _instance = RegionService._internal();
  factory RegionService() => _instance;
  RegionService._internal();

  final ApiClient _apiClient = ApiClient();
  final CacheService _cacheService = CacheService();
  final LocalizationService _localizationService = LocalizationService();

  /// GET mis en cache (par langue) : cache valide d'abord, sinon réseau, et
  /// dernière réponse connue si le réseau échoue.
  Future<T> _cachedGet<T>(
    String keyPrefix,
    Map<String, Object?> keyParams,
    String path,
    T Function(Map<String, dynamic> body) parse,
  ) {
    return _cacheService.fetchCached<T>(
      key: CacheKeys.forQuery(
        keyPrefix,
        keyParams,
        languageCode: _localizationService.currentLanguageCode,
      ),
      fetch: () async {
        final response = await _apiClient.get(path);
        if (response.statusCode == 200) {
          return response.data as Map<String, dynamic>;
        }
        throw Exception('Erreur de chargement ($path): ${response.statusCode}');
      },
      parse: parse,
      ttl: const Duration(minutes: 30),
    );
  }

  /// Récupérer toutes les régions avec compteurs
  Future<RegionListResponse> getRegions() {
    return _cachedGet(
      'regions_list',
      const {},
      ApiConstants.regions,
      RegionListResponse.fromJson,
    );
  }

  /// Récupérer le contenu d'une région spécifique (POIs, Events, Activities)
  Future<RegionContentData> getRegionContent(String regionName) {
    return _cachedGet(
      'regions_content',
      {'name': regionName},
      ApiConstants.regionByName(regionName),
      _parseRegionContent,
    );
  }

  /// Transforme la réponse de l'API en contenu typé (éléments illisibles ignorés).
  RegionContentData _parseRegionContent(Map<String, dynamic> responseData) {
    // Parse POIs avec gestion d'erreur
    final List<Poi> pois = [];
    final poisData = responseData['data']['pois'] as List<dynamic>?;
    if (poisData != null) {
      for (var poiJson in poisData) {
        if (poiJson != null) {
          try {
            pois.add(Poi.fromJson(poiJson as Map<String, dynamic>));
          } catch (e) {
            // print('[REGION SERVICE] Erreur parsing POI: $e');
          }
        }
      }
    }

    // Parse Events avec gestion d'erreur
    final List<Event> events = [];
    final eventsData = responseData['data']['events'] as List<dynamic>?;
    if (eventsData != null) {
      for (var eventJson in eventsData) {
        if (eventJson != null) {
          try {
            events.add(Event.fromJson(eventJson as Map<String, dynamic>));
          } catch (e) {
            // print('[REGION SERVICE] Erreur parsing Event: $e');
          }
        }
      }
    }

    // Parse Activities avec gestion d'erreur
    final List<Activity> activities = [];
    final activitiesData = responseData['data']['activities'] as List<dynamic>?;
    if (activitiesData != null) {
      for (var activityJson in activitiesData) {
        if (activityJson != null) {
          try {
            activities.add(Activity.fromJson(activityJson as Map<String, dynamic>));
          } catch (e) {
            // print('[REGION SERVICE] Erreur parsing Activity: $e');
          }
        }
      }
    }

    // print('[REGION SERVICE] Contenu chargé: ${pois.length} POIs, ${events.length} Events, ${activities.length} Activities');

    return RegionContentData(
      region: responseData['data']['region'] as String,
      pois: pois,
      events: events,
      activities: activities,
    );
  }

  /// Récupérer les statistiques des régions triées par contenu
  Future<RegionStatistics> getRegionStatistics() {
    return _cachedGet(
      'regions_statistics',
      const {},
      ApiConstants.regionStatistics,
      RegionStatistics.fromJson,
    );
  }
}

/// Classe helper pour retourner le contenu typé d'une région
class RegionContentData {
  final String region;
  final List<Poi> pois;
  final List<Event> events;
  final List<Activity> activities;

  RegionContentData({
    required this.region,
    required this.pois,
    required this.events,
    required this.activities,
  });

  int get totalCount => pois.length + events.length + activities.length;
  bool get hasContent => totalCount > 0;
  bool get hasPois => pois.isNotEmpty;
  bool get hasEvents => events.isNotEmpty;
  bool get hasActivities => activities.isNotEmpty;
}
