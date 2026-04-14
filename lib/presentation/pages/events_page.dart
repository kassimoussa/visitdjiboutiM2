import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/services/localization_service.dart';
import '../../core/models/category.dart';
import '../../generated/l10n/app_localizations.dart';
import '../widgets/error_state_widget.dart';
import '../widgets/event_card.dart';
import '../../core/utils/responsive.dart';
import '../../providers/events_provider.dart';

class EventsPage extends ConsumerStatefulWidget {
  const EventsPage({super.key});

  @override
  ConsumerState<EventsPage> createState() => _EventsPageState();
}

class _EventsPageState extends ConsumerState<EventsPage> {
  final LocalizationService _localizationService = LocalizationService();
  final TextEditingController _searchController = TextEditingController();
  Timer? _debounce;

  // État UI local — les données viennent de eventListProvider
  String _selectedCategoryName = 'Tous';
  String _selectedStatus = 'all';
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    _localizationService.addListener(_onLanguageChanged);
  }

  void _onLanguageChanged() {
    _reloadWithCurrentFilters();
  }

  void _reloadWithCurrentFilters() {
    final categories = ref.read(eventListProvider).categories;
    final categoryId = _resolveCategoryId(categories);
    ref.read(eventListProvider.notifier).loadEvents(
          search: _searchController.text.isEmpty ? null : _searchController.text,
          status: _selectedStatus == 'all' ? null : _selectedStatus,
          categoryId: categoryId,
        );
  }

  int? _resolveCategoryId(List<Category> categories) {
    if (_selectedCategoryName == 'Tous') return null;
    final match = categories.firstWhere(
      (c) => c.name == _selectedCategoryName,
      orElse: () => const Category(id: -1, name: '', slug: ''),
    );
    return match.id == -1 ? null : match.id;
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _reloadWithCurrentFilters();
    });
  }

  bool _hasActiveFilters() {
    return _selectedCategoryName != 'Tous' || _selectedStatus != 'all';
  }

  @override
  Widget build(BuildContext context) {
    Responsive.init(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    final eventState = ref.watch(eventListProvider);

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
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: AppLocalizations.of(context)!.eventsSearchHint,
                  hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
              )
            : Text(
                AppLocalizations.of(context)!.eventsTitle,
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
              });
              _reloadWithCurrentFilters();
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
                }
              });
              if (!_isSearching) _reloadWithCurrentFilters();
            },
          ),
          IconButton(
            icon: const Icon(Icons.tune, color: Colors.white),
            onPressed: () => _showFiltersBottomSheet(eventState.categories),
            tooltip: 'Filtres',
          ),
        ],
      ),
      body: Column(
        children: [
          if (_hasActiveFilters()) ...[
            SizedBox(height: 8.h),
            _buildActiveFiltersChips(),
          ],
          SizedBox(height: ResponsiveConstants.smallSpace),
          Expanded(
            child: _buildContent(
              isSmallScreen: isSmallScreen,
              eventState: eventState,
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
          if (_selectedStatus != 'all')
            Chip(
              label: Text(_getStatusLabel(_selectedStatus)),
              deleteIcon: const Icon(Icons.close, size: 18),
              onDeleted: () {
                setState(() => _selectedStatus = 'all');
                _reloadWithCurrentFilters();
              },
            ),
          if (_selectedCategoryName != 'Tous')
            Chip(
              label: Text(_selectedCategoryName),
              deleteIcon: const Icon(Icons.close, size: 18),
              onDeleted: () {
                setState(() => _selectedCategoryName = 'Tous');
                _reloadWithCurrentFilters();
              },
            ),
        ],
      ),
    );
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'all':
        return AppLocalizations.of(context)!.eventsAll;
      case 'upcoming':
        return AppLocalizations.of(context)!.eventsUpcoming;
      case 'ongoing':
        return AppLocalizations.of(context)!.eventsOngoing;
      default:
        return status;
    }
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
                            _selectedCategoryName = 'Tous';
                            _selectedStatus = 'all';
                          });
                          setState(() {
                            _selectedCategoryName = 'Tous';
                            _selectedStatus = 'all';
                          });
                        },
                        child: Text(AppLocalizations.of(context)!.commonReset),
                      ),
                    ],
                  ),
                  SizedBox(height: 20.h),

                  // Statut
                  Text(
                    'Statut',
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  SizedBox(height: 10.h),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterChip(
                        label: Text(AppLocalizations.of(context)!.eventsAll),
                        selected: _selectedStatus == 'all',
                        onSelected: (_) {
                          setModalState(() => _selectedStatus = 'all');
                          setState(() => _selectedStatus = 'all');
                        },
                        selectedColor: const Color(0xFF3860F8).withValues(alpha: 0.2),
                        checkmarkColor: const Color(0xFF3860F8),
                      ),
                      FilterChip(
                        label: Text(AppLocalizations.of(context)!.eventsUpcoming),
                        selected: _selectedStatus == 'upcoming',
                        onSelected: (_) {
                          setModalState(() => _selectedStatus = 'upcoming');
                          setState(() => _selectedStatus = 'upcoming');
                        },
                        selectedColor: const Color(0xFF3860F8).withValues(alpha: 0.2),
                        checkmarkColor: const Color(0xFF3860F8),
                      ),
                      FilterChip(
                        label: Text(AppLocalizations.of(context)!.eventsOngoing),
                        selected: _selectedStatus == 'ongoing',
                        onSelected: (_) {
                          setModalState(() => _selectedStatus = 'ongoing');
                          setState(() => _selectedStatus = 'ongoing');
                        },
                        selectedColor: const Color(0xFF3860F8).withValues(alpha: 0.2),
                        checkmarkColor: const Color(0xFF3860F8),
                      ),
                    ],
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
                        final isSelected = _selectedCategoryName == category.name;
                        return FilterChip(
                          label: Text(category.name),
                          selected: isSelected,
                          onSelected: (selected) {
                            final name = selected ? category.name : 'Tous';
                            setModalState(() => _selectedCategoryName = name);
                            setState(() => _selectedCategoryName = name);
                          },
                          selectedColor: const Color(0xFF3860F8).withValues(alpha: 0.2),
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
                        _reloadWithCurrentFilters();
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

  Widget _buildContent({
    required bool isSmallScreen,
    required EventListState eventState,
  }) {
    if (eventState.isLoading && eventState.events.isEmpty) {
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

    if (eventState.hasError && eventState.events.isEmpty) {
      return ErrorStateWidget.loading(
        resourceName: "événements",
        errorDetails: eventState.error,
        onRetry: () => ref.read(eventListProvider.notifier).refresh(),
      );
    }

    if (eventState.events.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.event_busy, size: 64, color: Colors.grey[400]),
            SizedBox(height: ResponsiveConstants.mediumSpace),
            Text(
              AppLocalizations.of(context)!.eventsNoEventsFound,
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: ResponsiveConstants.body1,
              ),
            ),
            if (_searchController.text.isNotEmpty ||
                _selectedCategoryName != 'Tous' ||
                _selectedStatus != 'all')
              TextButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() {
                    _selectedCategoryName = 'Tous';
                    _selectedStatus = 'all';
                  });
                  _reloadWithCurrentFilters();
                },
                child: Text(AppLocalizations.of(context)!.eventsClearFilters),
              ),
          ],
        ),
      );
    }

    final showLoadMore = eventState.hasMore;

    return RefreshIndicator(
      onRefresh: () => ref.read(eventListProvider.notifier).refresh(),
      color: const Color(0xFF3860F8),
      child: ListView.builder(
        padding: EdgeInsets.symmetric(
          horizontal: ResponsiveConstants.mediumSpace,
        ),
        itemCount: eventState.events.length + (showLoadMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= eventState.events.length) {
            if (!eventState.isLoadingMore) {
              Future.microtask(
                () => ref.read(eventListProvider.notifier).loadMore(),
              );
            }
            return Container(
              padding: EdgeInsets.all(ResponsiveConstants.mediumSpace),
              child: const Center(
                child: CircularProgressIndicator(color: Color(0xFF3860F8)),
              ),
            );
          }
          return EventCard(event: eventState.events[index]);
        },
      ),
    );
  }

  @override
  void dispose() {
    _localizationService.removeListener(_onLanguageChanged);
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }
}
