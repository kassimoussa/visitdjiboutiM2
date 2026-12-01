import 'package:flutter/material.dart';

import '../../../core/models/activity_registration.dart';
import '../../../core/models/reservation.dart';
import '../../../core/models/tour_reservation.dart';
import '../../../core/utils/responsive.dart';
import '../../../generated/l10n/app_localizations.dart';
import 'reservation_formatting.dart';

/// Fiche de détail d'une réservation de lieu ou d'événement.
void showReservationDetailsSheet(
  BuildContext context,
  Reservation reservation, {
  required VoidCallback onCancel,
  required VoidCallback onDelete,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _ReservationDetailsContent(
      reservation: reservation,
      onCancel: onCancel,
      onDelete: onDelete,
    ),
  );
}

class _ReservationDetailsContent extends StatelessWidget {
  final Reservation reservation;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  const _ReservationDetailsContent({
    required this.reservation,
    required this.onCancel,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPast = isPastReservationDate(reservation.reservationDate);
    final statusText = (isPast && reservation.isConfirmed)
        ? AppLocalizations.of(context)!.reservationsStatusPast
        : reservation.statusText;

    return Container(
      margin: Responsive.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
      ),
      child: Padding(
        padding: Responsive.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  AppLocalizations.of(context)!.reservationsDetailsTitle,
                  style: TextStyle(
                    fontSize: ResponsiveConstants.subtitle2,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Divider(),

            // Details
            ReservationDetailRow(
              AppLocalizations.of(context)!.reservationsDetailNumber,
              reservation.confirmationNumber,
            ),
            ReservationDetailRow(
              AppLocalizations.of(context)!.reservationsDetailPlace,
              reservation.reservableName ??
                  AppLocalizations.of(context)!.reservationsNA,
            ),
            ReservationDetailRow(
              AppLocalizations.of(context)!.reservationsDetailType,
              reservation.typeText,
            ),
            ReservationDetailRow(
              AppLocalizations.of(context)!.reservationsDate,
              reservation.reservationDate,
            ),
            if (reservation.reservationTime != null)
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsTime,
                reservation.reservationTime!,
              ),
            ReservationDetailRow(
              AppLocalizations.of(context)!.reservationsPeople,
              '${reservation.numberOfPeople}',
            ),
            ReservationDetailRow(
              AppLocalizations.of(context)!.reservationsDetailStatus,
              statusText,
            ),
            if (reservation.notes?.isNotEmpty == true)
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsNotes,
                reservation.notes!,
              ),
            if (reservation.userName?.isNotEmpty == true)
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsDetailContact,
                reservation.userName!,
              ),
            if (reservation.userEmail?.isNotEmpty == true)
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsDetailEmail,
                reservation.userEmail!,
              ),
            if (reservation.userPhone?.isNotEmpty == true)
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsDetailPhone,
                reservation.userPhone!,
              ),

            SizedBox(height: ResponsiveConstants.mediumSpace),

            // Actions
            if (reservation.isPending && !isPast)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onCancel();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    AppLocalizations.of(
                      context,
                    )!.reservationsCancelThisReservation,
                  ),
                ),
              )
            else if (reservation.isCancelled)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onDelete();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: Text(
                    AppLocalizations.of(
                      context,
                    )!.reservationsDeleteThisReservation,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Fiche de détail d'une réservation de circuit.
void showTourReservationDetailsSheet(
  BuildContext context,
  TourReservation reservation, {
  required VoidCallback onCancel,
  required VoidCallback onDelete,
}) {
  final isPast = isPastReservationDate(
    reservation.tour?.endDate ?? reservation.tour?.startDate,
  );

  String statusText;
  if (isPast && reservation.status == ReservationStatus.confirmed) {
    statusText = AppLocalizations.of(context)!.reservationsStatusPast;
  } else {
    statusText = reservation.displayStatus;
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return SingleChildScrollView(
          controller: scrollController,
          padding: Responsive.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(context)!.reservationsDetailsTitle,
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              SizedBox(height: ResponsiveConstants.mediumSpace),

              // Statut
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsDetailStatus,
                statusText,
              ),
              const Divider(),

              // Informations du tour
              if (reservation.tour != null) ...[
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsTour,
                  reservation.tour!.displayTitle,
                ),
                if (reservation.tour!.startDate != null &&
                    reservation.tour!.endDate != null)
                  ReservationDetailRow(
                    AppLocalizations.of(context)!.reservationsDates,
                    formatReservationDateRange(
                      reservation.tour!.startDate,
                      reservation.tour!.endDate,
                    ),
                  ),
                const Divider(),
              ],

              // Informations de réservation
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsTourNumberLabel,
                '${reservation.id}',
              ),
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsParticipants,
                '${reservation.numberOfPeople}',
              ),
              if (reservation.notes != null && reservation.notes!.isNotEmpty)
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsNotes,
                  reservation.notes!,
                ),
              const Divider(),

              // Information utilisateur
              if (reservation.isGuest) ...[
                if (reservation.guestEmail != null)
                  ReservationDetailRow(
                    AppLocalizations.of(context)!.reservationsDetailEmail,
                    reservation.guestEmail!,
                  ),
                if (reservation.guestPhone != null)
                  ReservationDetailRow(
                    AppLocalizations.of(context)!.reservationsDetailPhone,
                    reservation.guestPhone!,
                  ),
                const Divider(),
              ],

              // Dates système
              if (reservation.createdAt != null)
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsCreatedAt,
                  formatReservationDate(reservation.createdAt),
                ),

              // Actions
              if (reservation.canCancel && !isPast) ...[
                SizedBox(height: 24.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onCancel();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: Responsive.symmetric(vertical: 16),
                    ),
                    child: Text(
                      AppLocalizations.of(context)!.reservationsCancelButton,
                    ),
                  ),
                ),
              ] else if (reservation.status ==
                  ReservationStatus.cancelledByUser) ...[
                SizedBox(height: 24.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onDelete();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: Responsive.symmetric(vertical: 16),
                    ),
                    child: Text(
                      AppLocalizations.of(context)!.reservationsDeleteButton,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}

/// Fiche de détail d'une inscription à une activité.
void showActivityRegistrationDetailsSheet(
  BuildContext context,
  ActivityRegistration registration, {
  required VoidCallback onCancel,
  required VoidCallback onDelete,
}) {
  final isPast = isPastReservationDate(registration.preferredDate);

  String statusText;
  if (isPast && registration.status == RegistrationStatus.confirmed) {
    statusText = AppLocalizations.of(context)!.reservationsStatusPast;
  } else {
    statusText = registration.displayStatus;
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
    ),
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scrollController) {
        return SingleChildScrollView(
          controller: scrollController,
          padding: Responsive.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    AppLocalizations.of(
                      context,
                    )!.reservationsRegistrationDetailsTitle,
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              SizedBox(height: ResponsiveConstants.mediumSpace),

              // Statut
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsDetailStatus,
                statusText,
              ),
              const Divider(),

              // Informations de l'activité
              if (registration.activity != null) ...[
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsActivity,
                  registration.activity!.title,
                ),
                const Divider(),
              ],

              // Informations d'inscription
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsParticipants,
                '${registration.numberOfPeople}',
              ),
              if (registration.preferredDate != null)
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsPreferredDate,
                  formatReservationDate(registration.preferredDate),
                ),
              if (registration.specialRequirements != null &&
                  registration.specialRequirements!.isNotEmpty)
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsRequirements,
                  registration.specialRequirements!,
                ),
              if (registration.medicalConditions != null &&
                  registration.medicalConditions!.isNotEmpty)
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsMedicalConditions,
                  registration.medicalConditions!,
                ),
              const Divider(),

              // Prix
              ReservationDetailRow(
                AppLocalizations.of(context)!.reservationsTotalPrice,
                registration.displayPrice,
              ),
              const Divider(),

              // Informations utilisateur (si invité)
              if (registration.isGuest) ...[
                if (registration.guestEmail != null)
                  ReservationDetailRow(
                    AppLocalizations.of(context)!.reservationsEmail,
                    registration.guestEmail!,
                  ),
                if (registration.guestPhone != null)
                  ReservationDetailRow(
                    AppLocalizations.of(context)!.reservationsPhone,
                    registration.guestPhone!,
                  ),
                const Divider(),
              ],

              // Dates système
              if (registration.createdAt != null)
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsCreatedAt,
                  formatReservationDate(registration.createdAt),
                ),
              if (registration.updatedAt != null)
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsUpdatedAt,
                  formatReservationDate(registration.updatedAt),
                ),
              if (registration.confirmedAt != null)
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsConfirmedAt,
                  formatReservationDate(registration.confirmedAt),
                ),
              if (registration.cancelledAt != null)
                ReservationDetailRow(
                  AppLocalizations.of(context)!.reservationsCancelledAt,
                  formatReservationDate(registration.cancelledAt),
                ),

              // Actions
              if (registration.canCancel && !isPast) ...[
                SizedBox(height: 24.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onCancel();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: Responsive.symmetric(vertical: 16),
                    ),
                    child: Text(
                      AppLocalizations.of(
                        context,
                      )!.reservationsRegistrationCancelButton,
                    ),
                  ),
                ),
              ] else if (registration.status ==
                      RegistrationStatus.cancelledByUser ||
                  registration.status ==
                      RegistrationStatus.cancelledByOperator) ...[
                SizedBox(height: 24.h),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onDelete();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      foregroundColor: Colors.white,
                      padding: Responsive.symmetric(vertical: 16),
                    ),
                    child: Text(
                      AppLocalizations.of(
                        context,
                      )!.reservationsRegistrationDeleteButton,
                    ),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    ),
  );
}
