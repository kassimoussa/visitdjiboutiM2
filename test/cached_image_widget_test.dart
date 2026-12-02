import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vd_gem/core/utils/responsive.dart';
import 'package:vd_gem/presentation/widgets/cached_image_widget.dart';

/// Affiche [child] dans une boîte de [size] x [size] px, comme une vignette.
Future<void> _pumpBox(WidgetTester tester, double size, Widget child) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) {
          // Les extensions .h / .sp lisent la taille d'écran initialisée par l'app
          Responsive.init(context);
          return Scaffold(
            body: Center(
              child: SizedBox(width: size, height: size, child: child),
            ),
          );
        },
      ),
    ),
  );
  // Le spinner tourne sans fin : pas de pumpAndSettle.
  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  group('CachedImageWidget dans une petite vignette', () {
    // Régression : « RenderFlex overflowed by 31 pixels on the bottom » avec
    // le spinner + « Chargement... » dans une vignette de 45 px.
    for (final size in [32.0, 45.0, 60.0, 80.0]) {
      testWidgets('placeholder ${size.toInt()} px : pas de dépassement', (tester) async {
        final widget = CachedImageWidget(
          imageUrl: 'https://example.com/a.jpg',
          width: size,
          height: size,
        );
        await _pumpBox(tester, size, widget.buildPlaceholderForTest());

        expect(tester.takeException(), isNull);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        // Pas de place pour un texte : seul le spinner s'affiche
        expect(find.byType(Text), findsNothing);
      });

      testWidgets('image indisponible ${size.toInt()} px : pas de dépassement', (tester) async {
        // URL vide : le widget affiche directement son état « indisponible »
        final widget = CachedImageWidget(imageUrl: '', width: size, height: size);
        await _pumpBox(tester, size, widget);

        expect(tester.takeException(), isNull);
        expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
        expect(find.byType(Text), findsNothing);
      });
    }
  });

  group('CachedImageWidget en grand format', () {
    testWidgets('le placeholder garde son texte « Chargement »', (tester) async {
      const widget = CachedImageWidget(
        imageUrl: 'https://example.com/a.jpg',
        width: 200,
        height: 200,
      );
      await _pumpBox(tester, 200, widget.buildPlaceholderForTest());

      expect(tester.takeException(), isNull);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byType(Text), findsOneWidget);
    });

    testWidgets('l\'état indisponible garde son texte', (tester) async {
      const widget = CachedImageWidget(imageUrl: '', width: 200, height: 200);
      await _pumpBox(tester, 200, widget);

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
      expect(find.byType(Text), findsOneWidget);
    });
  });
}
