import 'package:flutter/material.dart';

import '../../../core/models/activity_registration.dart';
import '../../../core/models/reservation.dart';
import '../../../core/models/tour_reservation.dart';
import '../../../core/utils/responsive.dart';
import '../../../generated/l10n/app_localizations.dart';
import '../cached_image_widget.dart';
import 'reservation_formatting.dart';

/// Carte d'une réservation de lieu ou d'événement.
class ReservationCard extends StatelessWidget {
  final Reservation reservation;
  final VoidCallback onTap;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  const ReservationCard({
    super.key,
    required this.reservation,
    required this.onTap,
    required this.onCancel,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPast = isPastReservationDate(reservation.reservationDate);
    final statusText = (isPast && reservation.isConfirmed)
        ? AppLocalizations.of(context)!.reservationsStatusPast
        : reservation.statusText;
    final statusColor = (isPast && reservation.isConfirmed)
        ? Colors.grey
        : reservationStatusColor(reservation.status);

    return Card(
      margin: Responsive.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      child: InkWell(
        onTap: () => onTap(),
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: Responsive.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header avec statut et type
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: Responsive.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6.r),
                      border: Border.all(color: statusColor),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: ResponsiveConstants.caption,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: Responsive.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3860F8).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          reservation.isPoi ? Icons.place : Icons.event,
                          size: 14,
                          color: const Color(0xFF3860F8),
                        ),
                        SizedBox(width: 4.w),
                        Text(
                          reservation.typeText,
                          style: TextStyle(
                            color: Color(0xFF3860F8),
                            fontSize: ResponsiveConstants.caption,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: ResponsiveConstants.smallSpace),

              // Nom et numéro de réservation
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reservation.reservableName ??
                              AppLocalizations.of(
                                context,
                              )!.reservationsNameUnavailable,
                          style: TextStyle(
                            fontSize: ResponsiveConstants.body1,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'N° ${reservation.confirmationNumber}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: ResponsiveConstants.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (reservation.reservableImage?.isNotEmpty == true)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: CachedImageWidget(
                        imageUrl: reservation.reservableImage!,
                        width: 60.w,
                        height: 60.h,
                        fit: BoxFit.cover,
                      ),
                    ),
                ],
              ),

              SizedBox(height: ResponsiveConstants.smallSpace),

              // Informations de réservation
              ReservationInfoRow(
                Icons.calendar_today,
                AppLocalizations.of(context)!.reservationsDate,
                formatReservationDate(reservation.reservationDate),
              ),
              if (reservation.reservationTime != null)
                ReservationInfoRow(
                  Icons.access_time,
                  AppLocalizations.of(context)!.reservationsTime,
                  reservation.reservationTime!,
                ),
              ReservationInfoRow(
                Icons.people,
                AppLocalizations.of(context)!.reservationsPeople,
                '${reservation.numberOfPeople}',
              ),
              if (reservation.reservableLocation?.isNotEmpty == true)
                ReservationInfoRow(
                  Icons.location_on,
                  AppLocalizations.of(context)!.reservationsLocation,
                  reservation.reservableLocation!,
                ),

              // Prix si applicable
              if (reservation.totalPrice != null &&
                  reservation.totalPrice! > 0) ...[
                SizedBox(height: ResponsiveConstants.smallSpace),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.reservationsTotal,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      reservation.priceText,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3860F8),
                        fontSize: ResponsiveConstants.body1,
                      ),
                    ),
                  ],
                ),
              ],

              // Actions
              if (reservation.isPending && !isPast) ...[
                SizedBox(height: ResponsiveConstants.smallSpace),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => onCancel(),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: Text(
                        AppLocalizations.of(context)!.reservationsCancel,
                      ),
                    ),
                  ],
                ),
              ] else if (reservation.isCancelled) ...[
                SizedBox(height: ResponsiveConstants.smallSpace),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => onDelete(),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: Text(
                        AppLocalizations.of(context)!.reservationsDelete,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Carte d'une réservation de circuit.
class TourReservationCard extends StatelessWidget {
  final TourReservation reservation;
  final VoidCallback onTap;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  const TourReservationCard({
    super.key,
    required this.reservation,
    required this.onTap,
    required this.onCancel,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPast = isPastReservationDate(
      reservation.tour?.endDate ?? reservation.tour?.startDate,
    );

    Color statusColor;
    String statusText;

    if (isPast && reservation.status == ReservationStatus.confirmed) {
      statusColor = Colors.grey;
      statusText = AppLocalizations.of(context)!.reservationsStatusPast;
    } else {
      statusColor = reservation.status == ReservationStatus.confirmed
          ? Colors.green
          : reservation.status == ReservationStatus.pending
          ? Colors.orange
          : Colors.red;
      statusText = reservation.displayStatus;
    }

    return Card(
      margin: Responsive.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      child: InkWell(
        onTap: () => onTap(),
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: Responsive.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header avec statut et type
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: Responsive.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6.r),
                      border: Border.all(color: statusColor),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: ResponsiveConstants.caption,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: Responsive.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3860F8).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.tour, size: 14, color: Color(0xFF3860F8)),
                        SizedBox(width: 4.w),
                        Text(
                          AppLocalizations.of(context)!.reservationsTour,
                          style: TextStyle(
                            color: Color(0xFF3860F8),
                            fontSize: ResponsiveConstants.caption,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: ResponsiveConstants.smallSpace),

              // Nom et numéro de réservation
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          reservation.tour?.displayTitle ??
                              AppLocalizations.of(
                                context,
                              )!.reservationsTourUnavailable,
                          style: TextStyle(
                            fontSize: ResponsiveConstants.body1,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          AppLocalizations.of(
                            context,
                          )!.reservationsBookingNumber('${reservation.id}'),
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: ResponsiveConstants.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (reservation.tour?.featuredImage != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: CachedImageWidget(
                        imageUrl: reservation.tour!.featuredImage!.imageUrl,
                        width: 60.w,
                        height: 60.h,
                        fit: BoxFit.cover,
                      ),
                    ),
                ],
              ),

              SizedBox(height: ResponsiveConstants.smallSpace),

              // Informations de réservation
              if (reservation.tour?.startDate != null &&
                  reservation.tour?.endDate != null)
                ReservationInfoRow(
                  Icons.calendar_today,
                  AppLocalizations.of(context)!.reservationsDates,
                  formatReservationDateRange(
                    reservation.tour!.startDate,
                    reservation.tour!.endDate,
                  ),
                ),
              ReservationInfoRow(
                Icons.people,
                AppLocalizations.of(context)!.reservationsParticipants,
                '${reservation.numberOfPeople}',
              ),
              if (reservation.notes != null && reservation.notes!.isNotEmpty)
                ReservationInfoRow(
                  Icons.note,
                  AppLocalizations.of(context)!.reservationsNotes,
                  reservation.notes!,
                ),

              // Actions
              if (reservation.canCancel && !isPast) ...[
                SizedBox(height: ResponsiveConstants.smallSpace),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => onCancel(),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: Text(
                        AppLocalizations.of(context)!.reservationsCancel,
                      ),
                    ),
                  ],
                ),
              ] else if (reservation.status ==
                  ReservationStatus.cancelledByUser) ...[
                SizedBox(height: ResponsiveConstants.smallSpace),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => onDelete(),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: Text(
                        AppLocalizations.of(context)!.reservationsDelete,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Carte d'une inscription à une activité.
class ActivityRegistrationCard extends StatelessWidget {
  final ActivityRegistration registration;
  final VoidCallback onTap;
  final VoidCallback onCancel;
  final VoidCallback onDelete;

  const ActivityRegistrationCard({
    super.key,
    required this.registration,
    required this.onTap,
    required this.onCancel,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final isPast = isPastReservationDate(registration.preferredDate);

    Color statusColor;
    String statusText;

    if (isPast && registration.status == RegistrationStatus.confirmed) {
      statusColor = Colors.grey;
      statusText = AppLocalizations.of(context)!.reservationsStatusPast;
    } else {
      statusColor = registration.status == RegistrationStatus.confirmed
          ? Colors.green
          : registration.status == RegistrationStatus.pending
          ? Colors.orange
          : Colors.red;
      statusText = registration.displayStatus;
    }

    return Card(
      margin: Responsive.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12.r)),
      child: InkWell(
        onTap: () => onTap(),
        borderRadius: BorderRadius.circular(12.r),
        child: Padding(
          padding: Responsive.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header avec statut et type
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: Responsive.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6.r),
                      border: Border.all(color: statusColor),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: ResponsiveConstants.caption,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: Responsive.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFF3860F8).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6.r),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.hiking, size: 14, color: Color(0xFF3860F8)),
                        SizedBox(width: 4.w),
                        Text(
                          AppLocalizations.of(context)!.reservationsActivity,
                          style: TextStyle(
                            color: Color(0xFF3860F8),
                            fontSize: ResponsiveConstants.caption,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: ResponsiveConstants.smallSpace),

              // Nom et numéro d'inscription
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          registration.activity?.title ??
                              AppLocalizations.of(
                                context,
                              )!.reservationsActivity,
                          style: TextStyle(
                            fontSize: ResponsiveConstants.body1,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Inscription #${registration.id}',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: ResponsiveConstants.caption,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (registration.activity?.featuredImage != null)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8.r),
                      child: CachedImageWidget(
                        imageUrl: registration.activity!.featuredImage!.imageUrl,
                        width: 60.w,
                        height: 60.h,
                        fit: BoxFit.cover,
                      ),
                    ),
                ],
              ),

              SizedBox(height: ResponsiveConstants.smallSpace),

              // Informations d'inscription
              if (registration.preferredDate != null)
                ReservationInfoRow(
                  Icons.calendar_today,
                  AppLocalizations.of(context)!.reservationsPreferredDate,
                  formatReservationDate(registration.preferredDate),
                ),
              ReservationInfoRow(
                Icons.people,
                AppLocalizations.of(context)!.reservationsParticipants,
                '${registration.numberOfPeople}',
              ),
              if (registration.specialRequirements != null &&
                  registration.specialRequirements!.isNotEmpty)
                ReservationInfoRow(
                  Icons.note,
                  AppLocalizations.of(context)!.reservationsRequirements,
                  registration.specialRequirements!,
                ),

              // Prix
              if (registration.totalPrice > 0) ...[
                SizedBox(height: ResponsiveConstants.smallSpace),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      AppLocalizations.of(context)!.reservationsTotal,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      registration.displayPrice,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF3860F8),
                        fontSize: ResponsiveConstants.body1,
                      ),
                    ),
                  ],
                ),
              ],

              // Actions
              if (registration.canCancel && !isPast) ...[
                SizedBox(height: ResponsiveConstants.smallSpace),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => onCancel(),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: Text(
                        AppLocalizations.of(context)!.reservationsCancel,
                      ),
                    ),
                  ],
                ),
              ] else if (registration.status ==
                      RegistrationStatus.cancelledByUser ||
                  registration.status ==
                      RegistrationStatus.cancelledByOperator) ...[
                SizedBox(height: ResponsiveConstants.smallSpace),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => onDelete(),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: Text(
                        AppLocalizations.of(context)!.reservationsDelete,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
