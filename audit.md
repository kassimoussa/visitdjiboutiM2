# Audit de Visit Djibouti

> **Audit réalisé le :** 29 novembre 2026
> **Dernière mise à jour :** 30 novembre 2026

## Bilan

L'application est riche en fonctionnalités : POI, événements, activités, tours, réservations, avis, carte, mode hors ligne et 3 langues. Elle n'est cependant **pas prête pour la production** :

- deux problèmes de sécurité bloquent encore la publication (HTTP en clair, logs qui exposent les tokens) ;
- la qualité du code est moyenne ;
- il n'y a aucun test automatisé.

**Taille du projet :** 163 fichiers Dart, environ 62 000 lignes, dont environ 14 000 générées pour les traductions.

**Analyse statique (`flutter analyze`) au moment de l'audit :** 0 erreur, 95 warnings, environ 220 infos.

---

## Tableau de suivi

| # | Sujet | Priorité | Statut |
| --- | --- | --- | --- |
| 1 | Clé Google en clair dans le dépôt | 🔴 Critique | 🟡 Partiel : clé retirée du code, **reste à la révoquer** |
| 2 | API en HTTP non chiffré | 🔴 Critique | ⬜ À faire |
| 3 | Logs qui exposent les tokens en release | 🔴 Critique | ✅ Fait |
| 4 | Démarrage bloquant (réseau avant `runApp`) | 🟠 Important | ⬜ À faire |
| 5 | Aucune remontée des erreurs (Crashlytics) | 🟠 Important | ⬜ À faire |
| 6 | Permission de localisation en arrière-plan | 🟠 Important | ⬜ À faire |
| 7 | Aucun test automatisé | 🟠 Important | ⬜ À faire |
| 8 | Migration de la carte : MapLibre + OpenFreeMap | Amélioration | ✅ Fait |
| 9 | Mise à jour de Gradle / AGP / Kotlin | Bloquant build | ✅ Fait, build debug réussi |
| 10 | Migration vers le Built-in Kotlin (AGP 9) | Maintenance | ✅ Fait, **migration du stockage sécurisé à tester** |
| — | Qualité du code (voir la section dédiée) | 🟡 Moyen | ⬜ À faire |
| — | Hygiène du projet (voir la section dédiée) | 🔵 Faible | 🟡 Partiel |

**Légende :** ✅ fait · 🟡 partiel ou en cours · ⬜ à faire

---

## ✅ Ce qui a été fait

### Migration de la carte vers MapLibre + OpenFreeMap

Google Maps et la Directions API sont remplacés. Il n'y a plus **aucune clé API pour la carte**.

- **Bibliothèque :** `maplibre_gl` (SDK natif MapLibre) avec les tuiles vectorielles OpenFreeMap, style `liberty`. C'est gratuit, sans clé, et l'usage en production est autorisé.
- **Page carte** ([map_page.dart](lib/presentation/pages/map_page.dart)) :
  - Les lieux sont regroupés nativement par MapLibre ; le regroupement s'arrête au-delà du zoom 16.
  - Toucher un groupe zoome dessus ; toucher un lieu ouvre sa fiche.
  - Les icônes gardent leurs couleurs par catégorie.
  - Le point bleu de position est géré nativement par MapLibre.
- **Mini-cartes** des fiches POI et événement : [map_location_preview.dart](lib/presentation/widgets/map_location_preview.dart).
- **Itinéraires :** il n'y a plus de calcul ni de tracé dans l'app. Le bouton ouvre l'**app Google Maps**, ou le navigateur si l'app n'est pas installée, avec un lien qui ne demande pas de clé ([directions_service.dart](lib/core/services/directions_service.dart)).
- **Configuration centralisée :** [map_config.dart](lib/core/config/map_config.dart).
- **Paquets retirés :** `google_maps_flutter`, `google_maps_cluster_manager`, `flutter_polyline_points`.
- **iOS :** la version minimale passe de 14.0 à **15.5**, parce que `maplibre_gl` l'exige.
- **Documentation :** les sections Maps de `CLAUDE.md` sont mises à jour.

### Clés Google retirées du code (point 1, partiel)

- La clé Directions API en dur dans `directions_service.dart` est supprimée.
- La clé par défaut en dur dans `AppDelegate.swift` est supprimée, ainsi que l'initialisation `GMSServices`.
- `ios/Runner/keys.plist` est supprimé du dépôt.
- La clé Maps est retirée du manifest Android, de `build.gradle.kts` et de `local.properties.example`.

