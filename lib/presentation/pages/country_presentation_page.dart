import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/models/country_presentation.dart';
import '../../core/services/country_presentation_service.dart';
import '../../core/services/localization_service.dart';
import '../../core/utils/responsive.dart';
import '../../generated/l10n/app_localizations.dart';
import '../widgets/cached_image_widget.dart';
import '../widgets/error_state_widget.dart';

/// Écran dédié à la présentation de la République de Djibouti.
///
/// Le contenu (textes traduits, chiffres clés, sections, photos et crédits)
/// vient de l'API (`GET /country-presentation`) et est administrable côté
/// back-end. Seul le titre de la barre d'application reste dans les traductions
/// de l'app.
class CountryPresentationPage extends StatefulWidget {
  const CountryPresentationPage({super.key, this.presentation, this.loader});

  /// Contenu déjà chargé par l'accueil : la page s'ouvre sans attente. Sinon
  /// (ou après un changement de langue) il est chargé ici.
  final CountryPresentation? presentation;

  /// Source du contenu ; [refresh] force le réseau (actualisation par glissement).
  /// Par défaut : [CountryPresentationService] (API + cache). Injectable pour
  /// les tests.
  final Future<CountryPresentation> Function({bool refresh})? loader;

  @override
  State<CountryPresentationPage> createState() =>
      _CountryPresentationPageState();
}

class _CountryPresentationPageState extends State<CountryPresentationPage> {
  static const Color _primary = Color(0xFF3860F8);

  /// Icône associée à chaque clé fournie par l'API ; une clé inconnue (ajoutée
  /// plus tard côté back-end) prend l'icône `info`.
  static const Map<String, IconData> _icons = {
    // Chiffres clés
    'area': Icons.square_foot,
    'coast': Icons.waves,
    'borders': Icons.flag_outlined,
    'regions': Icons.map_outlined,
    'highest': Icons.terrain,
    'lowest': Icons.south,
    // Sections
    'geography': Icons.public,
    'admin': Icons.location_city,
    'relief': Icons.terrain,
    'water': Icons.water,
    'climate': Icons.wb_sunny_outlined,
    'info': Icons.info_outline,
  };

  static IconData _iconFor(String key) => _icons[key] ?? Icons.info_outline;

  final LocalizationService _localizationService = LocalizationService();

