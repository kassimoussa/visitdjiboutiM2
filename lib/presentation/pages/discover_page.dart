import 'package:flutter/material.dart';
import '../../../core/utils/responsive.dart';
import '../../core/services/poi_service.dart';
import '../../core/services/localization_service.dart';
import '../../core/models/poi.dart';
import '../../core/models/poi_list_response.dart';
import '../../core/models/api_response.dart';
import '../../core/models/category.dart';
import '../widgets/poi_card.dart';
import '../../generated/l10n/app_localizations.dart';
import '../../core/utils/retry_helper.dart';
import '../widgets/error_state_widget.dart';

import 'package:vd_gem/core/utils/app_logger.dart';
class DiscoverPage extends StatefulWidget {
  const DiscoverPage({super.key});

  @override
  State<DiscoverPage> createState() => _DiscoverPageState();
}

class _DiscoverPageState extends State<DiscoverPage> {
  final PoiService _poiService = PoiService();
  final LocalizationService _localizationService = LocalizationService();
  final TextEditingController _searchController = TextEditingController();

  List<Poi> _allPois = []; // Tous les POIs chargés
  List<Poi> _filteredPois = []; // POIs après filtrage local
  List<Category> _categories = [];
  bool _isLoading = true;
  String? _errorMessage;
  Category? _selectedCategory;
  String? _selectedRegion;
  String _currentSearchQuery = '';
  int _currentPage = 1;
  bool _hasMorePages = false;
  bool _isLoadingMore = false;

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

    // Écouter les changements de langue
    _localizationService.addListener(_onLanguageChanged);

