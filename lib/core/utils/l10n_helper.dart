import 'package:flutter/widgets.dart';

import '../../generated/l10n/app_localizations.dart';
import '../services/localization_service.dart';

/// Traductions de la langue courante, avec ou sans [BuildContext].
///
/// Utile hors de l'arbre de widgets (services, `RetryHelper`) et dans les
/// écrans construits sans les délégués de localisation (écran de crash de
/// `ErrorWidget.builder`).
AppLocalizations currentL10n([BuildContext? context]) {
  final fromContext = context != null ? AppLocalizations.of(context) : null;
  return fromContext ??
      lookupAppLocalizations(LocalizationService().currentLocale);
}
