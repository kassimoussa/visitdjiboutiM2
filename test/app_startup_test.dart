import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:vd_gem/core/services/app_startup.dart';

/// Le démarrage ne doit jamais rester bloqué par le réseau : chaque étape est
/// bornée dans le temps et n'élève jamais d'exception.
void main() {
  group('AppStartup.initializeUser', () {
    test('retourne true quand l\'utilisateur est prêt', () async {
      final ready = await AppStartup.initializeUser(initializer: () async => true);
      expect(ready, isTrue);
    });

    test('retourne false quand l\'initialisation échoue', () async {
      final ready = await AppStartup.initializeUser(initializer: () async => false);
      expect(ready, isFalse);
    });

    test('absorbe une exception au lieu de la propager', () async {
      final ready = await AppStartup.initializeUser(
        initializer: () async => throw Exception('réseau indisponible'),
      );
      expect(ready, isFalse);
    });

    test('ne bloque pas au-delà du délai maximum (réseau qui ne répond pas)',
        () async {
      final never = Completer<bool>(); // simule une requête qui ne finit jamais
      final stopwatch = Stopwatch()..start();

      final ready = await AppStartup.initializeUser(
        initializer: () => never.future,
        timeout: const Duration(milliseconds: 150),
      );
      stopwatch.stop();

      expect(ready, isFalse);
      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
    });

    test('le délai par défaut est borné (moins de 10 s)', () {
      expect(AppStartup.userTimeout, lessThan(const Duration(seconds: 10)));
      expect(AppStartup.favoritesTimeout, lessThan(const Duration(seconds: 5)));
    });
  });

  group('AppStartup.syncFavorites', () {
    test('termine normalement quand la synchro réussit', () async {
      var called = false;
      await AppStartup.syncFavorites(sync: () async => called = true);
      expect(called, isTrue);
    });

    test('absorbe une exception', () async {
      await expectLater(
        AppStartup.syncFavorites(sync: () async => throw Exception('500')),
        completes,
      );
    });

    test('ne bloque pas au-delà du délai maximum', () async {
      final never = Completer<void>();
      final stopwatch = Stopwatch()..start();

      await AppStartup.syncFavorites(
        sync: () => never.future,
        timeout: const Duration(milliseconds: 150),
      );
      stopwatch.stop();

      expect(stopwatch.elapsed, lessThan(const Duration(seconds: 2)));
    });
  });
}
