import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/country_photos.dart';
import '../../core/utils/responsive.dart';
import '../../generated/l10n/app_localizations.dart';
import '../widgets/cached_image_widget.dart';

/// Écran dédié à la présentation de la République de Djibouti.
class CountryPresentationPage extends StatelessWidget {
  const CountryPresentationPage({super.key});

  static const Color _primary = Color(0xFF3860F8);

  @override
  Widget build(BuildContext context) {
    Responsive.init(context);
    final l10n = AppLocalizations.of(context)!;

    final facts = <_Fact>[
      _Fact(Icons.square_foot, l10n.countryFactAreaLabel, l10n.countryFactAreaValue),
      _Fact(Icons.waves, l10n.countryFactCoastLabel, l10n.countryFactCoastValue),
      _Fact(Icons.flag_outlined, l10n.countryFactBordersLabel, l10n.countryFactBordersValue),
      _Fact(Icons.map_outlined, l10n.countryFactRegionsLabel, l10n.countryFactRegionsValue),
      _Fact(Icons.terrain, l10n.countryFactHighestLabel, l10n.countryFactHighestValue),
      _Fact(Icons.south, l10n.countryFactLowestLabel, l10n.countryFactLowestValue),
    ];

    final sections = <_Section>[
      _Section(
        icon: Icons.public,
        title: l10n.countrySectionGeographyTitle,
        body: l10n.countrySectionGeographyBody,
      ),
      _Section(
        icon: Icons.location_city,
        title: l10n.countrySectionAdminTitle,
        body: l10n.countrySectionAdminBody,
      ),
      _Section(
        icon: Icons.terrain,
        title: l10n.countrySectionReliefTitle,
        body: l10n.countrySectionReliefBody,
        photos: const [CountryPhotos.relief],
      ),
      _Section(
        icon: Icons.water,
        title: l10n.countrySectionWaterTitle,
        body: l10n.countrySectionWaterBody,
        photos: const [CountryPhotos.lakeAssal, CountryPhotos.lakeAbbe],
      ),
      _Section(
        icon: Icons.wb_sunny_outlined,
        title: l10n.countrySectionClimateTitle,
        body: l10n.countrySectionClimateBody,
        photos: const [CountryPhotos.desert],
      ),
      _Section(
        icon: Icons.waves,
        title: l10n.countrySectionCoastTitle,
        body: l10n.countrySectionCoastBody,
        photos: const [CountryPhotos.maskali, CountryPhotos.moucha],
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(context, l10n),
          SliverPadding(
            padding: EdgeInsets.all(ResponsiveConstants.mediumSpace),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _buildSectionTitle(l10n.countryFactsTitle),
                SizedBox(height: ResponsiveConstants.smallSpace),
                _buildFactsGrid(facts),
                SizedBox(height: ResponsiveConstants.largeSpace),
                for (final section in sections) ...[
                  _buildSectionCard(section),
                  SizedBox(height: ResponsiveConstants.mediumSpace),
                ],
                SizedBox(height: ResponsiveConstants.smallSpace),
                _buildCredits(l10n),
                SizedBox(height: ResponsiveConstants.largeSpace),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // En-tête
  // ---------------------------------------------------------------------------

  Widget _buildSliverAppBar(BuildContext context, AppLocalizations l10n) {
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
            CachedImageWidget(
              imageUrl: CountryPhotos.hero.url,
              width: double.infinity,
              errorWidget: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF3860F8), Color(0xFF0072CE)],
                  ),
                ),
              ),
            ),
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
                    l10n.countryHeroTitle,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: ResponsiveConstants.headline5,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: ResponsiveConstants.tinySpace),
                  Text(
                    l10n.countryHeroSubtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: ResponsiveConstants.body1,
                    ),
                  ),
                ],
              ),
            ),
          ],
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

  Widget _buildFactsGrid(List<_Fact> facts) {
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

  Widget _buildFactTile(_Fact fact) {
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
            Icon(fact.icon, color: _primary, size: ResponsiveConstants.mediumIcon),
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

  Widget _buildSectionCard(_Section section) {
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
                        section.icon,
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
      imageUrl: photo.url,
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

  Widget _buildCredits(AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.countryPhotoCreditsTitle,
          style: TextStyle(
            fontSize: ResponsiveConstants.body2,
            fontWeight: FontWeight.bold,
            color: Colors.grey[700],
          ),
        ),
        Text(
          l10n.countryPhotoCreditsSource,
          style: TextStyle(
            fontSize: ResponsiveConstants.caption,
            color: Colors.grey[600],
          ),
        ),
        SizedBox(height: ResponsiveConstants.smallSpace),
        for (final photo in CountryPhotos.all)
          InkWell(
            onTap: () => launchUrl(
              Uri.parse(photo.sourceUrl),
              mode: LaunchMode.externalApplication,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: ResponsiveConstants.tinySpace),
              child: Row(
                children: [
                  CachedImageWidget(
                    imageUrl: photo.url,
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
                  Icon(Icons.open_in_new, size: 14, color: Colors.grey[500]),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _Fact {
  final IconData icon;
  final String label;
  final String value;
  const _Fact(this.icon, this.label, this.value);
}

class _Section {
  final IconData icon;
  final String title;
  final String body;
  final List<CountryPhoto> photos;
  const _Section({
    required this.icon,
    required this.title,
    required this.body,
    this.photos = const [],
  });
}
