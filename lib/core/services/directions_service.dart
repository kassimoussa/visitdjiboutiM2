import 'package:url_launcher/url_launcher.dart';

/// Itinéraires : délégués à l'application Google Maps (ou au navigateur
/// si l'app n'est pas installée). Aucune clé API n'est nécessaire.
class DirectionsService {
  static final DirectionsService _instance = DirectionsService._internal();
  factory DirectionsService() => _instance;
  DirectionsService._internal();

  /// Ouvre Google Maps avec l'itinéraire depuis la position actuelle
  /// jusqu'à la destination. Retourne false si rien n'a pu être ouvert.
  Future<bool> openGoogleMapsDirections({
    required double latitude,
    required double longitude,
  }) async {
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': '$latitude,$longitude',
      'travelmode': 'driving',
    });

    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