  CountryPresentation? _data;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _data = widget.presentation;
    _localizationService.addListener(_onLanguageChanged);
    if (_data == null) _load();
  }

  @override
  void dispose() {
    _localizationService.removeListener(_onLanguageChanged);
    super.dispose();
  }

  void _onLanguageChanged() {
    // Laisse le temps au client API de mettre à jour son en-tête Accept-Language.
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _load(silent: true);
    });
  }

  /// Charge le contenu. Avec [silent], l'écran garde son contenu actuel pendant
  /// le chargement (actualisation par glissement, changement de langue).
  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);

    try {
      final loader = widget.loader ??
          ({bool refresh = false}) => CountryPresentationService()
              .getCountryPresentation(useCache: !refresh);
      final data = await loader(refresh: silent);
      if (!mounted) return;
      setState(() {
        _data = data;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (silent && _data != null) {
        // Actualisation échouée : on garde le contenu affiché.
        ErrorSnackBar.show(
          context,
          message: AppLocalizations.of(context)!.errorLoadingMessage,
          onRetry: () => _load(silent: true),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Responsive.init(context);
    final l10n = AppLocalizations.of(context)!;
    final data = _data;

    if (data == null) {
      return Scaffold(
        backgroundColor: Colors.grey[50],
        appBar: AppBar(
          title: Text(l10n.countryPageTitle),
          backgroundColor: _primary,
          foregroundColor: Colors.white,
          centerTitle: true,
          elevation: 0,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: _primary))
            : ErrorStateWidget.loading(onRetry: _load),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: RefreshIndicator(
        color: _primary,
        edgeOffset: 120.h,
        onRefresh: () => _load(silent: true),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            _buildSliverAppBar(context, l10n, data.hero),
            SliverPadding(
              padding: EdgeInsets.all(ResponsiveConstants.mediumSpace),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  if (data.facts.isNotEmpty) ...[
                    if (data.factsTitle.isNotEmpty) ...[
                      _buildSectionTitle(data.factsTitle),
                      SizedBox(height: ResponsiveConstants.smallSpace),
                    ],
                    _buildFactsGrid(data.facts),
                    SizedBox(height: ResponsiveConstants.largeSpace),
                  ],
                  for (final section in data.sections) ...[
                    _buildSectionCard(section),
                    SizedBox(height: ResponsiveConstants.mediumSpace),
                  ],
                  if (data.credits.items.isNotEmpty) ...[
                    SizedBox(height: ResponsiveConstants.smallSpace),
                    _buildCredits(data.credits),
                  ],
                  SizedBox(height: ResponsiveConstants.largeSpace),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // En-tête
  // ---------------------------------------------------------------------------

  Widget _buildSliverAppBar(
    BuildContext context,
    AppLocalizations l10n,
    CountryHero hero,
  ) {
    return SliverAppBar(
      pinned: true,
      expandedHeight: 280.h,
      backgroundColor: _primary,
      foregroundColor: Colors.white,
      title: Text(l10n.countryPageTitle),
      centerTitle: true,
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        background: Stack(
          fit: StackFit.expand,
          children: [
            if (hero.photo != null)
              CachedImageWidget(
                imageUrl: hero.photo!.detailUrl,
                width: double.infinity,
                errorWidget: _heroFallback(),
              )
            else
              _heroFallback(),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.25),
                    Colors.transparent,
                    Colors.black.withValues(alpha: 0.7),
                  ],
                  stops: const [0.0, 0.45, 1.0],
                ),
              ),
            ),
            PositionedDirectional(
              start: ResponsiveConstants.mediumSpace,
              end: ResponsiveConstants.mediumSpace,
              bottom: ResponsiveConstants.mediumSpace,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    hero.title,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: ResponsiveConstants.headline5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (hero.subtitle.isNotEmpty) ...[
                    SizedBox(height: ResponsiveConstants.tinySpace),
                    Text(
                      hero.subtitle,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: ResponsiveConstants.body1,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _heroFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3860F8), Color(0xFF0072CE)],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Chiffres clés
  // ---------------------------------------------------------------------------

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: ResponsiveConstants.subtitle1,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildFactsGrid(List<CountryFact> facts) {
    final gap = ResponsiveConstants.smallSpace + 4;
    final rows = <Widget>[];
    for (var i = 0; i < facts.length; i += 2) {
      final second = i + 1 < facts.length ? facts[i + 1] : null;
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _buildFactTile(facts[i])),
              SizedBox(width: gap),
              Expanded(
                child: second != null ? _buildFactTile(second) : const SizedBox(),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < facts.length) rows.add(SizedBox(height: gap));
    }
    return Column(children: rows);
  }

  Widget _buildFactTile(CountryFact fact) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ResponsiveConstants.mediumRadius),
      ),
      child: Padding(
        padding: EdgeInsets.all(ResponsiveConstants.mediumSpace - 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              _iconFor(fact.icon),
              color: _primary,
              size: ResponsiveConstants.mediumIcon,
            ),
            SizedBox(height: ResponsiveConstants.smallSpace),
            Text(
              fact.value,
              style: TextStyle(
                fontSize: ResponsiveConstants.subtitle1,
                fontWeight: FontWeight.bold,
                color: const Color(0xFF1D2233),
              ),
            ),
            SizedBox(height: ResponsiveConstants.tinySpace / 2),
            Text(
              fact.label,
              style: TextStyle(
                fontSize: ResponsiveConstants.caption,
                color: Colors.grey[600],
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Sections de texte
  // ---------------------------------------------------------------------------

  Widget _buildSectionCard(CountrySection section) {
    return Card(
      elevation: 2,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ResponsiveConstants.mediumRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (section.photos.isNotEmpty) _buildPhotos(section.photos),
          Padding(
            padding: EdgeInsets.all(ResponsiveConstants.mediumSpace),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(ResponsiveConstants.smallSpace),
                      decoration: BoxDecoration(
                        color: _primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(
                          ResponsiveConstants.smallRadius,
                        ),
                      ),
                      child: Icon(
                        _iconFor(section.icon),
                        color: _primary,
                        size: ResponsiveConstants.mediumIcon,
                      ),
                    ),
                    SizedBox(width: ResponsiveConstants.smallSpace + 4),
                    Expanded(
                      child: Text(
                        section.title,
                        style: TextStyle(
                          fontSize: ResponsiveConstants.subtitle2,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: ResponsiveConstants.smallSpace + 4),
                Text(
                  section.body,
                  style: TextStyle(
                    fontSize: ResponsiveConstants.body2,
                    height: 1.55,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotos(List<CountryPhoto> photos) {
    if (photos.length == 1) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: _buildPhoto(photos.first),
      );
    }
    return Row(
      children: [
        for (var i = 0; i < photos.length; i++) ...[
          if (i > 0) const SizedBox(width: 2),
          Expanded(
            child: AspectRatio(aspectRatio: 4 / 3, child: _buildPhoto(photos[i])),
          ),
        ],
      ],
    );
  }

  Widget _buildPhoto(CountryPhoto photo) {
    return CachedImageWidget(
      imageUrl: photo.detailUrl,
      width: double.infinity,
      height: double.infinity,
      errorWidget: Container(
        color: _primary.withValues(alpha: 0.08),
        child: Icon(
          Icons.image_not_supported_outlined,
          color: _primary.withValues(alpha: 0.4),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Crédits photos (licences CC BY / CC BY-SA)
  // ---------------------------------------------------------------------------

  Widget _buildCredits(CountryCredits credits) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (credits.title.isNotEmpty)
          Text(
            credits.title,
            style: TextStyle(
              fontSize: ResponsiveConstants.body2,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
        if (credits.source.isNotEmpty)
          Text(
            credits.source,
            style: TextStyle(
              fontSize: ResponsiveConstants.caption,
              color: Colors.grey[600],
            ),
          ),
        SizedBox(height: ResponsiveConstants.smallSpace),
        for (final photo in credits.items)
          InkWell(
            onTap: photo.sourceUrl.isEmpty
                ? null
                : () => launchUrl(
                    Uri.parse(photo.sourceUrl),
                    mode: LaunchMode.externalApplication,
                  ),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: ResponsiveConstants.tinySpace),
              child: Row(
                children: [
                  CachedImageWidget(
                    imageUrl: photo.imageUrl,
                    width: 40.w,
                    height: 40.w,
                    borderRadius: BorderRadius.circular(ResponsiveConstants.smallRadius / 2),
                  ),
                  SizedBox(width: ResponsiveConstants.smallSpace + 4),
                  Expanded(
                    child: Text(
                      '${photo.author} · ${photo.license}',
                      style: TextStyle(
                        fontSize: ResponsiveConstants.caption,
                        color: Colors.grey[700],
                      ),
                    ),
                  ),
                  if (photo.sourceUrl.isNotEmpty)
                    Icon(Icons.open_in_new, size: 14, color: Colors.grey[500]),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
