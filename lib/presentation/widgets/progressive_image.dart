import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/models/media.dart';

/// Grande photo d'une fiche (lieu, événement, circuit, activité).
///
/// Affiche **tout de suite** la miniature [previewUrl] (~17 Ko, déjà dans le
/// cache puisque la carte de la liste vient de l'afficher), puis la version
/// moyenne [url] (~110 Ko) en fondu dès qu'elle est téléchargée. Avant le
/// 02/12/2026, un fond uni avec une roue de chargement restait affiché pendant
/// tout le téléchargement.
class ProgressiveImage extends StatelessWidget {
  final String url;
  final String? previewUrl;

  /// Icône affichée s'il n'y a aucune image utilisable.
  final IconData fallbackIcon;

  const ProgressiveImage({
    super.key,
    required this.url,
    this.previewUrl,
    this.fallbackIcon = Icons.place,
  });

  /// Associe la version affichée dans une fiche ([Media.detailUrl]) à sa
  /// miniature ([Media.imageUrl]).
  static Map<String, String> previewsOf(Iterable<Media?> medias) => {
    for (final m in medias.whereType<Media>()) m.detailUrl: m.imageUrl,
  };

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      color: const Color(0xFFE8D5A3),
      child: Center(
        child: Icon(fallbackIcon, size: 80, color: const Color(0xFF3860F8)),
      ),
    );
    const loading = ColoredBox(
      color: Color(0xFFE8D5A3),
      child: Center(child: CircularProgressIndicator(color: Color(0xFF3860F8))),
    );

    final hasPreview =
        previewUrl != null && previewUrl!.isNotEmpty && previewUrl != url;
    final preview = hasPreview
        ? CachedNetworkImage(
            imageUrl: previewUrl!,
            fit: BoxFit.cover,
            fadeInDuration: Duration.zero,
            placeholder: (context, _) => loading,
            errorWidget: (context, _, _) => loading,
          )
        : loading;

    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      fadeInDuration: const Duration(milliseconds: 250),
      placeholder: (context, _) => preview,
      // Version moyenne indisponible : la miniature vaut mieux que rien.
      errorWidget: (context, _, _) => hasPreview
          ? CachedNetworkImage(
              imageUrl: previewUrl!,
              fit: BoxFit.cover,
              errorWidget: (context, _, _) => fallback,
            )
          : fallback,
    );
  }
}
