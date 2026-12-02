import 'package:json_annotation/json_annotation.dart';

part 'media.g.dart';

@JsonSerializable()
class Media {
  final int id;
  final String url;
  final String? alt;
  final String? title;
  final String? description;
  final int? order;
  @JsonKey(name: 'thumbnail_url')
  final String? thumbnailUrl;

  /// Version ~1 200 px (WebP) générée par le backend depuis le 02/12/2026.
  @JsonKey(name: 'medium_url')
  final String? mediumUrl;
  @JsonKey(name: 'alt_text')
  final String? altText;
  @JsonKey(name: 'mime_type')
  final String? mimeType;
  final int? size;
  final String? type;

  const Media({
    required this.id,
    required this.url,
    this.alt,
    this.title,
    this.description,
    this.order,
    this.thumbnailUrl,
    this.mediumUrl,
    this.altText,
    this.mimeType,
    this.size,
    this.type,
  });

  factory Media.fromJson(Map<String, dynamic> json) => _$MediaFromJson(json);

  Map<String, dynamic> toJson() => _$MediaToJson(this);

  String get displayAlt => altText ?? alt ?? title ?? 'Image';
  /// Miniature (~400 px, ~17 Ko) pour les listes et les petites vignettes.
  String get imageUrl => _nonEmpty(thumbnailUrl) ?? url;

  /// Version moyenne (~1 200 px, ~110 Ko) pour les grandes photos des fiches
  /// et la galerie. L'original ([url], ~300 Ko) n'est plus téléchargé.
  String get detailUrl => _nonEmpty(mediumUrl) ?? url;

  static String? _nonEmpty(String? s) => (s == null || s.isEmpty) ? null : s;
}