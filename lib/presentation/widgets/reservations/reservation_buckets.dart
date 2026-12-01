import '../../../core/models/activity_registration.dart';
import '../../../core/models/reservation.dart';
import '../../../core/models/tour_reservation.dart';
import 'reservation_formatting.dart';

/// Réservations d'un même type rangées par section de la page
/// « Mes réservations ».
class ReservationGroups<T> {
  final List<T> confirmed;
  final List<T> pending;
  final List<T> cancelled;

  /// Confirmées dont la date est passée (section « Passés »).
  final List<T> past;

  const ReservationGroups({
    this.confirmed = const [],
    this.pending = const [],
    this.cancelled = const [],
    this.past = const [],
  });

  int get total =>
      confirmed.length + pending.length + cancelled.length + past.length;

  static ReservationGroups<Reservation> ofReservations(
    List<Reservation> all, {
    DateTime? now,
  }) {
    bool past(Reservation r) =>
        isPastReservationDate(r.reservationDate, now: now);
    return ReservationGroups(
      confirmed: all.where((r) => r.isConfirmed && !past(r)).toList(),
      past: all.where((r) => r.isConfirmed && past(r)).toList(),
      pending: all.where((r) => r.isPending).toList(),
      cancelled: all.where((r) => r.isCancelled).toList(),
    );
  }

  static ReservationGroups<TourReservation> ofTourReservations(
    List<TourReservation> all, {
    DateTime? now,
  }) {
    bool past(TourReservation r) =>
        isPastReservationDate(r.tour?.endDate ?? r.tour?.startDate, now: now);
    bool confirmed(TourReservation r) =>
        r.status == ReservationStatus.confirmed;
    return ReservationGroups(
      confirmed: all.where((r) => confirmed(r) && !past(r)).toList(),
      past: all.where((r) => confirmed(r) && past(r)).toList(),
      pending: all.where((r) => r.status == ReservationStatus.pending).toList(),
      cancelled: all
          .where((r) => r.status == ReservationStatus.cancelledByUser)
          .toList(),
    );
  }

  static ReservationGroups<ActivityRegistration> ofActivityRegistrations(
    List<ActivityRegistration> all, {
    DateTime? now,
  }) {
    bool past(ActivityRegistration r) =>
        isPastReservationDate(r.preferredDate, now: now);
    bool confirmed(ActivityRegistration r) =>
        r.status == RegistrationStatus.confirmed;
    return ReservationGroups(
      confirmed: all.where((r) => confirmed(r) && !past(r)).toList(),
      past: all.where((r) => confirmed(r) && past(r)).toList(),
      pending: all
          .where((r) => r.status == RegistrationStatus.pending)
          .toList(),
      cancelled: all
          .where(
            (r) =>
                r.status == RegistrationStatus.cancelledByUser ||
                r.status == RegistrationStatus.cancelledByOperator,
          )
          .toList(),
    );
  }
}
