import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/responsive.dart';

/// Formate une date ISO au format lisible.
/// Exemple : "2025-10-31T21:00:00.000000Z" → "31/10/2025".
/// Accepte String, DateTime ou tout objet convertible en chaîne.
String formatReservationDate(dynamic dateInput) {
  if (dateInput == null) return 'N/A';

  try {
    final DateTime date;
    if (dateInput is DateTime) {
      date = dateInput;
    } else if (dateInput is String) {
      if (dateInput.isEmpty) return 'N/A';
      date = DateTime.parse(dateInput);
    } else {
      date = DateTime.parse(dateInput.toString());
    }
    return DateFormat('dd/MM/yyyy').format(date);
  } catch (e) {
    return dateInput.toString();
  }
}

/// Formate une plage de dates. Exemple : "31/10/2025 - 07/11/2025".
/// Une seule date si le début et la fin sont le même jour.
String formatReservationDateRange(String? startDate, String? endDate) {
  if (startDate == null || endDate == null) return 'N/A';

  try {
    final start = DateTime.parse(startDate);
    final end = DateTime.parse(endDate);
    final formatter = DateFormat('dd/MM/yyyy');

    if (start.year == end.year &&
        start.month == end.month &&
        start.day == end.day) {
      return formatter.format(start);
    }
    return '${formatter.format(start)} - ${formatter.format(end)}';
  } catch (e) {
    return '$startDate - $endDate';
  }
}

/// `true` si la date est passée.
///
/// Une date avec heure (ISO complète) est comparée à maintenant ; une date
/// simple `YYYY-MM-DD` n'est passée qu'à partir du lendemain.
/// [now] est injectable pour les tests.
bool isPastReservationDate(String? dateStr, {DateTime? now}) {
  if (dateStr == null || dateStr.isEmpty) return false;
  try {
    final date = DateTime.parse(dateStr);
    final current = now ?? DateTime.now();

    if (dateStr.contains('T') || dateStr.length > 10) {
      return date.isBefore(current);
    }
    final today = DateTime(current.year, current.month, current.day);
    return DateTime(date.year, date.month, date.day).isBefore(today);
  } catch (e) {
    return false;
  }
}

/// Couleur d'un statut de réservation lieu/événement (`confirmed`, `pending`…).
Color reservationStatusColor(String status) {
  switch (status) {
    case 'confirmed':
      return Colors.green;
    case 'pending':
      return Colors.orange;
    case 'cancelled':
      return Colors.red;
    default:
      return Colors.grey;
  }
}

/// Ligne « icône  libellé : valeur » des cartes de réservation.
class ReservationInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const ReservationInfoRow(this.icon, this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: Responsive.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey[600]),
          SizedBox(width: ResponsiveConstants.smallSpace),
          Text(
            '$label: ',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: ResponsiveConstants.body2,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: ResponsiveConstants.body2,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ligne « libellé : valeur » des fiches de détail.
class ReservationDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const ReservationDetailRow(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: Responsive.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100.w,
            child: Text(
              '$label:',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: ResponsiveConstants.body2,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: ResponsiveConstants.body2,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
