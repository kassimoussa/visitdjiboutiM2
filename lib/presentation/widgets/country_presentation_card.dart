import 'package:flutter/material.dart';
import '../../core/models/country_presentation.dart';
import '../../core/utils/responsive.dart';
import '../../generated/l10n/app_localizations.dart';
import 'cached_image_widget.dart';

/// Carte de présentation du pays affichée sur l'écran d'accueil.
///
/// Toute la carte ainsi que le bouton « Voir tout » ouvrent [onSeeAll].
/// Les textes et la photo viennent de l'API (`GET /country-presentation`).
class CountryPresentationCard extends StatelessWidget {
  final CountryCard card;
  final VoidCallback onSeeAll;

  const CountryPresentationCard({
    super.key,
    required this.card,
    required this.onSeeAll,
  });

  static const Color _primary = Color(0xFF3860F8);

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Card(
      elevation: 4,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(ResponsiveConstants.mediumRadius),
      ),
      child: InkWell(
        onTap: onSeeAll,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildImageHeader(),
            Padding(
              padding: EdgeInsets.all(ResponsiveConstants.mediumSpace),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (card.teaser.isNotEmpty) ...[
                    Text(
                      card.teaser,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: ResponsiveConstants.body2,
                        height: 1.45,
                        color: Colors.grey[800],
                      ),
                    ),
                    SizedBox(height: ResponsiveConstants.smallSpace),
                  ],
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: FilledButton.icon(
                      onPressed: onSeeAll,
                      style: FilledButton.styleFrom(
                        backgroundColor: _primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            ResponsiveConstants.largeRadius,
                          ),
                        ),
                      ),
                      iconAlignment: IconAlignment.end,
                      icon: const Icon(Icons.arrow_forward, size: 18),
                      label: Text(l10n.commonSeeAll),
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

  Widget _buildImageHeader() {
    final photo = card.photo;
    return Stack(
      children: [
        if (photo != null)
          CachedImageWidget(
            imageUrl: photo.detailUrl,
            width: double.infinity,
            height: ResponsiveConstants.largeCardImageHeight,
            errorWidget: _buildImageFallback(),
          )
        else
          _buildImageFallback(),
        // Dégradé pour la lisibilité du titre
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.65),
                ],
                stops: const [0.4, 1.0],
              ),
            ),
          ),
        ),
        PositionedDirectional(
          start: ResponsiveConstants.mediumSpace,
          end: ResponsiveConstants.mediumSpace,
          bottom: ResponsiveConstants.mediumSpace - 4,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                card.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: ResponsiveConstants.headline6,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (card.subtitle.isNotEmpty) ...[
                SizedBox(height: ResponsiveConstants.tinySpace / 2),
                Text(
                  card.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: ResponsiveConstants.body2,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Affiché si la photo est absente ou indisponible (hors ligne, erreur réseau).
  Widget _buildImageFallback() {
    return Container(
      width: double.infinity,
      height: ResponsiveConstants.largeCardImageHeight,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3860F8), Color(0xFF0072CE)],
        ),
      ),
      child: Icon(
        Icons.landscape_rounded,
        size: ResponsiveConstants.extraLargeIcon,
        color: Colors.white.withValues(alpha: 0.4),
      ),
    );
  }
}
