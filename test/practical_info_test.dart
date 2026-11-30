import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vd_gem/core/models/api_response.dart';
import 'package:vd_gem/core/models/practical_info.dart';
import 'package:vd_gem/generated/l10n/app_localizations.dart';
import 'package:vd_gem/presentation/pages/practical_info_page.dart';
import 'package:vd_gem/presentation/widgets/error_state_widget.dart';

/// Réponse réelle de `GET /api/practical-info` (langue : fr).
Map<String, dynamic> _fixtureJson() {
  final raw = File('test/fixtures/practical_info_fr.json').readAsStringSync();
  final root = jsonDecode(raw) as Map<String, dynamic>;
  return (root['data'] as Map<String, dynamic>)['practical_info']
      as Map<String, dynamic>;
}

PracticalInfo _fixtureInfo() => PracticalInfo.fromJson(_fixtureJson());

void main() {
  group('PracticalInfo.fromJson', () {
    test('parse la vraie réponse de l\'API', () {
      final info = _fixtureInfo();

      expect(info.intro, isNotEmpty);
      expect(info.disclaimer, isNotEmpty);
      expect(info.emergencyNumbers, hasLength(6));
      expect(info.sections, hasLength(6));
      expect(
        info.sections.fold<int>(0, (n, s) => n + s.blocks.length),
        22,
      );
      expect(info.sections.map((s) => s.slug).first, 'visa');
      expect(info.updatedAt, isNotNull);
    });

    test('numéros d\'urgence : tel et emphasize conservés', () {
      final numbers = _fixtureInfo().emergencyNumbers;
      final police = numbers.first;

      expect(police.number, '17');
      expect(police.tel, '17');
      expect(police.emphasize, isTrue);
      // Numéro non appelable : tel == null
      expect(numbers.where((n) => n.tel == null), isNotEmpty);
    });

    test('les 4 types de blocs sont reconnus', () {
      final blocks = _fixtureInfo().sections.expand((s) => s.blocks).toList();

      expect(blocks.whereType<PracticalParagraph>(), isNotEmpty);
      expect(blocks.whereType<PracticalBullets>(), isNotEmpty);
      expect(blocks.whereType<PracticalContacts>(), isNotEmpty);
      expect(blocks.whereType<PracticalLink>(), isNotEmpty);
    });

    test('conserve les sauts de paragraphe et les espaces insécables', () {
      final info = _fixtureInfo();
      final climate = info.sections
          .firstWhere((s) => s.slug == 'climate')
          .blocks
          .whereType<PracticalParagraph>()
          .first;

      expect(climate.text, contains('\n\n'));

      final allText = jsonEncode(_fixtureJson());
      expect(allText, contains(r' ')); // espace insécable présent
    });

    test('ignore les blocs inconnus ou incomplets sans échouer', () {
      final info = PracticalInfo.fromJson({
        'intro': 'Intro',
        'disclaimer': '',
        'emergency_numbers': [
          {'label': 'Police', 'number': '17', 'tel': '17', 'emphasize': true},
          {'label': null, 'number': '18'}, // sans libellé → ignoré
          'pas un objet', // ignoré
        ],
        'sections': [
          {
            'id': 1,
            'slug': 'ok',
            'icon': 'inconnue',
            'title': 'Section',
            'blocks': [
              {'type': 'paragraph', 'text': 'Bonjour'},
              {'type': 'video', 'url': 'x'}, // type futur → ignoré
              {'type': 'bullets', 'items': []}, // vide → ignoré
              {'type': 'link', 'label': 'Lien'}, // sans url → ignoré
            ],
          },
          {
            'slug': 'vide',
            'title': 'Section sans bloc valide',
            'blocks': [
              {'type': 'video'},
            ],
          }, // supprimée
          {'slug': 'sans-titre', 'blocks': []}, // supprimée
        ],
      });

      expect(info.emergencyNumbers, hasLength(1));
      expect(info.sections, hasLength(1));
      expect(info.sections.single.blocks, hasLength(1));
      expect(info.sections.single.icon, 'inconnue'); // l'écran gère le repli
    });

    test('contenu vide : pas d\'exception', () {
      final info = PracticalInfo.fromJson({});
      expect(info.isEmpty, isTrue);
      expect(info.intro, '');
    });
  });

  group('PracticalInfoPage', () {
    Future<void> pumpPage(
      WidgetTester tester,
      Future<ApiResponse<PracticalInfo>> Function() loader,
    ) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('fr'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: PracticalInfoPage(loader: loader),
        ),
      );
    }

    testWidgets('affiche un indicateur puis le contenu', (tester) async {
      final completer = Completer<ApiResponse<PracticalInfo>>();
      await pumpPage(tester, () => completer.future);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(ApiResponse(success: true, data: _fixtureInfo()));
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Numéros utiles'), findsOneWidget);
      expect(find.text('Police secours'), findsOneWidget);
      expect(find.text('Visa et formalités d’entrée'), findsOneWidget);
      // Les 3 numéros d'urgence appelables (17, 18, 13) ont un bouton d'appel.
      expect(find.byIcon(Icons.call), findsNWidgets(3));
    });

    testWidgets('échec sans données : écran d\'erreur puis nouvelle tentative',
        (tester) async {
      var calls = 0;
      await pumpPage(tester, () async {
        calls++;
        if (calls == 1) {
          return const ApiResponse<PracticalInfo>(
            success: false,
            message: 'Erreur réseau',
          );
        }
        return ApiResponse(success: true, data: _fixtureInfo());
      });
      await tester.pumpAndSettle();

      expect(find.byType(ErrorStateWidget), findsOneWidget);
      expect(find.text('Infos pratiques indisponibles'), findsOneWidget);
      expect(find.text('Police secours'), findsNothing);

      await tester.tap(find.text('Réessayer'));
      await tester.pumpAndSettle();

      expect(calls, 2);
      expect(find.byType(ErrorStateWidget), findsNothing);
      expect(find.text('Police secours'), findsOneWidget);
    });

    testWidgets('première section dépliée, les autres repliées',
        (tester) async {
      await pumpPage(
        tester,
        () async => ApiResponse(success: true, data: _fixtureInfo()),
      );
      await tester.pumpAndSettle();

      // Section « Visa » (première) dépliée : son contenu est visible.
      expect(find.text('Portail officiel e-visa'), findsOneWidget);

      // Section « Santé » : repliée tant qu'on ne la déplie pas.
      await tester.scrollUntilVisible(
        find.text('Santé'),
        400,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Hôpital Peltier'), findsNothing);

      await tester.ensureVisible(find.text('Santé'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Santé'));
      await tester.pumpAndSettle();
      expect(find.text('Hôpital Peltier'), findsOneWidget);
    });
  });
}
