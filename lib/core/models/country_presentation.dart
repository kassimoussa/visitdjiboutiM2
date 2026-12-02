/// Contenu de l'écran « Présentation du pays », fourni par
/// `GET /country-presentation` (carte de l'accueil + page dédiée).
///
/// Le parsing est écrit à la main et volontairement tolérant : un chiffre clé,
/// une section ou une photo incomplets sont ignorés au lieu de faire échouer
/// tout l'écran, et un texte manquant devient une chaîne vide.
class CountryPresentation {
  final CountryCard card;
  final CountryHero hero;
  final String factsTitle;
  final List<CountryFact> facts;
  final List<CountrySection> sections;
  final CountryCredits credits;
  final String? updatedAt;

  const CountryPresentation({
    required this.card,
    required this.hero,
    required this.factsTitle,
    required this.facts,
    required this.sections,
    required this.credits,
    this.updatedAt,
  });

  /// Rien à afficher sur la page dédiée.
  bool get isEmpty => facts.isEmpty && sections.isEmpty;

  factory CountryPresentation.fromJson(Map<String, dynamic> json) {
    return CountryPresentation(
      card: CountryCard.fromJson(_map(json['card'])),
      hero: CountryHero.fromJson(_map(json['hero'])),
      factsTitle: _text(json['facts_title']) ?? '',
      facts: _maps(json['facts'])
          .map(CountryFact.fromJson)
          .whereType<CountryFact>()
          .toList(),
      sections: _maps(json['sections'])
          .map(CountrySection.fromJson)
          .whereType<CountrySection>()
          .toList(),
      credits: CountryCredits.fromJson(_map(json['credits'])),
      updatedAt: _text(json['updated_at']),
    );
  }
}

/// Photo hébergée par le back-end, avec les informations de licence à afficher.
class CountryPhoto {
  final int? id;
  final String slug;

  /// Original (jamais chargé par l'app tant qu'une variante existe).
  final String url;
  final String? thumbnailUrl;
  final String? mediumUrl;
  final String author;
  final String license;
  final String sourceUrl;

  const CountryPhoto({
    this.id,
    required this.slug,
    required this.url,
    this.thumbnailUrl,
    this.mediumUrl,
    required this.author,
    required this.license,
    required this.sourceUrl,
  });

  /// Petite vignette (~400 px) : liste des crédits.
  String get imageUrl => thumbnailUrl ?? url;

  /// Grand format (~1200 px) : carte de l'accueil, en-tête et sections.
  String get detailUrl => mediumUrl ?? url;

  static CountryPhoto? fromJson(Object? raw) {
    if (raw is! Map<String, dynamic>) return null;
    final url = _text(raw['url']);
    // Sans image, la photo n'a aucun intérêt (les crédits non plus).
    if (url == null) return null;
    return CountryPhoto(
      id: _int(raw['id']),
      slug: _text(raw['slug']) ?? '',
      url: url,
      thumbnailUrl: _text(raw['thumbnail_url']),
      mediumUrl: _text(raw['medium_url']),
      author: _text(raw['author']) ?? '',
      license: _text(raw['license']) ?? '',
      sourceUrl: _text(raw['source_url']) ?? '',
    );
  }
}

/// Carte affichée sur l'écran d'accueil.
class CountryCard {
  final String title;
  final String subtitle;
  final String teaser;
  final CountryPhoto? photo;

  const CountryCard({
    required this.title,
    required this.subtitle,
    required this.teaser,
    this.photo,
  });

  /// La carte n'est affichée que si elle a au moins un titre.
  bool get isDisplayable => title.isNotEmpty;

  factory CountryCard.fromJson(Map<String, dynamic> json) => CountryCard(
    title: _text(json['title']) ?? '',
    subtitle: _text(json['subtitle']) ?? '',
    teaser: _text(json['teaser']) ?? '',
    photo: CountryPhoto.fromJson(json['photo']),
  );
}

/// En-tête de la page dédiée.
class CountryHero {
  final String title;
  final String subtitle;
  final CountryPhoto? photo;

  const CountryHero({
    required this.title,
    required this.subtitle,
    this.photo,
  });

  factory CountryHero.fromJson(Map<String, dynamic> json) => CountryHero(
    title: _text(json['title']) ?? '',
    subtitle: _text(json['subtitle']) ?? '',
    photo: CountryPhoto.fromJson(json['photo']),
  );
}

/// Chiffre clé (grille « Djibouti en chiffres »).
class CountryFact {
  final String slug;

  /// Clé d'icône (`area`, `coast`, `borders`, `regions`, `highest`, `lowest`…).
  final String icon;
  final String label;
  final String value;

  const CountryFact({
    required this.slug,
    required this.icon,
    required this.label,
    required this.value,
  });

  static CountryFact? fromJson(Map<String, dynamic> json) {
    final label = _text(json['label']);
    final value = _text(json['value']);
    if (label == null || value == null) return null;
    return CountryFact(
      slug: _text(json['slug']) ?? '',
      icon: _text(json['icon']) ?? 'info',
      label: label,
      value: value,
    );
  }
}

/// Section de texte, avec ses photos éventuelles (0 à 2).
class CountrySection {
  final String slug;

  /// Clé d'icône (`geography`, `admin`, `relief`, `water`, `climate`, `coast`, `info`).
  final String icon;
  final String title;
  final String body;
  final List<CountryPhoto> photos;

  const CountrySection({
    required this.slug,
    required this.icon,
    required this.title,
    required this.body,
    required this.photos,
  });

  static CountrySection? fromJson(Map<String, dynamic> json) {
    final title = _text(json['title']);
    final body = _text(json['body']);
    if (title == null || body == null) return null;
    return CountrySection(
      slug: _text(json['slug']) ?? '',
      icon: _text(json['icon']) ?? 'info',
      title: title,
      body: body,
      photos: _list(json['photos'])
          .map(CountryPhoto.fromJson)
          .whereType<CountryPhoto>()
          .toList(),
    );
  }
}

/// Crédits photo : les licences CC BY / CC BY-SA imposent d'afficher l'auteur.
class CountryCredits {
  final String title;
  final String source;
  final List<CountryPhoto> items;

  const CountryCredits({
    required this.title,
    required this.source,
    required this.items,
  });

  factory CountryCredits.fromJson(Map<String, dynamic> json) => CountryCredits(
    title: _text(json['title']) ?? '',
    source: _text(json['source']) ?? '',
    items: _list(json['items'])
        .map(CountryPhoto.fromJson)
        .whereType<CountryPhoto>()
        .toList(),
  );
}

String? _text(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value;
}

int? _int(Object? value) => value is int ? value : null;

List<Object?> _list(Object? value) => value is List ? value : const [];

Map<String, dynamic> _map(Object? value) =>
    value is Map<String, dynamic> ? value : const {};

List<Map<String, dynamic>> _maps(Object? value) =>
    _list(value).whereType<Map<String, dynamic>>().toList();
