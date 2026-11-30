/// Contenu de l'écran « Infos pratiques », fourni par `GET /practical-info`.
///
/// Les blocs d'une section sont polymorphes (champ `type`), c'est pourquoi le
/// parsing est écrit à la main plutôt que généré par json_serializable. Il est
/// volontairement tolérant : un bloc inconnu (type ajouté plus tard côté
/// back-end) ou incomplet est ignoré au lieu de faire échouer tout l'écran.
class PracticalInfo {
  final String intro;
  final String disclaimer;
  final List<PracticalEmergencyNumber> emergencyNumbers;
  final List<PracticalSection> sections;
  final String? updatedAt;

  const PracticalInfo({
    required this.intro,
    required this.disclaimer,
    required this.emergencyNumbers,
    required this.sections,
    this.updatedAt,
  });

  bool get isEmpty => emergencyNumbers.isEmpty && sections.isEmpty;

  factory PracticalInfo.fromJson(Map<String, dynamic> json) {
    return PracticalInfo(
      intro: _text(json['intro']) ?? '',
      disclaimer: _text(json['disclaimer']) ?? '',
      emergencyNumbers: _maps(json['emergency_numbers'])
          .map(PracticalEmergencyNumber.fromJson)
          .whereType<PracticalEmergencyNumber>()
          .toList(),
      sections: _maps(json['sections'])
          .map(PracticalSection.fromJson)
          .whereType<PracticalSection>()
          .toList(),
      updatedAt: _text(json['updated_at']),
    );
  }
}

class PracticalEmergencyNumber {
  final int? id;
  final String label;

  /// Texte affiché (ex. « 17 »).
  final String number;

  /// Valeur composable pour `tel:`. `null` = numéro non appelable.
  final String? tel;
  final bool emphasize;

  const PracticalEmergencyNumber({
    this.id,
    required this.label,
    required this.number,
    this.tel,
    this.emphasize = false,
  });

  static PracticalEmergencyNumber? fromJson(Map<String, dynamic> json) {
    final label = _text(json['label']);
    final number = _text(json['number']);
    if (label == null || number == null) return null;
    return PracticalEmergencyNumber(
      id: _int(json['id']),
      label: label,
      number: number,
      tel: _text(json['tel']),
      emphasize: json['emphasize'] == true,
    );
  }
}

class PracticalSection {
  final int? id;
  final String slug;

  /// Clé sémantique de l'icône (`visa`, `money`, `on_site`, `climate`,
  /// `health`, `transport`, `info`…), convertie en icône par l'écran.
  final String icon;
  final String title;
  final List<PracticalBlock> blocks;

  const PracticalSection({
    this.id,
    required this.slug,
    required this.icon,
    required this.title,
    required this.blocks,
  });

  static PracticalSection? fromJson(Map<String, dynamic> json) {
    final title = _text(json['title']);
    if (title == null) return null;
    final blocks = _maps(json['blocks'])
        .map(PracticalBlock.fromJson)
        .whereType<PracticalBlock>()
        .toList();
    if (blocks.isEmpty) return null;
    return PracticalSection(
      id: _int(json['id']),
      slug: _text(json['slug']) ?? '',
      icon: _text(json['icon']) ?? 'info',
      title: title,
      blocks: blocks,
    );
  }
}

/// Bloc de contenu d'une section.
sealed class PracticalBlock {
  const PracticalBlock();

  /// Retourne `null` pour un type inconnu ou un bloc sans contenu exploitable.
  static PracticalBlock? fromJson(Map<String, dynamic> json) {
    switch (json['type']) {
      case 'paragraph':
        final text = _text(json['text']);
        if (text == null) return null;
        return PracticalParagraph(
          title: _text(json['title']),
          text: text,
          muted: json['muted'] == true,
        );
      case 'bullets':
        final items = _list(json['items'])
            .map(_text)
            .whereType<String>()
            .toList();
        if (items.isEmpty) return null;
        return PracticalBullets(
          title: _text(json['title']),
          intro: _text(json['intro']),
          items: items,
          note: _text(json['note']),
        );
      case 'contacts':
        final rows = _maps(json['rows'])
            .map(PracticalContactRow.fromJson)
            .whereType<PracticalContactRow>()
            .toList();
        if (rows.isEmpty) return null;
        return PracticalContacts(
          title: _text(json['title']),
          address: _text(json['address']),
          rows: rows,
        );
      case 'link':
        final label = _text(json['label']);
        final url = _text(json['url']);
        if (label == null || url == null) return null;
        return PracticalLink(label: label, url: url);
      default:
        return null;
    }
  }
}

class PracticalParagraph extends PracticalBlock {
  final String? title;
  final String text;
  final bool muted;
  const PracticalParagraph({this.title, required this.text, this.muted = false});
}

class PracticalBullets extends PracticalBlock {
  final String? title;
  final String? intro;
  final List<String> items;
  final String? note;
  const PracticalBullets({this.title, this.intro, required this.items, this.note});
}

class PracticalContacts extends PracticalBlock {
  final String? title;
  final String? address;
  final List<PracticalContactRow> rows;
  const PracticalContacts({this.title, this.address, required this.rows});
}

class PracticalContactRow {
  final String label;
  final String number;

  /// Valeur composable pour `tel:`. `null` = numéro non appelable.
  final String? tel;
  final bool emphasize;

  const PracticalContactRow({
    required this.label,
    required this.number,
    this.tel,
    this.emphasize = false,
  });

  static PracticalContactRow? fromJson(Map<String, dynamic> json) {
    final label = _text(json['label']);
    final number = _text(json['number']);
    if (label == null || number == null) return null;
    return PracticalContactRow(
      label: label,
      number: number,
      tel: _text(json['tel']),
      emphasize: json['emphasize'] == true,
    );
  }
}

class PracticalLink extends PracticalBlock {
  final String label;
  final String url;
  const PracticalLink({required this.label, required this.url});
}

// -----------------------------------------------------------------------------
// Helpers de parsing tolérant
// -----------------------------------------------------------------------------

/// Chaîne non vide ou `null`. Le texte n'est volontairement pas « trimé » :
/// les espaces insécables et les `\n\n` du contenu doivent être conservés.
String? _text(Object? value) {
  if (value is! String || value.trim().isEmpty) return null;
  return value;
}

int? _int(Object? value) => value is int ? value : null;

List<Object?> _list(Object? value) => value is List ? value : const [];

List<Map<String, dynamic>> _maps(Object? value) =>
    _list(value).whereType<Map<String, dynamic>>().toList();