### Mise à jour de la chaîne de build Android

Flutter 3.50 exige Gradle 9.3.1 ou plus. Le projet était en 8.12, donc **le build Android était cassé**.

| Élément | Avant | Après |
| --- | --- | --- |
| Gradle | 8.12 | **9.5.0** |
| Android Gradle Plugin | 8.7.3 | **9.3.1** |
| Kotlin Gradle Plugin | 2.1.0 | **2.4.20** |
| Java (source / cible) | 11 | **17** |
| `desugar_jdk_libs` | 2.0.4 | **2.1.5** |

- Le bloc `kotlinOptions`, qui provoque une erreur à partir de Kotlin 2.2, est remplacé par `kotlin { compilerOptions { … } }`.
- Le build debug (`flutter build apk --debug`) **réussit** le 30/11/2026. Il ne produit que des avertissements : options Java obsolètes et API dépréciées dans des plugins tiers.

### Migration vers le Built-in Kotlin d'AGP 9

AGP 9 compile le Kotlin lui-même. Le plugin `kotlin-android` n'est plus nécessaire, et une future version de Flutter refusera de construire les projets qui l'utilisent encore.

- **App :**
  - `id("kotlin-android")` est retiré de `app/build.gradle.kts` ;
  - `android.builtInKotlin=false` est retiré de `gradle.properties` ;
  - la déclaration Kotlin 2.4.20 reste dans `settings.gradle.kts` (`apply false`), seulement pour fixer la version de Kotlin.
- **Plugins mis à jour** pour qu'ils n'appliquent plus l'ancien plugin Kotlin :

| Plugin | Avant | Après |
| --- | --- | --- |
| `device_info_plus` | 10.1 | **13.3** |
| `package_info_plus` | 8.3 | **10.2** |
| `share_plus` | 12.0 | **13.3** (`Share.share`, déprécié, remplacé par `SharePlus.instance.share`) |
| `shared_preferences` / `_android` | 2.5.3 / 2.4.11 | **2.5.6 / 2.5.5** |
| `flutter_secure_storage` | 9.2 | **10.3** (imposé par `device_info_plus` 13) |

- **Résultat :** le build debug réussit, sans aucun avertissement lié à Kotlin.
- `android.newDsl=false` est conservé : c'est un autre réglage, que certains plugins peuvent encore exiger.

> ⚠️ **Stockage sécurisé (tokens) :** avec `flutter_secure_storage` 10, Android change d'algorithme de chiffrement. Les données existantes sont migrées automatiquement au premier lancement, et `migrateWithBackup: true` est activé dans `anonymous_auth_service.dart` pour garder une copie pendant la migration. **Ne pas passer en v11** avant que tous les utilisateurs aient ouvert une version avec la v10 : la v11 ne sait plus lire les anciennes données.

---

## 🔴 Critique : à corriger avant toute publication

### 1. Clé Google en clair dans le dépôt git — 🟡 partiel

**Constat initial**

- `directions_service.dart:17` contenait la clé Directions API en dur, présente dans l'historique depuis le commit `1b2e150`.
- La même clé était dans `ios/Runner/keys.plist`, suivi par git, et en valeur par défaut dans `AppDelegate.swift`.
- **Conséquence :** n'importe qui peut utiliser cette clé, et c'est votre compte qui est facturé.

**Reste à faire**

- [ ] **Révoquer la clé** dans la console Google Cloud. Elle reste lisible dans l'historique git, même après sa suppression du code.
- [ ] Restreindre la clé Firebase (`google-services.json`, `firebase_options.dart`) par package Android, bundle iOS et API autorisées. Cette clé est publique par conception, ce n'est pas une fuite.
- [ ] Nettoyer le `.gitignore` : la ligne `ios/Flutter/keys.plist` ne sert plus à rien.

### 2. Toute l'API passe en HTTP non chiffré — ⬜ à faire

**Constat**

