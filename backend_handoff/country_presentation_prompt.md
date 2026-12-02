Tu travailles sur l'API Laravel de l'application mobile Flutter « Visit Djibouti » (base `/api`). Tout se passe côté back-end : ne touche pas à l'app mobile.

## Contexte

L'API suit déjà ces conventions :
- enveloppe de réponse `{"success": true, "data": {...}}` (et `{"success": false, "message": "..."}` en cas d'erreur) ;
- traduction **côté serveur** selon l'en-tête `Accept-Language` (`fr`, `en` ou `ar`, valeur simple sans région ; `fr` par défaut) ;
- les GET publics fonctionnent avec ou sans jeton (l'app envoie un jeton anonyme) ;
- les images passent par la médiathèque existante, qui produit `url` (original), `thumbnail_url` (~400 px, WebP) et `medium_url` (~1200 px, WebP).

**L'endpoint `GET /api/practical-info` (écran « Infos pratiques ») existe déjà : lis son implémentation en premier** (migrations, modèles, seeder, ressource d'API, administration, tests, documentation) et **reproduis la même architecture** pour cette nouvelle fonctionnalité. Ne modifie pas `practical-info` ni les autres endpoints.

## Objectif

Créer `GET /api/country-presentation`, qui fournit le contenu de l'écran « Présentation du pays » de l'app. Aujourd'hui ce contenu est écrit en dur dans l'app (textes dans des fichiers de traduction, photos chargées directement depuis Wikimedia Commons). On le déplace côté serveur pour qu'il soit modifiable dans l'administration, traduit côté serveur, et que les photos soient hébergées chez nous (Wikimedia limite les chargements directs avec des erreurs 429).

## Ce que l'écran affiche

1. **Carte sur l'accueil** : photo, titre, sous-titre, court texte d'accroche, bouton « Voir tout ».
2. **Page dédiée** :
   - en-tête avec la photo principale, un titre et un sous-titre ;
   - « Djibouti en chiffres » : une grille de 6 chiffres clés (icône, valeur, libellé) ;
   - 6 sections de texte (icône, titre, texte) ; 4 d'entre elles ont 1 ou 2 photos ;
   - « Crédits photos » : pour chaque photo, auteur, licence et lien vers la page d'origine (obligation des licences CC BY / CC BY-SA : l'auteur et la licence doivent toujours être fournis avec la photo).

## Contrat de l'API

`GET /api/country-presentation`, public, sans jeton obligatoire, traduit selon `Accept-Language`.

```json
{
  "success": true,
  "data": {
    "country_presentation": {
      "updated_at": "2026-12-02T10:00:00Z",
      "card": {
        "title": "Découvrir Djibouti",
        "subtitle": "Présentation du pays",
        "teaser": "Lacs salés, îles volcaniques, sites de plongée…",
        "photo": { "id": 1, "slug": "hero", "url": "https://…/original.jpg", "thumbnail_url": "https://…/t.webp", "medium_url": "https://…/m.webp", "author": "Clovis conchou", "license": "CC BY-SA 4.0", "source_url": "https://commons.wikimedia.org/wiki/File:Observatoire,_Djibouti.jpg" }
      },
      "hero": {
        "title": "République de Djibouti",
        "subtitle": "Indépendante depuis le 27 juin 1977",
        "photo": { "…": "même forme que ci-dessus" }
      },
      "facts_title": "Djibouti en chiffres",
      "facts": [
        { "slug": "area", "icon": "area", "label": "Superficie", "value": "23 200 km²" }
      ],
      "sections": [
        {
          "slug": "lakes-and-islands",
          "icon": "water",
          "title": "Lacs et îles",
          "body": "Texte complet de la section…",
          "photos": [ { "…": "photo" }, { "…": "photo" } ]
        }
      ],
      "credits": {
        "title": "Crédits photos",
        "source": "Photos : Wikimedia Commons",
        "items": [ { "…": "photo, une fois chacune, dans l'ordre d'affichage" } ]
      }
    }
  }
}
```

