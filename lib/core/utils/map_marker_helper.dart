import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

/// Couleurs, icônes et images des marqueurs de carte, par catégorie de POI.
class MapMarkerHelper {
  /// Couleurs par catégorie de POI
  static const Map<String, Color> categoryColors = {
    // Nature et paysages
    'beach': Color(0xFF00BCD4), // Cyan
    'mountain': Color(0xFF795548), // Marron
    'lake': Color(0xFF2196F3), // Bleu
    'park': Color(0xFF4CAF50), // Vert
    'natural': Color(0xFF8BC34A), // Vert clair

    // Culture et histoire
    'museum': Color(0xFF9C27B0), // Violet
    'monument': Color(0xFF673AB7), // Violet foncé
    'cultural': Color(0xFFE91E63), // Rose
    'historical': Color(0xFF3F51B5), // Indigo

    // Restauration et loisirs
    'restaurant': Color(0xFFFF5722), // Rouge-orange
    'hotel': Color(0xFFFF9800), // Orange
    'cafe': Color(0xFFFFEB3B), // Jaune
    'shopping': Color(0xFFFFC107), // Ambre

    // Activités
    'diving': Color(0xFF00BCD4), // Cyan
    'activity': Color(0xFF009688), // Teal
    'adventure': Color(0xFF607D8B), // Bleu-gris

    // Défaut
    'default': Color(0xFF3860F8), // Bleu principal
  };

  /// Icônes par catégorie
  static const Map<String, IconData> categoryIcons = {
    // Nature et paysages
    'beach': Icons.beach_access,
    'mountain': Icons.terrain,
    'lake': Icons.water,
    'park': Icons.park,
    'natural': Icons.nature,

    // Culture et histoire
    'museum': Icons.museum,
    'monument': Icons.account_balance,
    'cultural': Icons.theater_comedy,
    'historical': Icons.castle,

    // Restauration et loisirs
    'restaurant': Icons.restaurant,
    'hotel': Icons.hotel,
    'cafe': Icons.local_cafe,
    'shopping': Icons.shopping_bag,

    // Activités
    'diving': Icons.scuba_diving,
    'activity': Icons.sports_tennis,
    'adventure': Icons.hiking,

    // Défaut
    'default': Icons.place,
  };

  /// Détermine la catégorie à partir du nom de catégorie du POI
  static String categoryKeyFor(String category) {
    final categoryLower = category.toLowerCase();

    // Nature
    if (categoryLower.contains('plage') || categoryLower.contains('beach')) return 'beach';
    if (categoryLower.contains('montagne') || categoryLower.contains('mountain')) return 'mountain';
    if (categoryLower.contains('lac') || categoryLower.contains('lake')) return 'lake';
    if (categoryLower.contains('parc') || categoryLower.contains('park')) return 'park';
    if (categoryLower.contains('naturel') || categoryLower.contains('natural')) return 'natural';

    // Culture
    if (categoryLower.contains('musée') || categoryLower.contains('museum')) return 'museum';
    if (categoryLower.contains('monument')) return 'monument';
    if (categoryLower.contains('culturel') || categoryLower.contains('cultural')) return 'cultural';
    if (categoryLower.contains('historique') || categoryLower.contains('historical')) return 'historical';

    // Restauration
    if (categoryLower.contains('restaurant')) return 'restaurant';
    if (categoryLower.contains('hôtel') || categoryLower.contains('hotel')) return 'hotel';
    if (categoryLower.contains('café') || categoryLower.contains('cafe')) return 'cafe';
    if (categoryLower.contains('shopping') || categoryLower.contains('magasin')) return 'shopping';

    // Activités
    if (categoryLower.contains('plongée') || categoryLower.contains('diving')) return 'diving';
    if (categoryLower.contains('activité') || categoryLower.contains('activity')) return 'activity';
    if (categoryLower.contains('aventure') || categoryLower.contains('adventure')) return 'adventure';

    return 'default';
  }

  /// Obtient la couleur d'une catégorie
  static Color getCategoryColor(String category) {
    final categoryKey = categoryKeyFor(category);
    return categoryColors[categoryKey] ?? categoryColors['default']!;
  }

  /// Obtient l'icône d'une catégorie
  static IconData getCategoryIcon(String category) {
    final categoryKey = categoryKeyFor(category);
    return categoryIcons[categoryKey] ?? categoryIcons['default']!;
  }

  /// Nom de l'image MapLibre associée à une clé de catégorie.
  static String imageNameFor(String categoryKey) => 'marker_$categoryKey';

  /// Dessine le marqueur d'une catégorie (cercle coloré + icône blanche)
  /// en PNG, pour l'enregistrer dans le style MapLibre via `addImage`.
  /// [logicalSize] en points ; l'image est rendue à [pixelRatio]x.
  static Future<Uint8List> renderMarkerPng(
    String categoryKey, {
    double logicalSize = 40,
    double pixelRatio = 3,
  }) async {
    final color = categoryColors[categoryKey] ?? categoryColors['default']!;
    final iconData = categoryIcons[categoryKey] ?? categoryIcons['default']!;
    final size = logicalSize * pixelRatio;
    final radius = size / 2;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    // Ombre légère
    canvas.drawCircle(
      Offset(radius, radius + size * 0.03),
      radius * 0.92,
      Paint()
        ..color = Colors.black26
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * 0.03),
    );
    // Fond coloré
    canvas.drawCircle(Offset(radius, radius), radius * 0.9, Paint()..color = color);
    // Contour blanc
    canvas.drawCircle(
      Offset(radius, radius),
      radius * 0.9,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.06,
    );
    // Icône
    final textPainter = TextPainter(textDirection: TextDirection.ltr)
      ..text = TextSpan(
        text: String.fromCharCode(iconData.codePoint),
        style: TextStyle(
          fontSize: size * 0.48,
          fontFamily: iconData.fontFamily,
          package: iconData.fontPackage,
          color: Colors.white,
        ),
      )
      ..layout();
    textPainter.paint(
      canvas,
      Offset(radius - textPainter.width / 2, radius - textPainter.height / 2),
    );

    final image = await recorder.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    return bytes!.buffer.asUint8List();
  }
}