- [api_constants.dart:2](lib/core/api/api_constants.dart#L2) pointe vers `http://91.134.241.240/api`, une IP brute sans TLS.
- Les tokens Bearer, les mots de passe, les OTP et les données de réservation (nom, téléphone, email) circulent en clair et peuvent être interceptés sur un Wi-Fi public.

**À faire**

- [ ] Mettre un nom de domaine avec HTTPS (Let's Encrypt suffit).
- [ ] Mettre à jour `baseUrl`, ainsi que l'URL des logos dans `tour_operator.dart:97`.
- [ ] Corriger l'URL d'API indiquée dans `CLAUDE.md`, qui mentionne encore `197.241.32.130:8080`.

### 3. Les logs exposent les tokens en release — ✅ fait

**Constat initial**

- `api_client.dart` affichait tous les headers, `Authorization: Bearer …` compris.
- Le `LogInterceptor` affichait aussi les corps des requêtes et des réponses : mots de passe au login, données personnelles.
- Il y avait 98 `print()` en tout, toujours actifs en release, donc lisibles avec `adb logcat`. Ils exposaient aussi l'identifiant anonyme, les données de réservation et la réponse au token FCM.

**Corrections (30/11/2026)**

- [x] **Logger de développement** [app_logger.dart](lib/core/utils/app_logger.dart) : `logDebug()` n'écrit rien en release ni en profile. Les 98 `print()` de 10 fichiers sont remplacés.
- [x] **Client API** ([api_client.dart](lib/core/api/api_client.dart)) :
  - les headers ne sont plus jamais affichés ;
  - le `LogInterceptor` (corps des requêtes et réponses, sans les headers) n'est activé qu'en debug ;
  - les erreurs n'affichent plus que le code HTTP, le chemin et le message ;
  - la réponse à l'envoi du token FCM n'est plus affichée.
- [x] **Filet de sécurité** dans [main.dart](lib/main.dart) : la `ZoneSpecification` de `runZonedGuarded` ignore tout `print()` en release, y compris ceux des plugins.
- [x] Plus aucun avertissement `avoid_print` (il y en avait 99).

**Règle pour la suite :** toujours utiliser `logDebug()`, et ne jamais logger un header, un token, un mot de passe ou un corps de requête hors de `kDebugMode`.

---

## 🟠 Important

### 4. Démarrage lent, voire bloqué hors ligne — ⬜ à faire

- [main.dart:79-101](lib/main.dart#L79-L101) attend plusieurs étapes avant `runApp` : Firebase, création de l'utilisateur anonyme (appel réseau), synchronisation des favoris (appel réseau) et initialisation FCM.
- Avec une connexion mauvaise ou absente, l'utilisateur reste **au moins 5 à 10 secondes** sur l'écran natif, ce qui contredit l'objectif « 0 % de friction ».
- [ ] Lancer `runApp` tout de suite et faire ces initialisations sans bloquer, par exemple depuis `SplashPage`.

### 5. Les erreurs en production ne sont enregistrées nulle part — ⬜ à faire

- Le handler de `runZonedGuarded` est vide, et `FlutterError.onError` se contente d'écrire dans la console.
- [ ] Ajouter **Firebase Crashlytics**. Firebase est déjà intégré, l'ajout est simple.

### 6. Risque de rejet sur le Play Store et l'App Store — ⬜ à faire

- La permission `ACCESS_BACKGROUND_LOCATION` est déclarée, mais l'app ne suit pas la position en arrière-plan. Google exige une justification et une vidéo pour cette permission ; sans usage réel, la soumission sera rejetée.
- Même problème côté iOS avec `NSLocationAlwaysAndWhenInUseUsageDescription`.
- [ ] Supprimer ces deux déclarations.

### 7. Aucun test automatisé — ⬜ à faire

- [test/widget_test.dart](test/widget_test.dart) est le test « compteur » du template Flutter. Il échoue, car l'app n'a pas de bouton `+`.
- [ ] Remplacer ce test par de vrais tests.
- [ ] Écrire en priorité des tests unitaires pour les services : cache, auth, retry, favoris.

---

## 🟡 Qualité du code et maintenabilité — ⬜ à faire

| Problème | Détail |
| --- | --- |
| **Fichiers trop gros** | `reservations_page.dart` fait 2032 lignes ; `event_detail`, `poi_detail` et `activity_detail` font 1500 à 1700 lignes chacune. Il faut les découper en widgets. |
| **Duplication** | Les pages détail des POI, événements, activités et tours ont la même structure, de même que 4 formulaires de réservation. Un composant générique réduirait beaucoup de code. |
| **Gestion d'état hybride** | `flutter_riverpod` est installé, mais il n'est utilisé que dans 4 fichiers. Le reste repose sur 29 singletons et `setState`. Il vaut mieux généraliser Riverpod, déjà présent, plutôt que migrer vers BLoC. |
| **Code mort** | 40 `unused_element` (dont `_buildIOSMapView` dans `map_page.dart`), 13 variables et 12 champs inutilisés, 28 `??` inutiles. |
| **`BuildContext` après `await`** | 38 cas `use_build_context_synchronously` : risque de crash si l'utilisateur quitte la page pendant un chargement. |
| **APIs dépréciées** | 82 usages, surtout `withOpacity` (à remplacer par `withValues`). |
| **Abonnements jamais annulés** | Des `.listen()` ne sont jamais annulés dans `fcm_service.dart` et `preload_service.dart`. |
| **Traductions incomplètes** | Environ 32 `Text('…')` en dur, plus des chaînes en français dans les modèles et dans l'`ErrorWidget`. |
| **Images** | 15 `Image.network` sans cache ni placeholder, alors que `cached_network_image` est déjà installé. |
| **Cache** | `cache_service.dart` stocke de gros JSON dans `SharedPreferences`. Hive, Isar ou sqflite conviendraient mieux. |

---

## 🔵 Hygiène du projet — 🟡 partiel

- [ ] `pubspec.yaml` : `name: vd_gem`, description « A new Flutter project. », version `1.0.0+1`.
- [ ] `cached_network_image` est commenté puis redéclaré plus bas dans `pubspec.yaml`.
- [ ] Plus de 120 paquets ont des versions majeures plus récentes (`flutter pub outdated`).
- [ ] Commits non descriptifs (« jan2026 update », « last fix »…) : l'historique ne permet pas de comprendre les changements.
- [ ] `CLAUDE.md` : la mauvaise URL d'API reste à corriger, Riverpod, les tours et FCM ne sont pas documentés, et plusieurs sections sont en double. *Les sections Maps sont à jour.*
- [ ] `SurfaceMode=texture` dans `AndroidManifest.xml` (changement local non commité) : c'était probablement un contournement pour Google Maps. Il ne sert plus et ralentit l'affichage de toute l'app, il faut le retirer.
- [ ] Clés de traduction devenues inutiles après la migration de la carte : `mapCalculatingRoute`, `mapRouteInApp`, `mapShowOnMap`, etc.

---

## Nouveaux points apparus pendant les travaux

- [x] Vérifier le build Android : le build debug réussit.
- [ ] **Tester la carte sur un appareil :** affichage, regroupements, tap sur un lieu, position, ouverture de Google Maps.
- [ ] Faire un **build release** (`flutter build apk --release`) pour vérifier les règles ProGuard / R8 avec MapLibre et AGP 9.
- [ ] **iOS :** lancer `cd ios && pod install` sur un Mac pour retirer le pod GoogleMaps et installer MapLibre.
- [x] Migrer vers le Built-in Kotlin d'AGP 9 (voir « Ce qui a été fait »).
- [ ] **Tester la migration du stockage sécurisé :** installer l'ancienne version de l'app, créer un utilisateur anonyme (et un favori), puis mettre à jour avec la nouvelle version. L'utilisateur et ses données doivent être conservés.

---

## ✅ Points forts

- Le token d'authentification est stocké dans `flutter_secure_storage`, pas dans `SharedPreferences`.
- Release Android : minify, shrink et ProGuard sont activés, et la signature est chargée depuis un fichier non versionné.
- Couche de retry avec backoff exponentiel, mode hors ligne réfléchi, connectivité gérée.
- 139 vérifications `mounted` : la discipline est là, il manque seulement les 38 cas signalés.
- Localisation FR / EN / AR via ARB, avec prise en charge du RTL.
- La carte n'a plus aucune dépendance payante ni clé API (MapLibre + OpenFreeMap).

---

## Ordre de correction recommandé

1. **Immédiatement :**
   - révoquer la clé Google qui a fuité ;
   - tester sur un appareil la nouvelle carte et la conservation de l'utilisateur après mise à jour.
2. **Avant publication :**
   - passer l'API en HTTPS ;
   - retirer la localisation en arrière-plan ;
   - ajouter Crashlytics ;
   - rendre le démarrage non bloquant ;
   - retirer `SurfaceMode=texture`.
3. **Ensuite :**
   - écrire les tests des services ;
   - nettoyer les warnings d'analyse ;
   - découper les grosses pages ;
   - uniformiser la gestion d'état avec Riverpod ;
   - passer `flutter_secure_storage` en v11, une fois la v10 publiée et installée par les utilisateurs.
