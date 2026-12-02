import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/services/home_content_service.dart';
import '../../core/services/connectivity_service.dart';
import '../../core/services/localization_service.dart';
import '../../core/models/country_presentation.dart';
import '../../core/models/poi.dart';
import '../../core/models/tour.dart';
import '../../core/models/simple_activity.dart';
import '../widgets/poi_card.dart';
import '../widgets/event_card.dart';
import '../widgets/tour_card.dart';
import '../widgets/simple_activity_card.dart';
import '../../core/models/event.dart';
import '../../core/models/poi_list_response.dart';
import '../../core/models/event_list_response.dart';
import '../../core/models/api_response.dart';
import 'region_detail_page.dart';
import '../../generated/l10n/app_localizations.dart';
import '../../core/utils/responsive.dart';
import 'tour_operators_page.dart';
import 'tours_page.dart';
import 'activities_page.dart';
import 'essentials_page.dart';
import 'embassies_page.dart';
import 'country_presentation_page.dart';
import 'practical_info_page.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/retry_helper.dart';
import '../widgets/error_state_widget.dart';
import '../widgets/country_presentation_card.dart';

class HomePage extends StatefulWidget {
  final Function(int) onTabChange;
  const HomePage({super.key, required this.onTabChange});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final LocalizationService _localizationService = LocalizationService();

  List<Poi> _featuredPois = [];
  List<Event> _upcomingEvents = [];
  List<Tour> _featuredTours = [];
  List<SimpleActivity> _featuredActivities = [];
  bool _isLoadingPois = true;
  bool _isLoadingEvents = true;
  bool _isLoadingTours = true;
  bool _isLoadingActivities = true;

  PageController? _poisPageController;
  PageController? _eventsPageController;
  PageController? _toursPageController;
  Timer? _timer;
  StreamSubscription<bool>? _connectivitySubscription;

  /// Contenu de la carte « Présentation du pays » (absent tant qu'il n'est pas chargé).
  CountryPresentation? _countryPresentation;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _eventsPageController = PageController(viewportFraction: 0.85);

    // Écouter les changements de langue
    _localizationService.addListener(_onLanguageChanged);

    // Quand la connexion revient, l'accueil affiche encore la dernière version
    // connue : on le recharge pour le mettre à jour.
    _connectivitySubscription = ConnectivityService().connectivityStream.listen(
      (isOnline) {
        if (isOnline) {
          Future.delayed(const Duration(seconds: 2), () {
            if (mounted && ConnectivityService().isOnline) _refreshAll();
          });
        }
      },
    );

