import 'package:flutter/foundation.dart';

/// Log de développement : affiché uniquement en mode debug.
///
/// En release (et en profile), rien n'est écrit : les logs Android/iOS sont
/// lisibles par d'autres outils (`adb logcat`, console Xcode) et ne doivent
/// jamais contenir de tokens, d'identifiants ou de données personnelles.
///
/// Utiliser cette fonction à la place de `print()` / `debugPrint()`.
void logDebug(Object? message) {
  if (kDebugMode) {
    debugPrint(message?.toString());
  }
}
