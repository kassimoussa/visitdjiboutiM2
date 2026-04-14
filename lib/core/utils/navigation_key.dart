import 'package:flutter/material.dart';

/// Clé globale du Navigator, utilisée pour la navigation hors contexte
/// (ex : notifications push FCM, deep links).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
