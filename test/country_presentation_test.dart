import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vd_gem/core/api/api_client.dart';
import 'package:vd_gem/core/models/country_presentation.dart';
import 'package:vd_gem/core/services/connectivity_service.dart';
import 'package:vd_gem/core/services/country_presentation_service.dart';
import 'package:vd_gem/core/services/localization_service.dart';
import 'package:vd_gem/core/utils/responsive.dart';
import 'package:vd_gem/generated/l10n/app_localizations.dart';
import 'package:vd_gem/presentation/pages/country_presentation_page.dart';
import 'package:vd_gem/presentation/widgets/country_presentation_card.dart';
import 'package:vd_gem/presentation/widgets/error_state_widget.dart';

/// Réponse réelle de `GET /api/country-presentation` (langue : fr).
Map<String, dynamic> _fixtureRoot() =>
    jsonDecode(File('test/fixtures/country_presentation_fr.json').readAsStringSync())
        as Map<String, dynamic>;

Map<String, dynamic> _fixtureJson() =>
    (_fixtureRoot()['data'] as Map<String, dynamic>)['country_presentation']
        as Map<String, dynamic>;

CountryPresentation _fixture() => CountryPresentation.fromJson(_fixtureJson());

/// Même contenu sans aucune photo : les tests d'écran n'ont alors pas besoin
/// de réseau ni de cache d'images.
CountryPresentation _withoutPhotos() {
  final json = _fixtureJson();
  (json['card'] as Map<String, dynamic>).remove('photo');
  (json['hero'] as Map<String, dynamic>).remove('photo');
  for (final section in json['sections'] as List) {
    (section as Map<String, dynamic>)['photos'] = [];
  }
  (json['credits'] as Map<String, dynamic>)['items'] = [];
  return CountryPresentation.fromJson(json);
}

class _FakeNetwork implements HttpClientAdapter {
  bool failing = false;
  int? statusOverride;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    if (failing) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'Pas de connexion',
      );
    }
    final headers = {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    };
    if (statusOverride != null) {
      return ResponseBody.fromString(
        jsonEncode({'success': false, 'message': 'Réponse $statusOverride'}),
        statusOverride!,
        headers: headers,
      );
    }
    return ResponseBody.fromString(jsonEncode(_fixtureRoot()), 200, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

Widget _app(Widget child) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('fr'),
  home: Builder(
    builder: (context) {
      // Les tailles adaptatives lisent l'écran initialisé par l'app (main.dart)
      Responsive.init(context);
      return child;
    },
  ),
);

