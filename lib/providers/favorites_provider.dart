import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/poi.dart';
import '../core/models/event.dart';
import '../core/models/tour.dart';
import '../core/models/activity.dart';
import '../core/services/favorites_service.dart';
import 'services_provider.dart';

/// État centralisé des favoris.
/// Maintient des Sets d'IDs pour une vérification O(1) dans l'UI,
/// et les listes complètes pour la page Favoris.
class FavoritesState {
  final Set<int> poisIds;
  final Set<int> eventsIds;
  final Set<int> toursIds;
  final Set<int> activitiesIds;
  final List<Poi> pois;
  final List<Event> events;
  final List<Tour> tours;
  final List<Activity> activities;
  final bool isLoading;

  const FavoritesState({
    this.poisIds = const {},
    this.eventsIds = const {},
    this.toursIds = const {},
    this.activitiesIds = const {},
    this.pois = const [],
    this.events = const [],
    this.tours = const [],
    this.activities = const [],
    this.isLoading = false,
  });

  /// Vérifications synchrones — utilisables directement dans les widgets.
  bool isPoiFavorited(int id) => poisIds.contains(id);
  bool isEventFavorited(int id) => eventsIds.contains(id);
  bool isTourFavorited(int id) => toursIds.contains(id);
  bool isActivityFavorited(int id) => activitiesIds.contains(id);

  int get totalCount =>
      poisIds.length + eventsIds.length + toursIds.length + activitiesIds.length;

  FavoritesState copyWith({
    Set<int>? poisIds,
    Set<int>? eventsIds,
    Set<int>? toursIds,
    Set<int>? activitiesIds,
    List<Poi>? pois,
    List<Event>? events,
    List<Tour>? tours,
    List<Activity>? activities,
    bool? isLoading,
  }) {
    return FavoritesState(
      poisIds: poisIds ?? this.poisIds,
      eventsIds: eventsIds ?? this.eventsIds,
      toursIds: toursIds ?? this.toursIds,
      activitiesIds: activitiesIds ?? this.activitiesIds,
      pois: pois ?? this.pois,
      events: events ?? this.events,
      tours: tours ?? this.tours,
      activities: activities ?? this.activities,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

/// Notifier qui gère l'état global des favoris.
/// Écoute le Stream existant de FavoritesService pour rester synchronisé.
class FavoritesNotifier extends StateNotifier<FavoritesState> {
  final FavoritesService _service;
  StreamSubscription<void>? _subscription;

  FavoritesNotifier(this._service) : super(const FavoritesState()) {
    _init();
  }

  void _init() {
    loadFavorites();
    // Écoute les changements émis par FavoritesService (toggle depuis d'autres endroits)
    _subscription = _service.favoritesStream.listen((_) => loadFavorites());
  }

  /// Charge (ou recharge) tous les favoris depuis le service.
  Future<void> loadFavorites() async {
    state = state.copyWith(isLoading: true);
    try {
      final results = await Future.wait([
        _service.getFavoritePois(),
        _service.getFavoriteEvents(),
        _service.getFavoriteTours(),
        _service.getFavoriteActivities(),
      ]);

      final pois = results[0] as List<Poi>;
      final events = results[1] as List<Event>;
      final tours = results[2] as List<Tour>;
      final activities = results[3] as List<Activity>;

      state = state.copyWith(
        pois: pois,
        events: events,
        tours: tours,
        activities: activities,
        poisIds: pois.map((p) => p.id).toSet(),
        eventsIds: events.map((e) => e.id).toSet(),
        toursIds: tours.map((t) => t.id).toSet(),
        activitiesIds: activities.map((a) => a.id).toSet(),
        isLoading: false,
      );
    } catch (_) {
      state = state.copyWith(isLoading: false);
    }
  }

  /// Sync depuis l'API puis recharge.
  Future<void> syncAndLoad() async {
    await _service.syncFromAPI();
    await loadFavorites();
  }

  // ─── POI ───────────────────────────────────────────────────────────────────

  /// Toggle favori POI avec mise à jour optimiste de l'UI.
  Future<void> togglePoi(int poiId) async {
    final wasFavorited = state.isPoiFavorited(poiId);

    // Mise à jour optimiste
    final newIds = Set<int>.from(state.poisIds);
    if (wasFavorited) {
      newIds.remove(poiId);
    } else {
      newIds.add(poiId);
    }
    state = state.copyWith(poisIds: newIds);

    try {
      await _service.togglePoiFavorite(poiId);
      // Recharge la liste complète pour avoir les données à jour
      await loadFavorites();
    } catch (_) {
      // Annule la mise à jour optimiste en cas d'erreur
      final revertIds = Set<int>.from(state.poisIds);
      if (wasFavorited) {
        revertIds.add(poiId);
      } else {
        revertIds.remove(poiId);
      }
      state = state.copyWith(poisIds: revertIds);
    }
  }

  // ─── Event ─────────────────────────────────────────────────────────────────

  Future<void> toggleEvent(int eventId) async {
    final wasFavorited = state.isEventFavorited(eventId);
    final newIds = Set<int>.from(state.eventsIds);
    if (wasFavorited) {
      newIds.remove(eventId);
    } else {
      newIds.add(eventId);
    }
    state = state.copyWith(eventsIds: newIds);
    try {
      await _service.toggleEventFavorite(eventId);
      await loadFavorites();
    } catch (_) {
      final revertIds = Set<int>.from(state.eventsIds);
      if (wasFavorited) {
        revertIds.add(eventId);
      } else {
        revertIds.remove(eventId);
      }
      state = state.copyWith(eventsIds: revertIds);
    }
  }

  // ─── Tour ──────────────────────────────────────────────────────────────────

  Future<void> toggleTour(int tourId) async {
    final wasFavorited = state.isTourFavorited(tourId);
    final newIds = Set<int>.from(state.toursIds);
    if (wasFavorited) {
      newIds.remove(tourId);
    } else {
      newIds.add(tourId);
    }
    state = state.copyWith(toursIds: newIds);
    try {
      await _service.toggleTourFavorite(tourId);
      await loadFavorites();
    } catch (_) {
      final revertIds = Set<int>.from(state.toursIds);
      if (wasFavorited) {
        revertIds.add(tourId);
      } else {
        revertIds.remove(tourId);
      }
      state = state.copyWith(toursIds: revertIds);
    }
  }

  // ─── Activity ──────────────────────────────────────────────────────────────

  Future<void> toggleActivity(int activityId) async {
    final wasFavorited = state.isActivityFavorited(activityId);
    final newIds = Set<int>.from(state.activitiesIds);
    if (wasFavorited) {
      newIds.remove(activityId);
    } else {
      newIds.add(activityId);
    }
    state = state.copyWith(activitiesIds: newIds);
    try {
      await _service.toggleActivityFavorite(activityId);
      await loadFavorites();
    } catch (_) {
      final revertIds = Set<int>.from(state.activitiesIds);
      if (wasFavorited) {
        revertIds.add(activityId);
      } else {
        revertIds.remove(activityId);
      }
      state = state.copyWith(activitiesIds: revertIds);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

final favoritesProvider =
    StateNotifierProvider<FavoritesNotifier, FavoritesState>((ref) {
  return FavoritesNotifier(ref.read(favoritesServiceProvider));
});