    // Pas de purge du cache au démarrage : les lieux en cache s'affichent tout de
    // suite (et hors ligne) ; ils sont rechargés depuis le réseau s'ils sont périmés.
    _loadAllPois();
  }

  void _onLanguageChanged() {
    // Recharger les données quand la langue change
    logDebug('[DISCOVER PAGE] Langue changée - Rechargement forcé des données');

    // Le cache est par langue : on recharge simplement dans la nouvelle langue.
    _resetPagination();
    _loadAllPoisForced();
  }

  // Charge tous les POIs une seule fois depuis l'API
  Future<void> _loadAllPois({bool loadMore = false}) async {
    if (loadMore) {
      if (!_hasMorePages || _isLoadingMore) return;
      setState(() => _isLoadingMore = true);
    } else {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
        _currentPage = 1;
        _allPois.clear();
        _filteredPois.clear();
      });
    }

    try {
      final ApiResponse<PoiListData> response = await RetryHelper.apiCall(
        apiRequest: () => _poiService.getPois(
          page: loadMore ? _currentPage + 1 : 1,
          perPage: 100,
          useCache: true,
        ),
        maxAttempts: 3,
        operationName:
            "Chargement POIs DiscoverPage${loadMore ? ' (load more)' : ''}",
      );

      logDebug(
        '[DISCOVER PAGE] Réponse API reçue - success: ${response.isSuccess}, hasData: ${response.hasData}',
      );

      if (response.isSuccess && response.hasData) {
        final poisData = response.data!;
        logDebug('[DISCOVER PAGE] Nombre de POIs reçus: ${poisData.pois.length}');

        setState(() {
          if (loadMore) {
            _allPois.addAll(poisData.pois);
            _currentPage++;
          } else {
            _allPois = poisData.pois;
            // Créer des catégories avec hiérarchie pour l'écran Découvrir
            _categories = _buildCategoriesHierarchy(
              poisData.filters.categories,
            );
            _currentPage = poisData.pagination.currentPage;
          }
          _hasMorePages = poisData.pagination.hasNextPage;
          _isLoading = false;
          _isLoadingMore = false;
          _errorMessage = null;
        });

        // Appliquer les filtres actuels après le chargement
        _applyFilters();
      } else {
        throw Exception(response.message ?? 'Erreur de chargement POIs');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _isLoadingMore = false;
          _errorMessage = RetryHelper.getErrorMessage(e);
        });

        // Afficher une snackbar seulement si ce n'est pas un load more
        if (!loadMore) {
          ErrorSnackBar.show(
            context,
            title: AppLocalizations.of(context)!.commonErrorLoading,
            message: RetryHelper.getErrorMessage(e),
            onRetry: _loadAllPois,
          );
        }
      }
    }
  }

  /// Remet à zéro la pagination
  void _resetPagination() {
    _currentPage = 1;
    _hasMorePages = true;
    _allPois.clear();
    _filteredPois.clear();
  }

  /// Version forcée qui bypass le cache pour les changements de langue
  Future<void> _loadAllPoisForced() async {
    if (mounted) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final ApiResponse<PoiListData> response = await RetryHelper.apiCall(
        apiRequest: () =>
            _poiService.getPois(perPage: 50, page: 1, useCache: false),
        maxAttempts: 3,
        operationName:
            "Rechargement POIs forcé DiscoverPage (changement langue)",
      );

      if (response.isSuccess && response.hasData) {
        final poisData = response.data!;

        if (mounted) {
          setState(() {
            _allPois = poisData.pois;
            _categories = _buildCategoriesHierarchy(
              poisData.filters.categories,
            );
            _currentPage = poisData.pagination.currentPage + 1;
            _hasMorePages = poisData.pagination.hasNextPage;
            _isLoading = false;
            _errorMessage = null;
          });

          logDebug(
            '[DISCOVER PAGE] POIs rechargés: ${_allPois.length} items (langue: ${_localizationService.currentLanguageCode})',
          );

          // Appliquer les filtres après le rechargement
          _applyFilters();
        }
      } else {
        throw Exception(response.message ?? 'Erreur rechargement POIs');
      }
    } catch (e) {
      logDebug('[DISCOVER PAGE] Erreur rechargement forcé: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = RetryHelper.getErrorMessage(e);
        });

        ErrorSnackBar.show(
          context,
          title: AppLocalizations.of(context)!.commonErrorReloading,
          message: RetryHelper.getErrorMessage(e),
          onRetry: _loadAllPoisForced,
        );
      }
    }
  }

  // Applique les filtres localement sans recharger depuis l'API
  void _applyFilters() {
    List<Poi> filtered = List.from(_allPois);

    // Filtrage par recherche textuelle
    if (_currentSearchQuery.isNotEmpty) {
      final searchQuery = _currentSearchQuery.toLowerCase();
      filtered = filtered.where((poi) {
        return poi.name.toLowerCase().contains(searchQuery) ||
            (poi.description?.toLowerCase().contains(searchQuery) ?? false) ||
            poi.primaryCategory.toLowerCase().contains(searchQuery);
      }).toList();
    }

    // Filtrage par région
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

    setState(() {
      _filteredPois = filtered;
    });

    logDebug(
      '[DISCOVER] Filtres appliqués: ${_filteredPois.length}/${_allPois.length} POIs',
    );
  }

  Future<void> _refreshPois() async {
    await _loadAllPois();
  }

  // Construit une hiérarchie de catégories avec les données reçues de l'API
  List<Category> _buildCategoriesHierarchy(List<Category> flatCategories) {
    logDebug('[DISCOVER] Nombre de catégories reçues: ${flatCategories.length}');

    // Séparer les catégories parentes (level 0 ou IDs spécifiques) et enfants
    final parentCategories = <Category>[];
    final childCategories = <Category>[];

    for (final category in flatCategories) {
      logDebug(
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
                  setState(() {
                    _currentSearchQuery = value;
                  });
                  _applyFilters();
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
                _applyFilters();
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
                  _applyFilters();
                }
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.tune, color: Colors.white),
            onPressed: _showFiltersBottomSheet,
            tooltip: AppLocalizations.of(context)!.commonFilters,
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
          // Contenu principal
          Expanded(child: _buildContent(isSmallScreen)),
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
              onDeleted: () {
                setState(() {
                  _selectedRegion = null;
                });
                _applyFilters();
              },
            ),
          if (_selectedCategory != null)
            Chip(
              label: Text(_selectedCategory!.name),
              deleteIcon: const Icon(Icons.close, size: 18),
              onDeleted: () {
                setState(() {
                  _selectedCategory = null;
                });
                _applyFilters();
              },
            ),
        ],
      ),
    );
  }

  void _showFiltersBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => _buildFiltersSheet(),
    );
  }

  Widget _buildFiltersSheet() {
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
                        AppLocalizations.of(context)!.commonFilters,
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
                    AppLocalizations.of(context)!.activitiesRegion,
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
                  if (_categories.isNotEmpty) ...[
                    Text(
                      AppLocalizations.of(context)!.commonCategory,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: 10.h),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _categories.map((category) {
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
                      onPressed: () {
                        Navigator.pop(context);
                        _applyFilters();
                      },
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

  Widget _buildContent(bool isSmallScreen) {
    if (_isLoading) {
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

    if (_errorMessage != null) {
      return ErrorStateWidget.loading(
        errorDetails: _errorMessage,
        onRetry: _loadAllPois,
      );
    }

    if (_filteredPois.isEmpty) {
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
                  _applyFilters();
                },
                child: Text(AppLocalizations.of(context)!.commonClearAll),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshPois,
      color: const Color(0xFF3860F8),
      child: ListView.builder(
        padding: EdgeInsets.symmetric(horizontal: isSmallScreen ? 12 : 16),
        itemCount:
            _filteredPois.length +
            (_hasMorePages && _filteredPois.length == _allPois.length ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _filteredPois.length) {
            // Indicateur de chargement pour plus de données seulement si on affiche tous les POIs
            if (!_isLoadingMore && _filteredPois.length == _allPois.length) {
              // Déclencher le chargement automatiquement
              Future.microtask(() => _loadAllPois(loadMore: true));
            }
            return Container(
              padding: Responsive.all(16),
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFF3860F8)),
              ),
            );
          }

          final poi = _filteredPois[index];
          return PoiCard(poi: poi);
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
