import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vd_gem/core/models/reservation.dart';
import 'package:vd_gem/core/utils/responsive.dart';
import 'package:vd_gem/generated/l10n/app_localizations.dart';
import 'package:vd_gem/presentation/widgets/reservations/reservation_buckets.dart';
import 'package:vd_gem/presentation/widgets/reservations/reservation_cards.dart';
import 'package:vd_gem/presentation/widgets/reservations/reservation_formatting.dart';

Reservation _reservation({
  required int id,
  required String status,
  required String date,
}) =>
    Reservation.fromJson({
      'id': id,
      'confirmation_number': 'RES-$id',
      'reservable_type': 'poi',
      'reservable_id': 1,
      'reservation_date': date,
      'number_of_people': 2,
      'status': status,
      'reservable_name': 'Lac Assal',
    });

void main() {
  final now = DateTime(2026, 12, 1, 15);

  group('Date passée', () {
    test('date simple : passée seulement à partir du lendemain', () {
      expect(isPastReservationDate('2026-11-30', now: now), isTrue);
      expect(isPastReservationDate('2026-12-01', now: now), isFalse,
          reason: 'le jour même n\'est pas encore passé');
      expect(isPastReservationDate('2026-12-02', now: now), isFalse);
    });

    test('date avec heure : comparée à l\'instant présent', () {
      expect(isPastReservationDate('2026-12-01T10:00:00Z', now: now), isTrue);
      expect(isPastReservationDate('2026-12-01T20:00:00', now: now), isFalse);
    });

    test('date absente ou illisible : pas passée', () {
      expect(isPastReservationDate(null, now: now), isFalse);
      expect(isPastReservationDate('', now: now), isFalse);
      expect(isPastReservationDate('bientôt', now: now), isFalse);
    });
  });

  group('Formatage', () {
    test('dates', () {
      expect(formatReservationDate('2025-10-31T21:00:00.000000Z'), '31/10/2025');
      expect(formatReservationDate(null), 'N/A');
      expect(formatReservationDateRange('2025-10-31', '2025-10-31'), '31/10/2025');
      expect(
        formatReservationDateRange('2025-10-31', '2025-11-07'),
        '31/10/2025 - 07/11/2025',
      );
    });
  });

  group('Rangement par section', () {
    test('confirmées à venir, passées, en attente, annulées', () {
      final groups = ReservationGroups.ofReservations([
        _reservation(id: 1, status: 'confirmed', date: '2026-12-20'),
        _reservation(id: 2, status: 'confirmed', date: '2026-11-02'),
        _reservation(id: 3, status: 'pending', date: '2026-12-20'),
        _reservation(id: 4, status: 'cancelled', date: '2026-12-20'),
      ], now: now);

      expect(groups.confirmed.map((r) => r.id), [1]);
      expect(groups.past.map((r) => r.id), [2]);
      expect(groups.pending.map((r) => r.id), [3]);
      expect(groups.cancelled.map((r) => r.id), [4]);
      expect(groups.total, 4);
    });

    test('liste vide : toutes les sections vides (régression)', () {
      // Avant, une réponse vide était ignorée : la dernière réservation
      // supprimée restait affichée.
      final groups = ReservationGroups.ofTourReservations(const [], now: now);
      expect(groups.total, 0);
    });
  });

  group('Carte de réservation', () {
    Future<void> pump(WidgetTester tester, Widget card) => tester.pumpWidget(
          MaterialApp(
            locale: const Locale('fr'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            home: Builder(
              builder: (context) {
                Responsive.init(context);
                return Scaffold(body: SingleChildScrollView(child: card));
              },
            ),
          ),
        );

    testWidgets('en attente : le bouton Annuler appelle onCancel', (tester) async {
      var cancelled = 0;
      await pump(
        tester,
        ReservationCard(
          reservation: _reservation(id: 3, status: 'pending', date: '2099-01-01'),
          onTap: () {},
          onCancel: () => cancelled++,
          onDelete: () {},
        ),
      );

      expect(find.text('Lac Assal'), findsOneWidget);
      await tester.tap(find.text('Annuler'));
      expect(cancelled, 1);
    });

    testWidgets('annulée : le bouton Supprimer appelle onDelete', (tester) async {
      var deleted = 0;
      await pump(
        tester,
        ReservationCard(
          reservation: _reservation(id: 4, status: 'cancelled', date: '2099-01-01'),
          onTap: () {},
          onCancel: () {},
          onDelete: () => deleted++,
        ),
      );

      await tester.tap(find.text('Supprimer'));
      expect(deleted, 1);
    });

    testWidgets('un toucher sur la carte ouvre le détail', (tester) async {
      var opened = 0;
      await pump(
        tester,
        ReservationCard(
          reservation: _reservation(id: 1, status: 'confirmed', date: '2099-01-01'),
          onTap: () => opened++,
          onCancel: () {},
          onDelete: () {},
        ),
      );

      await tester.tap(find.text('Lac Assal'));
      expect(opened, 1);
    });
  });
}
