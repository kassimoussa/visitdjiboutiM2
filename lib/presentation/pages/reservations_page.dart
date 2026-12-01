import 'package:flutter/material.dart';
import '../../core/models/reservation.dart';
import '../../core/models/tour_reservation.dart';
import '../../core/models/activity_registration.dart';
import '../../core/models/api_response.dart';
import '../../core/services/reservation_service.dart';
import '../../core/services/tour_service.dart';
import '../../core/services/activity_service.dart';
import '../../core/utils/retry_helper.dart';
import '../widgets/reservations/reservation_buckets.dart';
import '../widgets/reservations/reservation_cards.dart';
import '../widgets/reservations/reservation_details_sheets.dart';
import '../../generated/l10n/app_localizations.dart';
import '../../core/utils/responsive.dart';

import 'package:vd_gem/core/utils/app_logger.dart';

class ReservationsPage extends StatefulWidget {
  const ReservationsPage({super.key});

  @override
  State<ReservationsPage> createState() => _ReservationsPageState();
}

class _ReservationsPageState extends State<ReservationsPage> {
  final ReservationService _reservationService = ReservationService();
  final TourService _tourService = TourService();
  final ActivityService _activityService = ActivityService();

  // Réservations rangées par section (confirmées, en attente, annulées, passées)
  ReservationGroups<Reservation> _reservations = const ReservationGroups();
  ReservationGroups<TourReservation> _tourReservations =
      const ReservationGroups();
  ReservationGroups<ActivityRegistration> _activityRegistrations =
      const ReservationGroups();

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadReservations();
  }

  Future<void> _loadReservations() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      logDebug(
        '[RESERVATIONS] Loading all reservations (POI/Event + Tours + Activities)...',
      );

      // Charger les réservations POI/Event, Tours et Activités en parallèle
      final results = await Future.wait([
        _reservationService.getReservations(),
        _tourService.getMyReservations(),
        _activityService.getMyRegistrations(),
      ]);

      final poiEventResponse =
          results[0] as ApiResponse<ReservationListResponse>;
      final tourResponse = results[1] as TourReservationListResponse;
      final activityResponse = results[2] as ActivityRegistrationListResponse;

      if (mounted) {
        setState(() {
          // Une réponse réussie remplace toujours la liste, même vide : avant
          // le 01/12/2026, une liste vide était ignorée et la dernière
          // réservation annulée ou supprimée restait affichée. Une réponse en
          // échec garde la liste précédente.
          if (poiEventResponse.isSuccess && poiEventResponse.data != null) {
            _reservations = ReservationGroups.ofReservations(
              poiEventResponse.data!.reservations,
            );
          }
          if (tourResponse.success) {
            _tourReservations = ReservationGroups.ofTourReservations(
              tourResponse.data.data,
            );
          }
          if (activityResponse.success) {
            _activityRegistrations = ReservationGroups.ofActivityRegistrations(
              activityResponse.data,
            );
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      logDebug('[RESERVATIONS] Error loading: $e');
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = RetryHelper.getErrorMessage(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    Responsive.init(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(AppLocalizations.of(context)!.drawerReservations),
        backgroundColor: const Color(0xFF3860F8),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF3860F8)),
            )
          : _errorMessage != null
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.error_outline, size: 64.sp, color: Colors.red),
                  SizedBox(height: ResponsiveConstants.mediumSpace),
                  Text(
                    _errorMessage!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.red,
                      fontSize: ResponsiveConstants.body1,
                    ),
                  ),
                  SizedBox(height: ResponsiveConstants.largeSpace),
                  ElevatedButton(
                    onPressed: _loadReservations,
                    child: Text(AppLocalizations.of(context)!.commonRetry),
                  ),
                ],
              ),
            )
          : ListView(
              padding: EdgeInsets.all(ResponsiveConstants.mediumSpace),
              children: [
                _buildExpansionTile(
                  title: AppLocalizations.of(context)!.reservationsTabConfirmed,
                  icon: Icons.check_circle,
                  iconColor: Colors.green,
                  count:
                      _reservations.confirmed.length +
                      _tourReservations.confirmed.length +
                      _activityRegistrations.confirmed.length,
                  reservations: _reservations.confirmed,
                  tourReservations: _tourReservations.confirmed,
                  activityRegistrations: _activityRegistrations.confirmed,
                  emptyMessage: AppLocalizations.of(
                    context,
                  )!.reservationsNoneConfirmed,
                ),
                SizedBox(height: ResponsiveConstants.smallSpace),
                _buildExpansionTile(
                  title: AppLocalizations.of(context)!.reservationsTabPending,
                  icon: Icons.pending,
                  iconColor: Colors.orange,
                  count:
                      _reservations.pending.length +
                      _tourReservations.pending.length +
                      _activityRegistrations.pending.length,
                  reservations: _reservations.pending,
                  tourReservations: _tourReservations.pending,
                  activityRegistrations: _activityRegistrations.pending,
                  emptyMessage: AppLocalizations.of(
                    context,
                  )!.reservationsNonePending,
                ),
                SizedBox(height: ResponsiveConstants.smallSpace),
                _buildExpansionTile(
                  title: AppLocalizations.of(context)!.reservationsTabCancelled,
                  icon: Icons.cancel,
                  iconColor: Colors.red,
                  count:
                      _reservations.cancelled.length +
                      _tourReservations.cancelled.length +
                      _activityRegistrations.cancelled.length,
                  reservations: _reservations.cancelled,
                  tourReservations: _tourReservations.cancelled,
                  activityRegistrations: _activityRegistrations.cancelled,
                  emptyMessage: AppLocalizations.of(
                    context,
                  )!.reservationsNoneCancelled,
                ),
                SizedBox(height: ResponsiveConstants.smallSpace),
                _buildExpansionTile(
                  title: AppLocalizations.of(context)!.eventsPast,
                  icon: Icons.history,
                  iconColor: Colors.grey,
                  count:
                      _reservations.past.length +
                      _tourReservations.past.length +
                      _activityRegistrations.past.length,
                  reservations: _reservations.past,
                  tourReservations: _tourReservations.past,
                  activityRegistrations: _activityRegistrations.past,
                  emptyMessage: AppLocalizations.of(
                    context,
                  )!.reservationsEmptyMessage,
                ),
              ],
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadReservations,
        backgroundColor: const Color(0xFF3860F8),
        foregroundColor: Colors.white,
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildExpansionTile({
    required String title,
    required IconData icon,
    required Color iconColor,
    required int count,
    required List<Reservation> reservations,
    required List<TourReservation> tourReservations,
    required List<ActivityRegistration> activityRegistrations,
    required String emptyMessage,
  }) {
    final totalCount =
        reservations.length +
        tourReservations.length +
        activityRegistrations.length;

    return Container(
      margin: EdgeInsets.only(bottom: ResponsiveConstants.mediumSpace),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.r),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16.r),
        child: ExpansionTile(
          initiallyExpanded: totalCount > 0,
          backgroundColor: Colors.white,
          collapsedBackgroundColor: Colors.white,
          tilePadding: EdgeInsets.symmetric(
            horizontal: ResponsiveConstants.mediumSpace,
            vertical: ResponsiveConstants.tinySpace,
          ),
          childrenPadding: EdgeInsets.symmetric(
            horizontal: ResponsiveConstants.mediumSpace,
            vertical: ResponsiveConstants.smallSpace,
          ),
          leading: Container(
            padding: EdgeInsets.all(10.sp),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Icon(icon, color: iconColor, size: 24.sp),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: ResponsiveConstants.subtitle2,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1D2233),
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      iconColor.withValues(alpha: 0.15),
                      iconColor.withValues(alpha: 0.25),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20.r),
                  border: Border.all(
                    color: iconColor.withValues(alpha: 0.3),
                    width: 1.5,
                  ),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: ResponsiveConstants.body1,
                    fontWeight: FontWeight.bold,
                    color: iconColor,
                  ),
                ),
              ),
              SizedBox(width: 8.w),
              Icon(Icons.keyboard_arrow_down, color: Colors.grey[600]),
            ],
          ),
          children: [
            if (totalCount == 0)
              Container(
                padding: EdgeInsets.all(ResponsiveConstants.extraLargeSpace),
                child: Column(
                  children: [
                    Container(
                      padding: EdgeInsets.all(20.sp),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 40.sp, color: Colors.grey[400]),
                    ),
                    SizedBox(height: ResponsiveConstants.mediumSpace),
                    Text(
                      emptyMessage,
                      style: TextStyle(
                        color: Colors.grey[600],
                        fontSize: ResponsiveConstants.body2,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              SizedBox(height: ResponsiveConstants.tinySpace),
              ...reservations.map(
                (reservation) => Padding(
                  padding: EdgeInsets.only(
                    bottom: ResponsiveConstants.smallSpace,
                  ),
                  child: ReservationCard(
                    reservation: reservation,
                    onTap: () => _showReservationDetails(reservation),
                    onCancel: () => _cancelReservation(reservation),
                    onDelete: () => _deleteReservation(reservation),
                  ),
                ),
              ),
              ...tourReservations.map(
                (tourReservation) => Padding(
                  padding: EdgeInsets.only(
                    bottom: ResponsiveConstants.smallSpace,
                  ),
                  child: TourReservationCard(
                    reservation: tourReservation,
                    onTap: () => _showTourReservationDetails(tourReservation),
                    onCancel: () => _cancelTourReservation(tourReservation),
                    onDelete: () =>
                        _deleteTourReservationPermanently(tourReservation),
                  ),
                ),
              ),
              ...activityRegistrations.map(
                (activityRegistration) => Padding(
                  padding: EdgeInsets.only(
                    bottom: ResponsiveConstants.smallSpace,
                  ),
                  child: ActivityRegistrationCard(
                    registration: activityRegistration,
                    onTap: () =>
                        _showActivityRegistrationDetails(activityRegistration),
                    onCancel: () => _deleteActivityRegistration(
                      activityRegistration,
                      isCancel: true,
                    ),
                    onDelete: () =>
                        _deleteActivityRegistration(activityRegistration),
                  ),
                ),
              ),
              SizedBox(height: ResponsiveConstants.tinySpace),
            ],
          ],
        ),
      ),
    );
  }

  void _showReservationDetails(Reservation reservation) {
    showReservationDetailsSheet(
      context,
      reservation,
      onCancel: () => _cancelReservation(reservation),
      onDelete: () => _deleteReservation(reservation),
    );
  }

  Future<void> _cancelReservation(Reservation reservation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.reservationsCancelTitle),
        content: Text(
          AppLocalizations.of(
            context,
          )!.reservationsCancelConfirm(reservation.confirmationNumber),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppLocalizations.of(context)!.reservationsNo),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(AppLocalizations.of(context)!.reservationsYesCancel),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final response = await _reservationService.cancelReservation(
        reservation.confirmationNumber,
      );

      if (mounted) {
        if (response.isSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${response.message ?? AppLocalizations.of(context)!.reservationsCancelled}',
              ),
              backgroundColor: Colors.green,
            ),
          );
          _loadReservations(); // Recharger la liste
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                response.message ??
                    AppLocalizations.of(context)!.reservationsCancelError,
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteReservation(Reservation reservation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.reservationsDeleteTitle),
        content: Text(
          AppLocalizations.of(
            context,
          )!.reservationsDeleteConfirmation(reservation.confirmationNumber),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppLocalizations.of(context)!.reservationsCancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(
              AppLocalizations.of(context)!.reservationsDeleteConfirmButton,
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final response = await _reservationService.deleteReservation(
        reservation.confirmationNumber,
      );

      if (mounted) {
        if (response.isSuccess) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                response.message ??
                    AppLocalizations.of(context)!.reservationsDeleted,
              ),
              backgroundColor: Colors.green,
            ),
          );
          _loadReservations(); // Recharger la liste
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                response.message ??
                    AppLocalizations.of(context)!.reservationsDeleteError,
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  // Méthodes pour les réservations de tours
  void _showTourReservationDetails(TourReservation reservation) {
    showTourReservationDetailsSheet(
      context,
      reservation,
      onCancel: () => _cancelTourReservation(reservation),
      onDelete: () => _deleteTourReservationPermanently(reservation),
    );
  }

  Future<void> _cancelTourReservation(TourReservation reservation) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.reservationsCancelTitle),
        content: Text(
          AppLocalizations.of(
            context,
          )!.reservationsTourCancelConfirm(reservation.id.toString()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppLocalizations.of(context)!.reservationsNo),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(AppLocalizations.of(context)!.reservationsYesCancel),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final response = await _tourService.cancelReservation(reservation.id);

        if (mounted) {
          if (response.success) {
            final message = response.message;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message), backgroundColor: Colors.green),
            );
            _loadReservations(); // Recharger la liste
          } else {
            final message = response.message;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(message), backgroundColor: Colors.red),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.reservationsError(e.toString()),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Future<void> _deleteTourReservationPermanently(
    TourReservation reservation,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context)!.reservationsDeleteTitle),
        content: Text(
          AppLocalizations.of(
            context,
          )!.reservationsTourDeleteConfirm(reservation.id.toString()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppLocalizations.of(context)!.reservationsNo),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(AppLocalizations.of(context)!.reservationsYesDelete),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final success = await _tourService.deleteReservationPermanently(
          reservationId: reservation.id,
        );

        if (mounted) {
          if (success) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!.reservationsDeleted,
                ),
                backgroundColor: Colors.green,
              ),
            );
            _loadReservations(); // Recharger la liste
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  AppLocalizations.of(context)!.reservationsDeleteError,
                ),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.reservationsError(e.toString()),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  // Méthodes pour les inscriptions aux activités
  void _showActivityRegistrationDetails(ActivityRegistration registration) {
    showActivityRegistrationDetailsSheet(
      context,
      registration,
      onCancel: () => _deleteActivityRegistration(registration, isCancel: true),
      onDelete: () => _deleteActivityRegistration(registration),
    );
  }

  Future<void> _deleteActivityRegistration(
    ActivityRegistration registration, {
    bool isCancel = false,
  }) async {
    final title = isCancel
        ? AppLocalizations.of(context)!.reservationsRegistrationCancelTitle
        : AppLocalizations.of(context)!.reservationsRegistrationDeleteTitle;
    final content = isCancel
        ? AppLocalizations.of(context)!.reservationsRegistrationCancelConfirm
        : AppLocalizations.of(
            context,
          )!.reservationsRegistrationDeleteConfirm(registration.id.toString());
    final confirmText = isCancel
        ? AppLocalizations.of(context)!.reservationsYesCancel
        : AppLocalizations.of(context)!.reservationsYesDelete;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(content),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(AppLocalizations.of(context)!.reservationsNo),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: Text(confirmText),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        bool success;
        if (isCancel) {
          success = await _activityService.cancelRegistration(
            registrationId: registration.id,
          );
        } else {
          success = await _activityService.deleteRegistrationPermanently(
            registrationId: registration.id,
          );
        }

        if (mounted) {
          if (success) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isCancel
                      ? AppLocalizations.of(
                          context,
                        )!.reservationsRegistrationCancelled
                      : AppLocalizations.of(
                          context,
                        )!.reservationsRegistrationDeleted,
                ),
                backgroundColor: Colors.green,
              ),
            );
            _loadReservations(); // Recharger la liste
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  isCancel
                      ? AppLocalizations.of(
                          context,
                        )!.reservationsRegistrationCancelError
                      : AppLocalizations.of(
                          context,
                        )!.reservationsRegistrationDeleteError,
                ),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                AppLocalizations.of(context)!.reservationsError(e.toString()),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }
}
