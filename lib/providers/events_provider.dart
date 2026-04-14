import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/event.dart';
import '../core/models/category.dart';
import 'services_provider.dart';

/// État de la liste des événements avec pagination.
class EventListState {
  final List<Event> events;
  final List<Category> categories;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int currentPage;
  final int lastPage;
  final String? searchQuery;
  final String? status; // upcoming, ongoing
  final int? categoryId;

  const EventListState({
    this.events = const [],
    this.categories = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.currentPage = 1,
    this.lastPage = 1,
    this.searchQuery,
    this.status,
    this.categoryId,
  });

  bool get hasMore => currentPage < lastPage;
  bool get hasError => error != null;

  EventListState copyWith({
    List<Event>? events,
    List<Category>? categories,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    int? currentPage,
    int? lastPage,
    String? searchQuery,
    String? status,
    int? categoryId,
    bool clearError = false,
  }) {
    return EventListState(
      events: events ?? this.events,
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      searchQuery: searchQuery ?? this.searchQuery,
      status: status ?? this.status,
      categoryId: categoryId ?? this.categoryId,
    );
  }
}

class EventListNotifier extends StateNotifier<EventListState> {
  final Ref _ref;

  EventListNotifier(this._ref) : super(const EventListState()) {
    loadEvents();
  }

  /// Charge la première page d'événements.
  Future<void> loadEvents({
    String? search,
    String? status,
    int? categoryId,
    int perPage = 15,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      searchQuery: search,
      status: status,
      categoryId: categoryId,
    );

    try {
      final response = await _ref.read(eventServiceProvider).getEvents(
            search: search,
            status: status,
            categoryId: categoryId,
            perPage: perPage,
            page: 1,
          );

      if (response.data != null) {
        final data = response.data!;
        final parentCategories = data.filters.categories
            .where((cat) => cat.isParentCategory)
            .toList();
        state = state.copyWith(
          events: data.events,
          categories: [
            const Category(id: -1, name: 'Tous', slug: 'tous'),
            ...parentCategories,
          ],
          currentPage: data.pagination.currentPage,
          lastPage: data.pagination.lastPage,
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.message ?? 'Erreur lors du chargement des événements',
        );
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  /// Charge la page suivante (pagination infinie).
  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading || state.isLoadingMore) return;

    state = state.copyWith(isLoadingMore: true);
    try {
      final response = await _ref.read(eventServiceProvider).getEvents(
            search: state.searchQuery,
            status: state.status,
            categoryId: state.categoryId,
            page: state.currentPage + 1,
          );

      if (response.data != null) {
        state = state.copyWith(
          events: [...state.events, ...response.data!.events],
          currentPage: response.data!.pagination.currentPage,
          lastPage: response.data!.pagination.lastPage,
          isLoadingMore: false,
        );
      } else {
        state = state.copyWith(isLoadingMore: false);
      }
    } catch (e) {
      state = state.copyWith(isLoadingMore: false, error: e.toString());
    }
  }

  Future<void> refresh() => loadEvents(
        search: state.searchQuery,
        status: state.status,
        categoryId: state.categoryId,
      );

  Future<void> reset() => loadEvents();
}

final eventListProvider =
    StateNotifierProvider<EventListNotifier, EventListState>((ref) {
  return EventListNotifier(ref);
});