    // Pas de purge du cache au démarrage : les données en cache s'affichent
    // tout de suite et servent de secours hors ligne (chaque requête a sa
    // propre entrée, par langue).
    _loadAll();
  }

  void _onLanguageChanged() {
    // Recharger les données quand la langue change
    // print('[HOME PAGE] Langue changée - Rechargement forcé des données');

    // Le cache est par langue : pas besoin de le vider (et on garde ainsi le
    // contenu des autres langues utilisable hors ligne).

    // Ajouter un petit délai pour laisser le temps au service de mettre à jour les headers
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _loadAll(forceRefresh: true);
    });
  }

  @override
  void dispose() {
    _localizationService.removeListener(_onLanguageChanged);
    _connectivitySubscription?.cancel();
    _timer?.cancel();
    _poisPageController?.dispose();
    _eventsPageController?.dispose();
    _toursPageController?.dispose();
    super.dispose();
  }

  /// Charge les 4 sections. Sans [forceRefresh], la dernière version en cache
  /// (même périmée) s'affiche d'abord, sans attendre le réseau ; la version à
  /// jour la remplace dès qu'elle arrive. Avant le 02/12/2026, un cache périmé
  /// (plus de 30 min à 2 h) laissait les squelettes affichés jusqu'à la réponse.
  Future<void> _loadAll({bool forceRefresh = false}) => Future.wait([
    _loadCountryPresentation(forceRefresh: forceRefresh),
    _loadFeaturedPois(forceRefresh: forceRefresh),
    _loadUpcomingEvents(forceRefresh: forceRefresh),
    _loadFeaturedTours(forceRefresh: forceRefresh),
    _loadFeaturedActivities(forceRefresh: forceRefresh),
  ]);

  /// Carte « Présentation du pays » : dernière version en cache d'abord (même
  /// périmée), puis version à jour. Une erreur n'affiche rien : la carte est
  /// simplement absente tant qu'aucune version n'est disponible.
  Future<void> _loadCountryPresentation({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      try {
        final cached = await HomeContentService.countryPresentation(
          cacheOnly: true,
        );
        if (mounted) setState(() => _countryPresentation = cached);
      } catch (_) {
        // Pas de cache : on attend le réseau
      }
    }
    try {
      final fresh = await HomeContentService.countryPresentation(
        useCache: !forceRefresh,
      );
      if (mounted) setState(() => _countryPresentation = fresh);
    } catch (e) {
      logDebug('[HOME] Présentation du pays indisponible: $e');
    }
  }

  /// Chargement « cache d'abord, puis réseau » d'une section.
  ///
  /// [cached] et [network] renvoient `null` quand il n'y a rien à afficher.
  /// Les squelettes ne s'affichent que si la section est vide, et l'erreur
  /// n'est signalée que s'il n'y a toujours rien à montrer.
  Future<void> _loadSection<T>({
    required bool forceRefresh,
    required Future<T?> Function() cached,
    required Future<T?> Function() network,
    required void Function(T data) apply,
    required bool Function() isEmpty,
    required void Function(bool loading) setLoading,
    required String Function(AppLocalizations l10n) errorTitle,
    required VoidCallback onRetry,
  }) async {
    if (isEmpty()) setState(() => setLoading(true));

    if (!forceRefresh) {
      try {
        final data = await cached();
        if (data != null && mounted) {
          setState(() {
            apply(data);
            setLoading(false);
          });
        }
      } catch (_) {
        // Pas de cache : on attend le réseau
      }
    }

    Object? error;
    T? data;
    try {
      data = await network();
    } catch (e) {
      error = e;
    }
    if (!mounted) return;

    setState(() {
      if (data != null) apply(data);
      setLoading(false);
    });
    if (data == null && isEmpty() && error != null) {
      ErrorSnackBar.show(
        context,
        title: errorTitle(AppLocalizations.of(context)!),
        message: RetryHelper.getErrorMessage(error),
        onRetry: onRetry,
      );
    }
  }

  Future<void> _loadFeaturedPois({bool forceRefresh = false}) {
    PoiListData? ok(ApiResponse<PoiListData> r) =>
        r.isSuccess && r.hasData ? r.data : null;
    return _loadSection<PoiListData>(
      forceRefresh: forceRefresh,
      cached: () async => ok(await HomeContentService.pois(cacheOnly: true)),
      network: () async {
        final r = await RetryHelper.apiCall(
          apiRequest: () => HomeContentService.pois(useCache: !forceRefresh),
          maxAttempts: 3,
          operationName: 'Chargement POIs HomePage',
        );
        if (ok(r) == null) throw Exception(r.message ?? 'Erreur POIs');
        return r.data;
      },
      apply: (data) {
        if (_applyPois(data.pois) && _featuredPois.length > 1) {
          _setupCarousel();
        }
      },
      isEmpty: () => _featuredPois.isEmpty,
      setLoading: (v) => _isLoadingPois = v,
      errorTitle: (l) => l.homeErrorPois,
      onRetry: () => _loadFeaturedPois(forceRefresh: true),
    );
  }

  /// Met à jour les lieux affichés. Si les mêmes lieux sont encore là (mise à
  /// jour après l'affichage du cache, changement de langue), on garde la même
  /// sélection et le même ordre : le carrousel ne saute pas. Sinon, nouvelle
  /// sélection au hasard. Retourne `true` si la sélection a changé.
  bool _applyPois(List<Poi> all) {
    final byId = {for (final p in all) p.id: p};
    final kept = _featuredPois.map((p) => byId[p.id]).whereType<Poi>().toList();
    if (kept.isNotEmpty && kept.length == _featuredPois.length) {
      _featuredPois = kept;
      return false;
    }
    _featuredPois = ([
      ...all,
    ]..shuffle()).take(HomeContentService.featuredPoiCount).toList();
    return true;
  }

  void _setupCarousel() {
    _currentPage = _featuredPois.isNotEmpty ? _featuredPois.length * 10 : 0;
    _poisPageController?.dispose();
    _poisPageController = PageController(
      viewportFraction: 0.8,
      initialPage: _currentPage,
    );
    _startAutoScroll();
  }

  void _startAutoScroll() {
    // Auto-scroll désactivé temporairement - Mode manuel uniquement
    _timer?.cancel();
    // if (_featuredPois.length > 1) {
    //   _timer = Timer.periodic(const Duration(seconds: 4), (timer) {
    //     if (_poisPageController != null && _poisPageController!.hasClients) {
    //       _currentPage++;
    //       _poisPageController!.animateToPage(
    //         _currentPage,
    //         duration: const Duration(milliseconds: 800),
    //         curve: Curves.easeInOut,
    //       );
    //     }
    //   });
    // }
  }

  Future<void> _loadUpcomingEvents({bool forceRefresh = false}) {
    List<Event>? ok(ApiResponse<EventListData> r) =>
        r.isSuccess && r.hasData ? r.data!.events : null;
    return _loadSection<List<Event>>(
      forceRefresh: forceRefresh,
      cached: () async =>
          ok(await HomeContentService.upcomingEvents(cacheOnly: true)),
      network: () async {
        final r = await RetryHelper.apiCall(
          apiRequest: () =>
              HomeContentService.upcomingEvents(useCache: !forceRefresh),
          maxAttempts: 3,
          operationName: 'Chargement événements HomePage',
        );
        return ok(r) ?? (throw Exception(r.message ?? 'Erreur événements'));
      },
      apply: (events) => _upcomingEvents = events,
      isEmpty: () => _upcomingEvents.isEmpty,
      setLoading: (v) => _isLoadingEvents = v,
      errorTitle: (l) => l.homeErrorEvents,
      onRetry: () => _loadUpcomingEvents(forceRefresh: true),
    );
  }

  Future<void> _loadFeaturedTours({bool forceRefresh = false}) {
    return _loadSection<List<Tour>>(
      forceRefresh: forceRefresh,
      cached: () async =>
          (await HomeContentService.featuredTours(cacheOnly: true)).data.tours,
      network: () async => (await RetryHelper.apiCall(
        apiRequest: () =>
            HomeContentService.featuredTours(useCache: !forceRefresh),
        maxAttempts: 3,
        operationName: 'Chargement tours HomePage',
      )).data.tours,
      apply: (tours) => _featuredTours = tours,
      isEmpty: () => _featuredTours.isEmpty,
      setLoading: (v) => _isLoadingTours = v,
      errorTitle: (l) => l.homeErrorTours,
      onRetry: () => _loadFeaturedTours(forceRefresh: true),
    );
  }

  Future<void> _loadFeaturedActivities({bool forceRefresh = false}) {
    // Le service renvoie une liste vide quand il n'a rien (ni cache ni réseau).
    List<SimpleActivity>? nonEmpty(List<SimpleActivity> l) =>
        l.isEmpty ? null : l;
    return _loadSection<List<SimpleActivity>>(
      forceRefresh: forceRefresh,
      cached: () async => nonEmpty(
        await HomeContentService.featuredActivities(cacheOnly: true),
      ),
      network: () async => nonEmpty(
        await RetryHelper.apiCall(
          apiRequest: () =>
              HomeContentService.featuredActivities(useCache: !forceRefresh),
          maxAttempts: 3,
          operationName: 'Chargement activités HomePage',
        ),
      ),
      apply: (activities) => _featuredActivities = activities,
      isEmpty: () => _featuredActivities.isEmpty,
      setLoading: (v) => _isLoadingActivities = v,
      errorTitle: (l) => l.homeErrorActivities,
      onRetry: () => _loadFeaturedActivities(forceRefresh: true),
    );
  }

  /// Tirer pour rafraîchir : force le réseau sans vider le cache ni masquer
  /// le contenu affiché (si la connexion échoue, il reste à l'écran).
  Future<void> _refreshAll() => _loadAll(forceRefresh: true);

  @override
  Widget build(BuildContext context) {
    Responsive.init(context);
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallScreen = screenWidth < 400;

    return RefreshIndicator(
      onRefresh: _refreshAll,
      color: const Color(0xFF3860F8),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(ResponsiveConstants.mediumSpace),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_countryPresentation?.card.isDisplayable ?? false) ...[
              CountryPresentationCard(
                card: _countryPresentation!.card,
                onSeeAll: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CountryPresentationPage(
                      presentation: _countryPresentation,
                    ),
                  ),
                ),
              ),

              SizedBox(height: ResponsiveConstants.largeSpace),
            ],

            _buildSectionHeader(
              title: AppLocalizations.of(context)!.homeDiscoverByRegion,
              subtitle: AppLocalizations.of(
                context,
              )!.homeDiscoverByRegionSubtitle,
            ),
            SizedBox(height: ResponsiveConstants.smallSpace),
            _buildRegionGrid(isSmallScreen),

            SizedBox(height: ResponsiveConstants.largeSpace),

            _buildSectionHeader(
              title: AppLocalizations.of(context)!.homeFeaturedPois,
              onShuffle: _isLoadingPois ? null : _loadFeaturedPois,
              onSeeAll: () => widget.onTabChange(1),
            ),
            SizedBox(height: ResponsiveConstants.smallSpace),
            _buildFeaturedPoisCarousel(isSmallScreen),

            SizedBox(height: ResponsiveConstants.largeSpace),

            _buildSectionHeader(
              title: AppLocalizations.of(context)!.homeFeaturedTours,
              onSeeAll: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ToursPage(showFeaturedOnly: true),
                ),
              ),
            ),
            SizedBox(height: ResponsiveConstants.smallSpace),
            _buildFeaturedToursCarousel(),

            SizedBox(height: ResponsiveConstants.largeSpace),

            _buildSectionHeader(
              title: AppLocalizations.of(context)!.homePopularActivities,
              onSeeAll: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ActivitiesPage(showFeaturedOnly: true),
                ),
              ),
            ),
            SizedBox(height: ResponsiveConstants.smallSpace),
            _buildFeaturedActivitiesCarousel(),

            SizedBox(height: ResponsiveConstants.largeSpace),

            // Événements : affichés uniquement s'il y en a à venir
            if (!_isLoadingEvents && _upcomingEvents.isNotEmpty) ...[
              _buildSectionHeader(
                title: AppLocalizations.of(context)!.homeUpcomingEvents,
                onSeeAll: () => widget.onTabChange(2),
              ),
              SizedBox(height: ResponsiveConstants.smallSpace),
              _buildUpcomingEventsCarousel(),

              SizedBox(height: ResponsiveConstants.largeSpace),
            ],

            _buildSectionHeader(
              title: AppLocalizations.of(context)!.homeEssentials,
            ),
            SizedBox(height: ResponsiveConstants.smallSpace),
            _buildEssentialsSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    String? subtitle,
    VoidCallback? onShuffle,
    VoidCallback? onSeeAll,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Utiliser Expanded pour éviter le débordement
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: ResponsiveConstants.subtitle1,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (subtitle != null)
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: ResponsiveConstants.body2,
                    color: Colors.grey[600],
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        // Utiliser SizedBox pour fixer la largeur des actions
        SizedBox(
          width: onSeeAll != null && onShuffle != null ? 140.w : 80.w,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              if (onSeeAll != null)
                TextButton(
                  onPressed: onSeeAll,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    minimumSize: Size(60.w, 36.h),
                  ),
                  child: Text(
                    AppLocalizations.of(context)!.commonSeeAll,
                    style: TextStyle(
                      color: const Color(0xFF3860F8),
                      fontSize: ResponsiveConstants.caption,
                    ),
                  ),
                ),
              if (onShuffle != null)
                IconButton(
                  onPressed: onShuffle,
                  icon: const Icon(Icons.refresh),
                  tooltip: AppLocalizations.of(context)!.homeShufflePois,
                  color: const Color(0xFF3860F8),
                  padding: EdgeInsets.all(8.w),
                  constraints: BoxConstraints(minWidth: 40.w, minHeight: 40.h),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturedPoisCarousel(bool isSmallScreen) {
    return SizedBox(
      height: 350.h,
      child: _isLoadingPois
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF3860F8)),
            )
          : _featuredPois.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.location_off,
                    size: 64.sp,
                    color: Colors.grey[400],
                  ),
                  SizedBox(height: ResponsiveConstants.mediumSpace),
                  Text(
                    AppLocalizations.of(context)!.homeNoFeaturedPois,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: ResponsiveConstants.body1,
                    ),
                  ),
                ],
              ),
            )
          : NotificationListener<ScrollNotification>(
              onNotification: (notification) {
                if (notification is UserScrollNotification) {
                  _timer?.cancel();
                } else if (notification is ScrollEndNotification) {
                  _startAutoScroll();
                }
                return true;
              },
              child: PageView.builder(
                controller: _poisPageController,
                itemBuilder: (context, index) {
                  final poi = _featuredPois[index % _featuredPois.length];
                  return AnimatedBuilder(
                    animation: _poisPageController!,
                    builder: (context, child) {
                      double scale = 1.0;
                      if (_poisPageController!.position.haveDimensions) {
                        double page = _poisPageController!.page ?? 0.0;
                        double difference = (page - index).abs();
                        scale = max(0.85, 1.0 - difference * 0.15);
                      }
                      return Transform.scale(scale: scale, child: child);
                    },
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4.w),
                      child: PoiCard(poi: poi),
                    ),
                  );
                },
              ),
            ),
    );
  }

  /// Carrousel des événements à venir. N'est construit que si la liste n'est
  /// pas vide (voir [build]).
  Widget _buildUpcomingEventsCarousel() {
    return SizedBox(
      height: 350.h,
      child: PageView.builder(
        controller: _eventsPageController,
        itemCount: _upcomingEvents.length,
        itemBuilder: (context, index) {
          final event = _upcomingEvents[index];
          return AnimatedBuilder(
            animation: _eventsPageController!,
            builder: (context, child) {
              double scale = 1.0;
              if (_eventsPageController!.position.haveDimensions) {
                double page = _eventsPageController!.page ?? 0.0;
                double difference = (page - index).abs();
                scale = max(0.85, 1.0 - difference * 0.15);
              }
              return Transform.scale(scale: scale, child: child);
            },
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.w),
              child: EventCard(event: event),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFeaturedToursCarousel() {
    _toursPageController ??= PageController(viewportFraction: 0.85);

    return SizedBox(
      height: 340.h,
      child: _isLoadingTours
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF3860F8)),
            )
          : _featuredTours.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.tour_outlined,
                    size: 64.sp,
                    color: Colors.grey[400],
                  ),
                  SizedBox(height: ResponsiveConstants.mediumSpace),
                  Text(
                    AppLocalizations.of(context)!.homeNoFeaturedTours,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: ResponsiveConstants.body1,
                    ),
                  ),
                ],
              ),
            )
          : PageView.builder(
              controller: _toursPageController,
              itemCount: _featuredTours.length,
              itemBuilder: (context, index) {
                final tour = _featuredTours[index];
                return AnimatedBuilder(
                  animation: _toursPageController!,
                  builder: (context, child) {
                    double scale = 1.0;
                    if (_toursPageController!.position.haveDimensions) {
                      double page = _toursPageController!.page ?? 0.0;
                      double difference = (page - index).abs();
                      scale = max(0.85, 1.0 - difference * 0.15);
                    }
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    child: TourCard(tour: tour),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildFeaturedActivitiesCarousel() {
    PageController activitiesPageController = PageController(
      viewportFraction: 0.85,
    );

    return SizedBox(
      height: 350.h,
      child: _isLoadingActivities
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF3860F8)),
            )
          : _featuredActivities.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.directions_run_outlined,
                    size: 64.sp,
                    color: Colors.grey[400],
                  ),
                  SizedBox(height: ResponsiveConstants.mediumSpace),
                  Text(
                    AppLocalizations.of(context)!.homeNoActivities,
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: ResponsiveConstants.body1,
                    ),
                  ),
                ],
              ),
            )
          : PageView.builder(
              controller: activitiesPageController,
              itemCount: _featuredActivities.length,
              itemBuilder: (context, index) {
                final activity = _featuredActivities[index];
                return AnimatedBuilder(
                  animation: activitiesPageController,
                  builder: (context, child) {
                    double scale = 1.0;
                    if (activitiesPageController.position.haveDimensions) {
                      double page = activitiesPageController.page ?? 0.0;
                      double difference = (page - index).abs();
                      scale = max(0.85, 1.0 - difference * 0.15);
                    }
                    return Transform.scale(scale: scale, child: child);
                  },
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 4.w),
                    child: SimpleActivityCard(activity: activity),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildRegionGrid(bool isSmallScreen) {
    return GridView.count(
      crossAxisCount: isSmallScreen ? 2 : 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: isSmallScreen ? 12 : 12,
      crossAxisSpacing: isSmallScreen ? 12 : 12,
      childAspectRatio: isSmallScreen ? 1.5 : 1.5,
      children: [
        _buildRegionCard(
          AppLocalizations.of(context)!.homeRegionDjibouti,
          '🏙️',
          const Color(0xFF3860F8),
        ),
        _buildRegionCard(
          AppLocalizations.of(context)!.homeRegionTadjourah,
          '🏔️',
          const Color(0xFF009639),
        ),
        _buildRegionCard(
          AppLocalizations.of(context)!.homeRegionAliSabieh,
          '🌄',
          const Color(0xFF0072CE),
        ),
        _buildRegionCard(
          AppLocalizations.of(context)!.homeRegionDikhil,
          '🏜️',
          const Color(0xFFE8D5A3),
        ),
        _buildRegionCard(
          AppLocalizations.of(context)!.homeRegionObock,
          '⛵',
          const Color(0xFF006B96),
        ),
        _buildRegionCard(
          AppLocalizations.of(context)!.homeRegionArta,
          '🌿',
          const Color(0xFF10B981),
        ),
      ],
    );
  }

  Widget _buildRegionCard(String title, String emoji, Color color) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => RegionDetailPage(regionName: title),
            ),
          );
        },
        borderRadius: BorderRadius.circular(ResponsiveConstants.mediumRadius),
        child: Container(
          height: ResponsiveConstants.cardImageHeight,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(
              ResponsiveConstants.mediumRadius,
            ),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withValues(alpha: 0.9),
                color.withValues(alpha: 0.7),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 8.w,
                offset: Offset(0, 2.h),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned(
                top: 8.h,
                right: 8.w,
                child: Container(
                  width: 20.w,
                  height: 20.h,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(emoji, style: TextStyle(fontSize: 36.sp)),
                    SizedBox(height: ResponsiveConstants.smallSpace),
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: ResponsiveConstants.body1,
                        shadows: [
                          Shadow(
                            offset: Offset(0, 1.h),
                            blurRadius: 2.w,
                            color: Colors.black26,
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: ResponsiveConstants.tinySpace),
                    Text(
                      AppLocalizations.of(context)!.homeDiscover,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.9),
                        fontSize: ResponsiveConstants.caption,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEssentialsSection() {
    return Column(
      children: [
        _buildEssentialLink(
          icon: Icons.tips_and_updates_outlined,
          title: AppLocalizations.of(context)!.homePracticalInfo,
          subtitle: AppLocalizations.of(context)!.homePracticalInfoSubtitle,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const PracticalInfoPage()),
          ),
        ),
        SizedBox(height: ResponsiveConstants.smallSpace),
        _buildEssentialLink(
          icon: Icons.business_center,
          title: AppLocalizations.of(context)!.homeTourOperators,
          subtitle: AppLocalizations.of(context)!.homeTourOperatorsSubtitle,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TourOperatorsPage()),
          ),
        ),
        SizedBox(height: ResponsiveConstants.smallSpace),
        _buildEssentialLink(
          icon: Icons.account_balance,
          title: AppLocalizations.of(context)!.homeEmbassies,
          subtitle: AppLocalizations.of(context)!.homeEmbassiesSubtitle,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const EmbassiesPage()),
          ),
        ),
        SizedBox(height: ResponsiveConstants.smallSpace),
        _buildEssentialLink(
          icon: Icons.info_outline,
          title: AppLocalizations.of(context)!.homeEssentialInfo,
          subtitle: AppLocalizations.of(context)!.homeEssentialInfoSubtitle,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const EssentialsPage()),
          ),
        ),
      ],
    );
  }

  Widget _buildEssentialLink({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      child: ListTile(
        leading: Icon(icon, color: const Color(0xFF3860F8), size: 32),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
