import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:vd_gem/core/services/location_service.dart';

/// Faux plugin de localisation : permission accordée, mais aucun signal GPS.
/// Reproduit le simulateur sans position simulée (ou un téléphone en intérieur) :
/// la vraie implémentation iOS ignore l'erreur « position indisponible » et
/// attend indéfiniment, sauf si une limite de temps est demandée.
class _NoSignalGeolocator extends GeolocatorPlatform
    with MockPlatformInterfaceMixin {
  Duration? requestedTimeLimit;
  Position? lastKnown;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    requestedTimeLimit = locationSettings?.timeLimit;
    // Comme le plugin réel : sans limite de temps, la requête ne se termine jamais.
    final never = Completer<Position>().future;
    final limit = locationSettings?.timeLimit;
    return limit == null ? never : never.timeout(limit);
  }

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => lastKnown;
}

Position _position(double latitude, double longitude) => Position(
  latitude: latitude,
  longitude: longitude,
  timestamp: DateTime(2026, 11, 30),
  accuracy: 10,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

const _short = Duration(milliseconds: 100);

void main() {
  late _NoSignalGeolocator geolocator;

  setUp(() {
    geolocator = _NoSignalGeolocator();
    GeolocatorPlatform.instance = geolocator;
  });

  group('LocationService sans signal GPS', () {
    test('demande une limite de temps finie (sinon le bouton tourne sans fin)', () async {
      await LocationService().getCurrentPosition(timeout: _short);

      expect(geolocator.requestedTimeLimit, _short);

      // Délai par défaut : fini et raisonnable
      expect(LocationService.positionTimeout, greaterThan(Duration.zero));
      expect(LocationService.positionTimeout, lessThanOrEqualTo(const Duration(seconds: 30)));
    });

    test('retourne null au lieu de rester bloqué, sans dernière position connue', () async {
      final position = await LocationService()
          .getCurrentPosition(timeout: _short)
          .timeout(
            const Duration(seconds: 5),
            onTimeout: () => fail('getCurrentPosition ne se termine pas'),
          );

      expect(position, isNull);
    });

    test('se rabat sur la dernière position connue', () async {
      geolocator.lastKnown = _position(11.5886, 43.1450);

      final position = await LocationService().getCurrentPosition(timeout: _short);

      expect(position?.latitude, 11.5886);
      expect(position?.longitude, 43.1450);
    });
  });
}
