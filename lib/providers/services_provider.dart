import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/poi_service.dart';
import '../core/services/event_service.dart';
import '../core/services/favorites_service.dart';
import '../core/services/anonymous_auth_service.dart';
import '../core/services/tour_service.dart';
import '../core/services/activity_service.dart';

/// Providers pour les services singletons existants.
/// Ces providers ne créent pas de nouvelles instances — ils exposent
/// les singletons existants à Riverpod pour une injection propre.

final poiServiceProvider = Provider<PoiService>((ref) => PoiService());

final eventServiceProvider = Provider<EventService>((ref) => EventService());

final favoritesServiceProvider = Provider<FavoritesService>(
  (ref) => FavoritesService(),
);

final anonymousAuthServiceProvider = Provider<AnonymousAuthService>(
  (ref) => AnonymousAuthService(),
);

final tourServiceProvider = Provider<TourService>((ref) => TourService());

final activityServiceProvider = Provider<ActivityService>(
  (ref) => ActivityService(),
);
