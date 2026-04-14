# Pistes d'amélioration — Visit Djibouti

Document généré le 12 avril 2026. Basé sur un audit complet du code source.

---

## 🔴 Priorité HAUTE

### 1. Bouton "Partager" vide
- **Fichier** : `lib/presentation/pages/tour_detail_page.dart:1402`
- **Problème** : La méthode `_shareTour()` est vide. Le bouton existe mais ne fait rien.
- **Fix** : Intégrer le package `share_plus` pour partager via le système natif.

### 2. Notifications push sans navigation
- **Fichier** : `lib/core/services/fcm_service.dart:230, 247, 268`
- **Problème** : 3 TODOs non implémentés. Les notifications arrivent mais ne redirigent vers aucune page (POI, Event, Tour).
- **Fix** : Implémenter le deep linking depuis les payloads de notification.

### 3. Dialogs "connexion requise" sans navigation
- **Fichiers** : `lib/presentation/widgets/reviews_section.dart:197`, `lib/presentation/widgets/contact_operator_button.dart:148`
- **Problème** : Le dialog s'affiche mais le bouton "Se connecter" ne navigue nulle part.
- **Fix** : Ajouter `Navigator.pushNamed(context, '/login')` dans les callbacks.

### 4. Statistiques profil cachées
- **Fichier** : `lib/presentation/pages/profile_page.dart:112, 330-352`
- **Problème** : Les cartes de stats (réservations, avis, lieux visités) sont entièrement commentées avec TODO.
- **Fix** : Décommenter et connecter aux données réelles de l'API.

### 5. Bouton "View Details" sur la carte ne navigue pas
- **Fichier** : `lib/presentation/pages/map_page.dart:778`
- **Problème** : `_navigateToContentDetail()` affiche un SnackBar au lieu de naviguer. *(Fix partiel appliqué le 12/04/2026 puis écrasé par git reset)*
- **Fix** : Appeler `_poiService.getPoiById(content.id)` puis naviguer vers `PoiDetailPage`.

---

## 🟠 Priorité MOYENNE

### 6. Traduction des événements non implémentée
- **Fichier** : `lib/core/services/translation_service.dart:278`
- **Problème** : Les POIs sont traduits correctement, mais les Events retournent l'objet original sans traduction.

### 7. 555+ `print()` en production
- **Problème** : Pas de système de logs filtrable. Verbosité excessive en prod, potentielle fuite d'informations sensibles.
- **Fix** : Créer un `LogService` avec niveaux configurables (debug/info/error).

### 8. Pull-to-refresh manquant
- **Fichiers** : `tours_page.dart`, `activities_page.dart`, `region_page.dart`
- **Problème** : Seules `home_page` et `discover_page` ont un `RefreshIndicator`.

### 9. Pagination events absente
- **Fichier** : `lib/presentation/pages/events_page.dart`
- **Problème** : Les events se chargent tous d'un coup. `discover_page` a un infinite scroll mais pas `events_page`.

### 10. Skeleton loaders absents
- **Problème** : Juste un `CircularProgressIndicator` basique partout. Pas de shimmer/skeleton pour le contenu en cours de chargement.

### 11. Filtre par type sur la carte non fonctionnel
- **Fichier** : `lib/presentation/pages/map_page.dart:40`
- **Problème** : `_showAllContent` est hardcodé à `true`. Aucun bouton visible pour filtrer POI / Event / Activity / Tour sur la carte.

---

## 🟡 Priorité BASSE

### 12. Aucun deep linking configuré
- **Fichiers** : `android/app/src/main/AndroidManifest.xml`, `ios/Runner/Info.plist`
- **Problème** : Impossible de partager un lien vers un POI/event qui ouvre l'app directement.
- **Fix** : Configurer un URL scheme + package `app_links`.

### 13. Aucune recherche globale
- **Problème** : La recherche est cloisonnée par page. Pas de recherche unifiée sur tous les contenus (POIs + Events + Activities + Tours).

### 14. Bouton "Partager" commenté dans POI detail
- **Fichier** : `lib/presentation/pages/poi_detail_page.dart:~770`
- **Problème** : Le code de partage existe mais est commenté.

### 15. Aucune demande d'avis in-app
- **Problème** : Pas de package `in_app_review`. Les utilisateurs ne peuvent pas noter l'app sans la quitter.

### 16. Aucun écran d'onboarding au premier lancement
- **Problème** : L'app s'ouvre directement sur le home sans tutoriel pour les nouveaux utilisateurs.

### 17. Aucun prompt de conversion pour les utilisateurs anonymes
- **Problème** : Pas de déclencheur intelligent (ex : après 3 favoris, avant une réservation) pour encourager l'inscription.

### 18. Accessibilité absente
- **Problème** : Zéro widget `Semantics`. Pas de support lecteur d'écran. Taille de texte système ignorée.

### 19. Textes de validation codés en dur
- **Fichier** : `lib/presentation/widgets/contact_operator_modal.dart:122`
- **Problème** : Messages de validation en français hardcodés au lieu d'utiliser les fichiers ARB de localisation.

---

## ⚙️ Gestion d'état — Problème structurel

### Situation actuelle : Hybride et incohérente

| Approche | Utilisation | Problème |
|---|---|---|
| `setState` manuel | 33 `StatefulWidget` | Code dupliqué, risque crash après dispose |
| `ChangeNotifier` | `LocalizationService` uniquement | Pas généralisé |
| `StreamController` | `FavoritesService`, `ConnectivityService` | Verbeux, `StreamBuilder` partout |
| **Riverpod** | `password_reset_provider.dart` seulement | Installé mais quasi inutilisé |

### Problèmes concrets
- Données incohérentes entre pages (favori ajouté dans detail → home pas mis à jour)
- `setState` dans des callbacks async sans vérification `mounted` → risque de crash
- Logique dupliquée : chaque page gère ses propres `_isLoading`, `_hasError`, `_isFavorited`

### Recommandation : Migrer vers Riverpod complet
Riverpod est déjà installé. Créer une structure de providers :
```
lib/providers/
  ├── poi_provider.dart
  ├── favorites_provider.dart
  ├── events_provider.dart
  └── auth_provider.dart
```
Passer de `StatefulWidget + setState` à `ConsumerWidget + ref.watch()`.

---

*Total : 19 améliorations identifiées — 5 Haute priorité, 6 Moyenne, 8 Basse*
