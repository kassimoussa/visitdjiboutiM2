import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vd_gem/core/api/api_client.dart';
import 'package:vd_gem/core/services/connectivity_service.dart';
import 'package:vd_gem/core/services/localization_service.dart';
import 'package:vd_gem/core/services/tour_operator_service.dart';

/// Faux serveur paginé comme `GET /tour-operators` : 15 éléments par page par
/// défaut, 50 au maximum (au-delà, erreur de validation 422), enveloppe
/// `pagination` à la racine de la réponse.
class _PagedNetwork implements HttpClientAdapter {
  _PagedNetwork() {
    final fixture =
        jsonDecode(File('test/fixtures/api_tour_operators.json').readAsStringSync())
            as Map<String, dynamic>;
    _template = Map<String, dynamic>.from((fixture['data'] as List).first as Map);
  }

  late final Map<String, dynamic> _template;

  int total = 94;
  bool failing = false;
  bool withPagination = true;

  /// Pages qui échouent (erreur réseau).
  final Set<int> failingPages = {};

  /// Si vrai, chaque page répète le dernier élément de la page précédente
  /// (liste qui bouge entre deux requêtes).
  bool repeatPreviousLast = false;

  final List<int> requestedPageSizes = [];
  int calls = 0;

  ResponseBody _json(Object body, [int status = 200]) => ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls++;
    final page = int.tryParse('${options.queryParameters['page'] ?? 1}') ?? 1;
    final perPage = int.tryParse('${options.queryParameters['per_page'] ?? 15}') ?? 15;
    requestedPageSizes.add(perPage);

    if (failing || failingPages.contains(page)) {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
        error: 'Pas de connexion',
      );
    }
    if (perPage > 50) {
      return _json({
        'success': false,
        'message': 'Paramètres de requête invalides',
        'errors': {
          'per_page': ['validation.max.numeric'],
        },
      }, 422);
    }

    var first = (page - 1) * perPage + 1;
    final last = math.min(total, page * perPage);
    if (repeatPreviousLast && page > 1) first -= 1;
    final lastPage = (total / perPage).ceil();
    return _json({
      'success': true,
      'data': [
        for (var id = first; id <= last; id++)
          {..._template, 'id': id, 'slug': 'operateur-$id', 'name': 'Opérateur $id'},
      ],
      if (withPagination)
        'pagination': {
          'current_page': page,
          'per_page': perPage,
          'total': total,
          'last_page': lastPage,
          'has_more_pages': page < lastPage,
        },
      'locale': 'fr',
    });
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  final network = _PagedNetwork();

  setUpAll(() {
    ApiClient().init();
    ApiClient().dio.httpClientAdapter = network;
  });

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    network
      ..total = 94
      ..failing = false
      ..withPagination = true
      ..repeatPreviousLast = false
      ..failingPages.clear()
      ..requestedPageSizes.clear()
      ..calls = 0;
    ConnectivityService().debugSetOnline(true);
    await LocalizationService().setLanguage('fr');
  });

  group('Liste des tour-opérateurs (toutes les pages)', () {
    test('94 opérateurs côté serveur : les 94 sont chargés, pas seulement 15', () async {
      final result = await TourOperatorService().getTourOperators();

      expect(result.isSuccess, isTrue);
      expect(result.data, hasLength(94));
      expect(result.data!.map((o) => o.id).toSet(), hasLength(94));
      // 94 opérateurs à 50 par page : 2 requêtes seulement
      expect(network.calls, 2);
    });

    test('ne demande jamais plus que le maximum accepté par l\'API', () async {
      await TourOperatorService().getTourOperators();

      expect(network.requestedPageSizes, isNotEmpty);
      expect(
        network.requestedPageSizes.every((size) => size == TourOperatorService.pageSize),
        isTrue,
      );
      expect(TourOperatorService.pageSize, lessThanOrEqualTo(50));
    });

    test('trois pages ou plus (120 opérateurs)', () async {
      network.total = 120;

      final result = await TourOperatorService().getTourOperators();

      expect(result.data, hasLength(120));
      expect(network.calls, 3);
    });

    test('moins d\'une page : une seule requête', () async {
      network.total = 12;

      final result = await TourOperatorService().getTourOperators();

      expect(result.data, hasLength(12));
      expect(network.calls, 1);
    });

    test('réponse sans pagination : la première page suffit', () async {
      network.withPagination = false;

      final result = await TourOperatorService().getTourOperators();

      expect(result.isSuccess, isTrue);
      expect(result.data, hasLength(50));
      expect(network.calls, 1);
    });

    test('un opérateur répété entre deux pages n\'apparaît qu\'une fois', () async {
      network.repeatPreviousLast = true;

      final result = await TourOperatorService().getTourOperators();

      expect(result.data, hasLength(94));
      expect(result.data!.map((o) => o.id).toSet(), hasLength(94));
    });
  });

  group('Pannes', () {
    test('une page qui échoue : les opérateurs des autres pages s\'affichent', () async {
      network
        ..total = 120
        ..failingPages.add(2);

      final result = await TourOperatorService().getTourOperators();

      expect(result.isSuccess, isTrue);
      // page 1 (50) + page 3 (20) ; la page 2 manque
      expect(result.data, hasLength(70));
    });

    test('la page manquante est redemandée à l\'ouverture suivante', () async {
      network
        ..total = 120
        ..failingPages.add(2);
      await TourOperatorService().getTourOperators();

      network.failingPages.clear();
      final result = await TourOperatorService().getTourOperators();

      expect(result.data, hasLength(120));
    });

    test('première page en échec et sans cache : échec propre', () async {
      network.failing = true;

      final result = await TourOperatorService().getTourOperators();

      expect(result.isSuccess, isFalse);
    });

    test('réseau coupé après un premier chargement : les 94 restent affichés', () async {
      await TourOperatorService().getTourOperators();

      network.failing = true;
      final offline = await TourOperatorService().getTourOperators();

      expect(offline.isSuccess, isTrue);
      expect(offline.data, hasLength(94));
    });
  });
}
