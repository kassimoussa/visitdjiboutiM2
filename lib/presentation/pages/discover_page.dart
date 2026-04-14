import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/responsive.dart';
import '../../core/services/cache_service.dart';
import '../../core/services/localization_service.dart';
import '../../core/models/poi.dart';
import '../../core/models/category.dart';
import '../../providers/poi_provider.dart';
import '../widgets/poi_card.dart';
import '../../generated/l10n/app_localizations.dart';
import '../widgets/error_state_widget.dart';

class DiscoverPage extends ConsumerStatefulWidget {
  const DiscoverPage({super.key});

  @override
  ConsumerState<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends ConsumerState<DiscoverPage> {
  // Services utilitaires conservés (pas de données)
  final CacheService _cacheService = CacheService();
  final LocalizationService _localizationService = LocalizationService();
  final TextEditingController _searchController = TextEditingController();

  // État purement UI — les données viennent de poiListProvider
  Category? _selectedCategory;
  String? _selectedRegion;
  String _currentSearchQuery = '';

  // Liste des régions de Djibouti
  static const List<String> _regions = [
    'Djibouti',
    'Arta',
    'Ali Sabieh',
    'Dikhil',
    'Tadjourah',
    'Obock',
  ];

  @override
  void initState() {
    super.initState();
    _localizationService.addListener(_onLanguageChanged);
  }

  void _onLanguageChanged() {
    _cacheService.clearPoiCache();
    ref.read(poiListProvider.notifier).loadPois(perPage: 50);
  }

  /// Applique les filtres locaux sur la liste du provider.
  List<Poi> _computeFilteredPois(List<Poi> allPois) {
    List<Poi> filtered = List.from(allPois);

    if (_currentSearchQuery.isNotEmpty) {
      final q = _currentSearchQuery.toLowerCase();
      filtered = filtered.where((poi) {
        return poi.name.toLowerCase().contains(q) ||
            (poi.description?.toLowerCase().contains(q) ?? false) ||
            poi.primaryCategory.toLowerCase().contains(q);
      }).toList();
    }

    if (_selectedRegion != null) {
      filtered = filtered.where((poi) {
        return poi.region.toLowerCase() == _selectedRegion!.toLowerCase();
      }).toList();
    }

    // Filtrage par catégorie
    if (_selectedCategory != null) {
      filtered = filtered.where((poi) {
        if (_selectedCategory!.isParentCategory) {
          // Si c'est une catégorie parente, inclure toutes ses sous-catégories
          final childIds =
              _selectedCategory!.subCategories?.map((sub) => sub.id).toList() ??
              [];

          return poi.categories.any(
            (poiCategory) =>
                poiCategory.id == _selectedCategory!.id ||
                childIds.contains(poiCategory.id),
          );
        } else {
          // Si c'est une sous-catégorie, filtrer exactement
          return poi.categories.any(
            (poiCategory) => poiCategory.id == _selectedCategory!.id,
          );
        }
      }).toList();
    }

    return filtered;
  }

  // Construit une hiérarchie de catégories avec les données reçues de l'API
  List<Category> _buildCategoriesHierarchy(List<Category> flatCategories) {
    print('[DISCOVER] Nombre de catégories reçues: ${flatCategories.length}');

    // Séparer les catégories parentes (level 0 ou IDs spécifiques) et enfants
    final parentCategories = <Category>[];
    final childCategories = <Category>[];

    for (final category in flatCategories) {
      print(
        '[DISCOVER] Catégorie: ${category.name} (ID: ${category.id}, Level: ${category.level}, ParentId: ${category.parentId})',
      );

      if (category.isParentCategory) {
        parentCategories.add(category);
      } else {
        childCategories.add(category);
      }
    }

    // Construire la hiérarchie : associer les enfants à leurs parents
    final categoriesWithChildren = <Category>[];

    for (final parent in parentCategories) {
      // Trouver tous les enfants de cette catégorie parente
      final children = childCategories
          .where((child) => child.parentId == parent.id)
          .toList();

      if (children.isNotEmpty) {
        // Créer une nouvelle catégorie avec ses sous-catégories
        final categoryWithChildren = Category(
          id: parent.id,
          name: parent.name,
          slug: parent.slug,
          description: parent.description,
          color: parent.color,
          icon: parent.icon,
          parentId: parent.parentId,
          level: parent.level,
          subCategories: children,
        );
        categoriesWithChildren.add(categoryWithChildren);
      } else {
        // Ajouter la catégorie parente sans enfants
        categoriesWithChildren.add(parent);
      }
    }

    return categoriesWithChildren;
  }

  bool _isSearching = false;

  @override
  Widget build(BuildContext context) {
    Responsive.init(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    // Données depuis le provider
    final poiState = ref.watch(poiListProvider);
    final categories = _buildCategoriesHierarchy(poiState.categories);
    final filteredPois = _computeFilteredPois(poiState.pois);

    return Scaffold(
      appBar: AppBar(
        elevation: 0,
        centerTitle: true,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                cursorColor: Colors.white,
                onChanged: (value) {
                  setState(() => _currentSearchQuery = value);
                },
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context)!.discoverSearchHint,
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              )
            : Text(
                AppLocalizations.of(context)!.discoverTitle,
                style: TextStyle(
                  fontSize: ResponsiveConstants.headline5,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
        leading: IconButton(
          icon: Icon(
            _isSearching ? Icons.close : Icons.menu,
            color: Colors.white,
          ),
          onPressed: () {
            if (_isSearching) {
              setState(() {
                _isSearching = false;
                _searchController.clear();
                _currentSearchQuery = '';
              });
            } else {
              Scaffold.of(context).openDrawer();
            }
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _currentSearchQuery = '';
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.tune, color: Colors.white),
            onPressed: () => _showFiltersBottomSheet(categories),
            tooltip: 'Filtres',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_selectedCategory != null || _selectedRegion != null) ...[
            SizedBox(height: 8.h),
            _buildActiveFiltersChips(),
          ],
          SizedBox(height: ResponsiveConstants.smallSpace),
          Expanded(
            child: _buildContent(
              isSmallScreen: isSmallScreen,
              filteredPois: filteredPois,
              poiState: poiState,
              categories: categories,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFiltersChips() {
    return Container(
      padding: Responsive.symmetric(horizontal: 16),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (_selectedRegion != null)
            Chip(
              label: Text(_selectedRegion!),
              deleteIcon: const Icon(Icons.close, size: 18),
              onDeleted: () => setState(() => _selectedRegion = null),
            ),
          if (_selectedCategory != null)
            Chip(
              label: Text(_selectedCategory!.name),
              deleteIcon: const Icon(Icons.close, size: 18),
              onDeleted: () => setState(() => _selectedCategory = null),
            ),
        ],
      ),
    );
  }

  void _showFiltersBottomSheet(List<Category> categories) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => _buildFiltersSheet(categories),
    );
  }

  Widget _buildFiltersSheet(List<Category> categories) {
    return StatefulBuilder(
      builder: (context, setModalState) {
        return Container(
          padding: Responsive.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          child: SingleChildScrollView(
            child: Padding(
              padding: Responsive.all(20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Filtres',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setModalState(() {
                            _selectedCategory = null;
                            _selectedRegion = null;
                          });
                          setState(() {
                            _selectedCategory = null;
                            _selectedRegion = null;
                          });
                        },
                        child: Text(AppLocalizations.of(context)!.commonReset),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),

                  // Région
                  Text(
                    'Région',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _regions.map((region) {
                      final isSelected = _selectedRegion == region;
                      return FilterChip(
                        label: Text(region),
                        selected: isSelected,
                        onSelected: (selected) {
                          setModalState(() {
                            _selectedRegion = selected ? region : null;
                          });
                          setState(() {
                            _selectedRegion = selected ? region : null;
                          });
                        },
                        selectedColor: const Color(0xFF3860F8).withValues(alpha: 0.2),
                        checkmarkColor: const Color(0xFF3860F8),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: 20.h),

                  // Catégories
                  if (categories.isNotEmpty) ...[
                    Text(
                      'Catégorie',
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: categories.map((category) {
                        final isSelected = _selectedCategory?.id == category.id;
                        return FilterChip(
                          label: Text(category.name),
                          selected: isSelected,
                          onSelected: (selected) {
                            setModalState(() {
                              _selectedCategory = selected ? category : null;
                            });
                            setState(() {
                              _selectedCategory = selected ? category : null;
                            });
                          },
                          selectedColor: const Color(
                            0xFF3860F8,
                          ).withValues(alpha: 0.2),
                          checkmarkColor: const Color(0xFF3860F8),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: 20.h),
                  ],

                  // Bouton Appliquer
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.pop(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF3860F8),
                        padding: Responsive.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        AppLocalizations.of(context)!.commonApplyFilters,
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: 10.h),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildContent({
    required bool isSmallScreen,
    required List<Poi> filteredPois,
    required PoiListState poiState,
    required List<Category> categories,
  }) {
    if (poiState.isLoading && poiState.pois.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Color(0xFF3860F8)),
            SizedBox(height: ResponsiveConstants.mediumSpace),
            Text(AppLocalizations.of(context)!.commonLoading),
          ],
        ),
      );
    }

    if (poiState.hasError && poiState.pois.isEmpty) {
      return ErrorStateWidget.loading(
        resourceName: "points d'intérêt",
        errorDetails: poiState.error,
        onRetry: () => ref.read(poiListProvider.notifier).refresh(),
      );
    }

    if (filteredPois.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off, size: 64, color: Colors.grey[400]),
            SizedBox(height: ResponsiveConstants.mediumSpace),
            Text(
              AppLocalizations.of(context)!.eventsNoEventsFound,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: ResponsiveConstants.body1,
              ),
            ),
            if (_searchController.text.isNotEmpty ||
                _selectedCategory != null ||
                _selectedRegion != null)
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _selectedCategory = null;
                    _selectedRegion = null;
                    _currentSearchQuery = '';
                  });
                },
                child: Text(AppLocalizations.of(context)!.commonClearAll),
              ),
          ],
        ),
      );
    }

    // Pagination : afficher un spinner en bas si plus de pages disponibles
    final showLoadMore = poiState.hasMore &&
        filteredPois.length == poiState.pois.length;

    return RefreshIndicator(
      onRefresh: () => ref.read(poiListProvider.notifier).refresh(),
      color: const Color(0xFF3860F8),
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 12 : 16),
        itemCount: filteredPois.length + (showLoadMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= filteredPois.length) {
            if (!poiState.isLoadingMore) {
              Future.microtask(
                () => ref.read(poiListProvider.notifier).loadMore(),
              );
            }
            return Container(
              padding: Responsive.all(16),
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFF3860F8)),
              ),
            );
          }
          return PoiCard(poi: filteredPois[index]);
        },
      ),
    );
  }

  @override
  void dispose() {
    _localizationService.removeListener(_onLanguageChanged);
    _searchController.dispose();
    super.dispose();
  }
}
