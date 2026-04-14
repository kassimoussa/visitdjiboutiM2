import 'package:in_app_review/in_app_review.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service pour demander un avis in-app au bon moment.
/// Règles : au moins 3 actions significatives, jamais plus d'une fois par 30 jours.
class InAppReviewService {
  static final InAppReviewService _instance = InAppReviewService._internal();
  factory InAppReviewService() => _instance;
  InAppReviewService._internal();

  static const String _keyActionCount = 'review_action_count';
  static const String _keyLastRequested = 'review_last_requested_ms';
  static const int _minActionsRequired = 3;
  static const int _cooldownDays = 30;

  final InAppReview _inAppReview = InAppReview.instance;

  /// Appeler après chaque action significative (favori, réservation, avis posté).
  /// Lance la demande d'avis si les conditions sont remplies.
  Future<void> onSignificantAction() async {
    final prefs = await SharedPreferences.getInstance();

    final count = (prefs.getInt(_keyActionCount) ?? 0) + 1;
    await prefs.setInt(_keyActionCount, count);

    if (count < _minActionsRequired) return;

    final lastMs = prefs.getInt(_keyLastRequested) ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final daysSinceLast = (now - lastMs) / (1000 * 60 * 60 * 24);

    if (lastMs != 0 && daysSinceLast < _cooldownDays) return;

    final available = await _inAppReview.isAvailable();
    if (!available) return;

    await prefs.setInt(_keyLastRequested, now);
    await prefs.setInt(_keyActionCount, 0);
    await _inAppReview.requestReview();
  }
}
