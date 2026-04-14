import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/models/poi.dart';
import '../core/models/category.dart';
import 'services_provider.dart';

/// État de la liste des POIs avec pagination.
class PoiListState {
  final List<Poi> pois;
  final List<Category> categories;
  final bool isLoading;
  final bool isLoadingMore;
  final String? error;
  final int currentPage;
  final int lastPage;
  final String? searchQuery;
  final int? categoryId;
  final String? region;

  const PoiListState({
    this.pois = const [],
    this.categories = const [],
    this.isLoading = false,
    this.isLoadingMore = false,
    this.error,
    this.currentPage = 1,
    this.lastPage = 1,
    this.searchQuery,
    this.categoryId,
    this.region,
  });

  bool get hasMore => currentPage < lastPage;
  bool get hasError => error != null;

  PoiListState copyWith({
    List<Poi>? pois,
    List<Category>? categories,
    bool? isLoading,
    bool? isLoadingMore,
    String? error,
    int? currentPage,
    int? lastPage,
    String? searchQuery,
    int? categoryId,
    String? region,
    bool clearError = false,
  }) {
    return PoiListState(
      pois: pois ?? this.pois,
      categories: categories ?? this.categories,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      currentPage: currentPage ?? this.currentPage,
      lastPage: lastPage ?? this.lastPage,
      searchQuery: searchQuery ?? this.searchQuery,
      categoryId: categoryId ?? this.categoryId,
      region: region ?? this.region,
    );
  }
}

class PoiListNotifier extends StateNotifier<PoiListState> {
  final Ref _ref;

  PoiListNotifier(this._ref) : super(const PoiListState()) {
    loadPois();
  }

  /// Charge la première page de POIs.
  Future<void> loadPois({
    String? search,
    int? categoryId,
    String? region,
    int perPage = 50,
  }) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      searchQuery: search,
      categoryId: categoryId,
      region: region,
    );

    try {
      final response = await _ref.read(poiServiceProvider).getPois(
            search: search,
            categoryId: categoryId,
            region: region,
            perPage: perPage,
            page: 1,
          );

      if (response.data != null) {
        final data = response.data!;
        state = state.copyWith(
          pois: data.pois,
          categories: data.filters.categories,
          currentPage: data.pagination.currentPage,
          lastPage: data.pagination.lastPage,
          isLoading: false,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          error: response.message ?? 'Erreur lors du chargement des POIs',
        );
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
    }
  }

  /// Charge la page suivante (pagination infinie).
  Future<void> loadMore() async {
    if (!state.hasMore || state.isLoading || state.isLoadingMore) return;

    state = state.copyWith(isLoadingMore: true);

    try {
      final response = await _ref.read(poiServiceProvider).getPois(
            search: state.searchQuery,
            categoryId: state.categoryId,
            region: state.region,
            page: state.currentPage + 1,
          );

      if (response.data != null) {
        state = state.copyWith(
          pois: [...state.pois, ...response.data!.pois],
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

  /// Relance le chargement avec les mêmes filtres.
  Future<void> refresh() => loadPois(
        search: state.searchQuery,
        categoryId: state.categoryId,
        region: state.region,
      );

  /// Réinitialise les filtres et recharge.
  Future<void> reset() => loadPois();
}

final poiListProvider =
    StateNotifierProvider<PoiListNotifier, PoiListState>((ref) {
  return PoiListNotifier(ref);
});

/// Provider pour un POI unique par ID (utile pour les détails).
final poiDetailProvider =
    FutureProvider.family<Poi?, int>((ref, poiId) async {
  final response =
      await ref.read(poiServiceProvider).getPoiById(poiId);
  return response.data;
});
