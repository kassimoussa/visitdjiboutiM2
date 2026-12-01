// Tests d'écran de base : les textes affichés suivent la langue choisie.
//
// Remplace le test « compteur » du modèle Flutter, qui échouait (l'app n'a pas
// de bouton +).

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vd_gem/core/utils/responsive.dart';
import 'package:vd_gem/generated/l10n/app_localizations.dart';
import 'package:vd_gem/presentation/widgets/error_state_widget.dart';

Widget _app(Locale locale, Widget child) => MaterialApp(
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) {
          Responsive.init(context); // comme VdGemApp au démarrage
          return Scaffold(body: child);
        },
      ),
    );

void main() {
  group('ErrorStateWidget : textes traduits', () {
    final cases = {
      const Locale('fr'): ('Erreur de chargement', 'Réessayer'),
      const Locale('en'): ('Loading error', 'Retry'),
      const Locale('ar'): ('خطأ في التحميل', null),
    };

    for (final entry in cases.entries) {
      testWidgets('erreur de chargement en ${entry.key.languageCode}', (tester) async {
        await tester.pumpWidget(
          _app(entry.key, ErrorStateWidget.loading(onRetry: () {})),
        );
        await tester.pumpAndSettle();

        expect(find.text(entry.value.$1), findsOneWidget);
        if (entry.value.$2 != null) {
          expect(find.text(entry.value.$2!), findsOneWidget);
        }
        // Aucun texte français ne doit apparaître dans une autre langue.
        if (entry.key.languageCode != 'fr') {
          expect(find.textContaining('Erreur'), findsNothing);
          expect(find.textContaining('Réessayer'), findsNothing);
        }
      });
    }

    testWidgets('en arabe, l\'écran est de droite à gauche', (tester) async {
      await tester.pumpWidget(
        _app(const Locale('ar'), ErrorStateWidget.connection()),
      );
      await tester.pumpAndSettle();

      final context = tester.element(find.byType(ErrorStateWidget));
      expect(Directionality.of(context), TextDirection.rtl);
    });

    testWidgets('le bouton réessayer appelle onRetry', (tester) async {
      var retried = 0;
      await tester.pumpWidget(
        _app(const Locale('fr'), ErrorStateWidget.loading(onRetry: () => retried++)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Réessayer'));
      expect(retried, 1);
    });

    testWidgets('un titre fourni par l\'appelant est affiché tel quel', (tester) async {
      await tester.pumpWidget(
        _app(const Locale('en'), const ErrorStateWidget(title: 'Infos pratiques indisponibles')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Infos pratiques indisponibles'), findsOneWidget);
    });
  });
}