void main() {
  group('CountryPresentation.fromJson', () {
    test('parse la vraie réponse de l\'API', () {
      final data = _fixture();

      expect(data.card.title, 'Découvrir Djibouti');
      expect(data.card.isDisplayable, isTrue);
      expect(data.card.teaser, isNotEmpty);
      expect(data.hero.title, 'République de Djibouti');
      expect(data.factsTitle, isNotEmpty);
      expect(data.facts, hasLength(6));
      expect(data.sections, hasLength(6));
      expect(data.sections.map((s) => s.photos.length), [0, 0, 1, 2, 1, 2]);
      expect(data.credits.items, hasLength(7));
      expect(data.credits.title, isNotEmpty);
      expect(data.updatedAt, isNotNull);
      expect(data.isEmpty, isFalse);
    });

    test('photos : grand format pour les écrans, vignette pour les crédits', () {
      final photo = _fixture().card.photo!;

      expect(photo.detailUrl, contains('_w1200'));
      expect(photo.imageUrl, contains('_w400'));
      expect(photo.url, isNot(contains('/variants/')));
      expect(photo.author, 'Clovis conchou');
      expect(photo.license, 'CC BY-SA 4.0');
      expect(photo.sourceUrl, startsWith('https://commons.wikimedia.org/'));
    });

    test('sans variante, la photo retombe sur l\'original', () {
      final photo = CountryPhoto.fromJson({
        'url': 'https://exemple.test/original.jpg',
        'author': 'A',
        'license': 'CC BY 4.0',
        'source_url': 'https://exemple.test/source',
      })!;

      expect(photo.detailUrl, 'https://exemple.test/original.jpg');
      expect(photo.imageUrl, 'https://exemple.test/original.jpg');
    });

    test('éléments incomplets ignorés, le reste est conservé', () {
      final json = _fixtureJson();
      (json['facts'] as List).add({'slug': 'sans-valeur', 'label': 'Sans valeur'});
      (json['sections'] as List).add({'slug': 'sans-texte', 'title': 'Sans texte'});
      (json['credits']['items'] as List).add({'slug': 'sans-url', 'author': 'X'});

      final data = CountryPresentation.fromJson(json);

      expect(data.facts, hasLength(6));
      expect(data.sections, hasLength(6));
      expect(data.credits.items, hasLength(7));
    });

    test('clé d\'icône inconnue conservée, icône absente = info', () {
      final json = _fixtureJson();
      (json['facts'] as List).add({'slug': 'x', 'icon': 'future-icon', 'label': 'L', 'value': 'V'});
      (json['facts'] as List).add({'slug': 'y', 'label': 'L2', 'value': 'V2'});

      final facts = CountryPresentation.fromJson(json).facts;

      expect(facts[6].icon, 'future-icon');
      expect(facts[7].icon, 'info');
    });

    test('réponse vide : rien à afficher, sans exception', () {
      final data = CountryPresentation.fromJson({});

      expect(data.isEmpty, isTrue);
      expect(data.card.isDisplayable, isFalse);
      expect(data.card.photo, isNull);
    });
  });

  group('CountryPresentationService', () {
    final network = _FakeNetwork();

    setUpAll(() {
      ApiClient().init();
      ApiClient().dio.httpClientAdapter = network;
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      network
        ..failing = false
        ..statusOverride = null
        ..calls = 0;
      ConnectivityService().debugSetOnline(true);
      await LocalizationService().setLanguage('fr');
    });

    test('charge la présentation depuis l\'API', () async {
      final data = await CountryPresentationService().getCountryPresentation();

      expect(data.sections, hasLength(6));
      expect(network.calls, 1);
    });

    test('deuxième ouverture : cache valide, pas de nouvelle requête', () async {
      await CountryPresentationService().getCountryPresentation();
      await CountryPresentationService().getCountryPresentation();

      expect(network.calls, 1);
    });

    test('useCache: false force le réseau', () async {
      await CountryPresentationService().getCountryPresentation();
      await CountryPresentationService().getCountryPresentation(useCache: false);

      expect(network.calls, 2);
    });

    test('réseau coupé après un premier chargement : la dernière version reste disponible', () async {
      await CountryPresentationService().getCountryPresentation();
      network.failing = true;

      final offline = await CountryPresentationService().getCountryPresentation(useCache: false);

      expect(offline.sections, hasLength(6));
    });

    test('cacheOnly : renvoie le cache sans aucune requête', () async {
      await CountryPresentationService().getCountryPresentation();
      network.calls = 0;

      final cached = await CountryPresentationService().getCountryPresentation(cacheOnly: true);

      expect(cached.card.isDisplayable, isTrue);
      expect(network.calls, 0);
    });

    test('cacheOnly sans cache : erreur claire, pas de requête', () async {
      await expectLater(
        CountryPresentationService().getCountryPresentation(cacheOnly: true),
        throwsA(isA<StateError>()),
      );
      expect(network.calls, 0);
    });

    test('sans cache et sans réseau : erreur', () async {
      network.failing = true;

      await expectLater(
        CountryPresentationService().getCountryPresentation(),
        throwsA(anything),
      );
    });

    test('contenu supprimé côté serveur (404) : pas masqué par l\'ancien cache', () async {
      await CountryPresentationService().getCountryPresentation();
      network.statusOverride = 404;

      await expectLater(
        CountryPresentationService().getCountryPresentation(useCache: false),
        throwsA(anything),
      );
    });

    test('une entrée de cache par langue', () async {
      await CountryPresentationService().getCountryPresentation();
      await LocalizationService().setLanguage('en');
      network.calls = 0;

      await CountryPresentationService().getCountryPresentation();

      expect(network.calls, 1, reason: 'la version française ne doit pas servir pour l\'anglais');
      await LocalizationService().setLanguage('fr');
    });
  });

  group('CountryPresentationCard', () {
    testWidgets('affiche titre, sous-titre et accroche, et ouvre la page au toucher', (tester) async {
      var opened = 0;
      final card = _withoutPhotos().card;

      await tester.pumpWidget(
        _app(Scaffold(body: SingleChildScrollView(child: CountryPresentationCard(card: card, onSeeAll: () => opened++)))),
      );
      await tester.pump();

      expect(find.text('Découvrir Djibouti'), findsOneWidget);
      expect(find.text(card.subtitle), findsOneWidget);
      expect(find.text(card.teaser), findsOneWidget);
      expect(find.text('Voir tout'), findsOneWidget);

      await tester.tap(find.text('Voir tout'));
      expect(opened, 1);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sans accroche ni sous-titre : pas de texte vide', (tester) async {
      const card = CountryCard(title: 'Titre seul', subtitle: '', teaser: '');

      await tester.pumpWidget(
        _app(Scaffold(body: SingleChildScrollView(child: CountryPresentationCard(card: card, onSeeAll: () {})))),
      );
      await tester.pump();

      expect(find.text('Titre seul'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('CountryPresentationPage', () {
    testWidgets('affiche le contenu reçu de l\'accueil, sans rien charger', (tester) async {
      var loads = 0;
      final data = _withoutPhotos();

      await tester.pumpWidget(
        _app(CountryPresentationPage(
          presentation: data,
          loader: ({bool refresh = false}) async {
            loads++;
            return data;
          },
        )),
      );
      await tester.pump();

      expect(loads, 0);
      expect(find.text('République de Djibouti'), findsWidgets);
      expect(find.text(data.factsTitle), findsOneWidget);
      expect(find.text(data.facts.first.value), findsOneWidget);
      expect(find.text(data.facts.first.label), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('sans contenu initial : chargement puis affichage', (tester) async {
      final completer = Completer<CountryPresentation>();

      await tester.pumpWidget(
        _app(CountryPresentationPage(loader: ({bool refresh = false}) => completer.future)),
      );
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(_withoutPhotos());
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('République de Djibouti'), findsWidgets);
    });

    testWidgets('échec du chargement : écran d\'erreur, puis nouvel essai', (tester) async {
      var attempts = 0;

      await tester.pumpWidget(
        _app(CountryPresentationPage(
          loader: ({bool refresh = false}) async {
            attempts++;
            if (attempts == 1) throw Exception('hors ligne');
            return _withoutPhotos();
          },
        )),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(ErrorStateWidget), findsOneWidget);

      await tester.tap(find.text('Réessayer'));
      await tester.pump();
      await tester.pump();

      expect(attempts, 2);
      expect(find.byType(ErrorStateWidget), findsNothing);
      expect(find.text('République de Djibouti'), findsWidgets);
    });

    testWidgets('chaque section de texte est affichée (titre et texte)', (tester) async {
      final data = _withoutPhotos();

      await tester.pumpWidget(_app(CountryPresentationPage(presentation: data)));
      await tester.pump();

      for (final section in data.sections) {
        await tester.scrollUntilVisible(
          find.text(section.title),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(section.title), findsOneWidget);
        expect(find.text(section.body), findsOneWidget, reason: section.slug);
      }
      expect(tester.takeException(), isNull);
    });
  });
}