Règles du contrat :
- les champs textes sont **déjà traduits** dans la langue demandée ; si une traduction manque, reprendre le français, champ par champ ;
- `facts`, `sections` et `photos` suivent `sort_order` ; seuls les éléments **actifs** sont renvoyés ;
- `photos` d'une section peut être vide (`[]`) ; `card.photo` et `hero.photo` sont obligatoires ;
- une photo contient toujours `id`, `slug`, `url`, `thumbnail_url`, `medium_url`, `author`, `license`, `source_url`, avec des **URL absolues** ;
- `credits.items` = les photos distinctes de l'écran (carte, en-tête, sections), sans doublon, dans l'ordre d'affichage ;
- `icon` est une clé parmi : `area`, `coast`, `borders`, `regions`, `highest`, `lowest` (chiffres clés) et `geography`, `admin`, `relief`, `water`, `climate`, `coast`, `info` (sections). L'app associe chaque clé à une icône et utilise `info` pour une clé inconnue. Impose cette liste dans l'administration (liste déroulante) ;
- si rien n'est configuré : `404` avec `{"success": false, "message": "..."}` ;
- en-tête `Cache-Control: public, max-age=3600` ; ajoute un `ETag` si `practical-info` le fait déjà ;
- même limitation de débit que les autres endpoints publics.

## Administration

Dans le panneau d'administration existant (le même que pour `practical-info`), permettre de modifier :
- la **carte**, l'**en-tête**, le titre des chiffres clés et les **crédits** (textes traduits fr/en/ar, photo choisie parmi les photos) ;
- les **chiffres clés** : icône, libellé, valeur (traduits), ordre, actif ;
- les **sections** : icône, titre, texte (traduits), 0 à 2 photos ordonnées, ordre, actif ;
- les **photos** : envoi d'un fichier (traité par la médiathèque existante, avec ses variantes), `slug` unique, **auteur, licence et lien source obligatoires**.

Les textes de la carte, de l'en-tête, des chiffres clés et des sections sont obligatoires en français, facultatifs en anglais et en arabe (repli sur le français).

## Données initiales et photos

Le fichier joint **`country_presentation_seed.json`** contient tout le contenu actuel, déjà traduit en fr/en/ar :
- `photos[]` : `slug`, `import_from` (URL Wikimedia), `author`, `license`, `source_url`, `sort_order` ;
- `card`, `hero` : textes `{fr,en,ar}` et `photo` (slug) ;
- `facts_title`, `facts[]`, `sections[]` (avec `photos` = liste de slugs) et `credits`.

Tu dois :
1. créer le **seeder** qui charge ce fichier. Il doit être **idempotent** (clé `slug`, pas de doublon si on le relance) et ne pas écraser les modifications faites depuis l'administration, sauf avec une option explicite (par exemple `--force`) ;
2. **télécharger les 7 photos une seule fois**, dans le seeder ou une commande artisan dédiée, et les enregistrer dans la médiathèque pour obtenir `thumbnail_url` et `medium_url`. Les URL `import_from` sont les versions de 960 px de large : pour une meilleure qualité, essaie d'abord le fichier original (retire `/thumb/` et le segment final `/960px-…` de l'URL) et garde la version de 960 px en secours. Envoie un `User-Agent` descriptif (nom de l'application et adresse de contact du projet), comme l'exige Wikimedia ;
3. ne jamais télécharger depuis Wikimedia lors d'une requête de l'API.

## Tests à écrire

Dans le style des tests de `practical-info` :
- structure complète de la réponse (clés ci-dessus, URL absolues, 4 sections avec photos, 2 sans) ;
- `Accept-Language` `fr`, `en`, `ar`, et une valeur inconnue (repli sur `fr`) ;
- repli par champ sur le français quand une traduction manque ;
- éléments inactifs absents, ordre respecté ;
- `credits.items` sans doublon ;
- accès sans jeton et avec jeton anonyme ;
- `404` quand aucun contenu n'existe ;
- seeder lancé deux fois sans doublon, et qui respecte les modifications existantes.

## Documentation et livraison

- Mets à jour la documentation de l'API utilisée par le projet (OpenAPI, collection Postman ou fichier Markdown, selon ce qui existe pour `practical-info`).
- Lance toute la suite de tests ; elle doit rester verte.
- N'ajoute aucune dépendance lourde, n'écris aucun secret dans le code ou dans les fichiers de données.
- **À la fin, réponds avec :** la liste des fichiers créés ou modifiés, les commandes à lancer sur le serveur (migrations, seeder, éventuel lien de stockage), et trois exemples de réponse complets (`curl` avec `Accept-Language: fr`, `en` et `ar`), pour que l'app mobile soit adaptée sans ambiguïté.
