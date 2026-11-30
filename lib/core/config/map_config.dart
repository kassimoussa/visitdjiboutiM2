import 'package:maplibre_gl/maplibre_gl.dart' show LatLng, MapLibreStyles;

/// Configuration des cartes MapLibre + tuiles vectorielles OpenFreeMap.
///
/// OpenFreeMap (https://openfreemap.org) : gratuit, sans clé API, usage en
/// production autorisé. Les crédits (OpenFreeMap, OpenMapTiles,
/// OpenStreetMap) sont fournis par le style et affichés via le bouton
/// d'attribution natif de MapLibre — ne pas le désactiver.
class MapConfig {
  MapConfig._();

  /// Style vectoriel OpenFreeMap (autres styles : bright, positron).
  static const String styleUrl = MapLibreStyles.openfreemapLiberty;

  /// Police disponible dans les glyphes du style OpenFreeMap.
  static const List<String> labelFont = ['Noto Sans Bold'];

  /// Centre par défaut : Djibouti.
  static const LatLng djiboutiCenter = LatLng(11.6000, 42.8500);
  static const double defaultZoom = 7.0;
  static const double detailZoom = 13.0;
  static const double minZoom = 4.0;
  static const double maxZoom = 18.0;

  /// Au-delà de ce zoom, les marqueurs ne sont plus regroupés.
  static const double clusterMaxZoom = 16.0;
  static const double clusterRadius = 50.0;
}
