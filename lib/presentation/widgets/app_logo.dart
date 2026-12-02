import 'package:flutter/material.dart';

import '../../core/utils/l10n_helper.dart';

/// Logo texte « visit djibouti » (assets/images/logo_texte*.png, généré par
/// tool/branding/make_logo.py). Seul endroit où l'image du logo est référencée
/// dans les écrans : le splash anime sa propre version Lottie.
///
/// Le logo est en largeur (environ 2,4 fois plus large que haut) : on donne sa
/// largeur, la hauteur suit.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, required this.width, this.onDark = false});

  /// Largeur affichée, en dp.
  final double width;

  /// Version pour fond sombre (« visit » en blanc, couleurs éclaircies).
  /// Sur un fond coloré moyen (bleu de l'app), préférer [AppLogoCard].
  final bool onDark;

  static const lightAsset = 'assets/images/logo_texte.png';
  static const darkAsset = 'assets/images/logo_texte_dark.png';

  @override
  Widget build(BuildContext context) {
    final title = currentL10n(context).appTitle;
    return Semantics(
      label: title,
      image: true,
      child: Image.asset(
        onDark ? darkAsset : lightAsset,
        width: width,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stackTrace) => Text(
          title,
          style: TextStyle(
            fontSize: width / 7,
            fontWeight: FontWeight.bold,
            color: onDark ? Colors.white : const Color(0xFF1D2233),
          ),
        ),
      ),
    );
  }
}

/// Logo sur une carte blanche arrondie, pour les fonds bleus (en-têtes en
/// dégradé) où le « dji » bleu du logo ne se verrait pas.
class AppLogoCard extends StatelessWidget {
  const AppLogoCard({super.key, required this.width});

  /// Largeur du logo lui-même (la carte ajoute sa marge autour).
  final double width;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: width * 0.12,
        vertical: width * 0.08,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(width * 0.12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: AppLogo(width: width),
    );
  }
}
