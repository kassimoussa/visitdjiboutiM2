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

**Après les corrections du 30/11/2026 :** 0 erreur, 120 remarques au total (aucune liée aux corrections récentes).

---

## Tableau de suivi

| # | Sujet | Priorité | Statut |
| --- | --- | --- | --- |
| 1 | Clé Google en clair dans le dépôt | 🔴 Critique | 🟡 Partiel : clé retirée du code, **reste à la révoquer** |
| 2 | API en HTTP non chiffré | 🔴 Critique | ⬜ À faire |
| 3 | Logs qui exposent les tokens en release | 🔴 Critique | ✅ Fait |
| 4 | Démarrage bloquant (réseau avant `runApp`) | 🟠 Important | ✅ Fait, testé sans réseau sur simulateur iOS |
| 5 | Aucune remontée des erreurs (Crashlytics) | 🟠 Important | 🟡 Partiel : intégré (Dart, Android, symboles iOS), **reste à vérifier** sur un vrai crash (Android et Mac) |
| 6 | Permission de localisation en arrière-plan | 🟠 Important | ✅ Fait |
| 7 | Aucun test automatisé | 🟠 Important | ✅ Fait : 175 tests, tous réussis (dont auth, retry, favoris, écran d'erreur traduit, présentation du pays et tour-opérateurs) |
| 8 | Migration de la carte : MapLibre + OpenFreeMap | Amélioration | ✅ Fait |
| 9 | Mise à jour de Gradle / AGP / Kotlin | Bloquant build | ✅ Fait, build debug réussi |
| 10 | Migration vers le Built-in Kotlin (AGP 9) | Maintenance | ✅ Fait, **migration du stockage sécurisé à tester** |
| 11 | Crash au lancement sur iOS 27 (cycle de vie UIScene) | Bloquant build | ✅ Fait, testé sur simulateur iOS 27.2 |
| 12 | iOS : GoogleMaps retiré, MapLibre installé | Maintenance | ✅ Fait, build simulateur réussi, carte vérifiée sur simulateur (affichage, regroupements, fiche d'un lieu) |
| 13 | Mode hors ligne inutilisable après relance | 🟠 Important | ✅ Fait, vérifié sur simulateur (reste : carte, appareil réel) |
| 14 | Carte : points sans réaction, bouton de localisation qui tourne sans fin | 🟠 Important | ✅ Fait, vérifié sur simulateur |
| 15 | Écran « Présentation du pays » en dur dans l'app | Amélioration | ✅ Fait : contenu et photos viennent maintenant de l'API (`/country-presentation`), vérifié sur simulateur |
| 16 | Liste des tour-opérateurs tronquée à 15 sur 94 | 🟠 Important | ✅ Fait, vérifié sur le vrai serveur (94 chargés) |
| — | Qualité du code (voir la section dédiée) | 🟡 Moyen | 🟡 Partiel : analyse nettoyée (202 → 84 remarques), restent les gros chantiers |
| — | Hygiène du projet (voir la section dédiée) | 🔵 Faible | 🟡 Presque terminé (paquets à mettre à jour) |

**Légende :** ✅ fait · 🟡 partiel ou en cours · ⬜ à faire

---

## ✅ Ce qui a été fait

### Migration de la carte vers MapLibre + OpenFreeMap

Google Maps et la Directions API sont remplacés. Il n'y a plus **aucune clé API pour la carte**.

- **Bibliothèque :** `maplibre_gl` (SDK natif MapLibre) avec les tuiles vectorielles OpenFreeMap, style `liberty`. C'est gratuit, sans clé, et l'usage en production est autorisé.
- **Page carte** ([map_page.dart](lib/presentation/pages/map_page.dart)) :
  - Les lieux sont regroupés nativement par MapLibre ; le regroupement s'arrête au-delà du zoom 16.
  - Toucher un groupe zoome dessus ; toucher un lieu ouvre sa fiche (`featureTapsTriggersMapClick: true` est indispensable, voir point 14).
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

### Correctifs iOS (30/11/2026)

Le projet ne démarrait plus sur le simulateur iOS 27 : le build échouait, puis l'app plantait au lancement.

- **Cible de déploiement :** le SDK iOS 27 refuse les cibles inférieures à 15.0. Le projet était en 14.0, et plusieurs pods descendaient jusqu'à 9.0. La cible est maintenant **15.5**, la valeur exigée par `maplibre_gl`, dans `Podfile`, `project.pbxproj` et `AppFrameworkInfo.plist`. Une boucle `post_install` du `Podfile` remonte tout pod resté sous 15.0.
- **Cycle de vie UIScene :** iOS 27 fait planter les apps qui ne l'adoptent pas (`UIApplicationEvaluateRuntimeIssueForNoSceneLifecycleAdoption`). Ajout de [SceneDelegate.swift](ios/Runner/SceneDelegate.swift), de `UIApplicationSceneManifest` dans `Info.plist`, et `AppDelegate` adopte `FlutterImplicitEngineDelegate` (les plugins sont enregistrés dans `didInitializeImplicitFlutterEngine`).
- **Pods :** après `pod install`, GoogleMaps n'est plus installé. MapLibre arrive par Swift Package Manager, il ne reste que 2 pods (`Flutter` et `flutter_local_notifications`).
- **Résultat :** le build simulateur réussit et l'app démarre sans aucun rapport de crash.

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

### 4. Démarrage lent, voire bloqué hors ligne — ✅ fait

**Constat initial**

- [main.dart](lib/main.dart) attendait plusieurs étapes avant `runApp` : Firebase, création de l'utilisateur anonyme (appel réseau), synchronisation des favoris (appel réseau) et initialisation FCM.
- Avec une connexion mauvaise ou absente, l'utilisateur restait **au moins 5 à 10 secondes** sur l'écran natif, ce qui contredisait l'objectif « 0 % de friction ».
- **iOS :** `FCMService().initialize()` attendait la réponse de l'utilisateur à la demande de notifications. À la première ouverture, l'écran de démarrage restait affiché derrière la fenêtre « Autorisez-vous à envoyer des notifications ? » : personne ne voyait l'app avant d'avoir répondu. `flutter_local_notifications` redemandait aussi la permission dans `initialize` (`requestAlertPermission: true`).
- L'utilisateur anonyme était initialisé **deux fois** : dans `main` (bloquant) et dans `SplashPage`.

**Corrections (30/11/2026)**

- [x] **`main` ne fait plus que du local avant `runApp`** : Firebase, langue, client API, connectivité. Il n'attend plus ni le réseau ni une fenêtre système.
- [x] **Nouveau [app_startup.dart](lib/core/services/app_startup.dart)**, appelé depuis `SplashPage` après `runApp`. Chaque étape est **bornée dans le temps** et ne lève jamais d'exception :
  - utilisateur anonyme : 6 s maximum, puis démarrage en mode dégradé ;
  - favoris : 3 s maximum, pendant le délai d'affichage minimum du splash, donc sans attente supplémentaire dans le cas normal ;
  - notifications : initialisées en dernier, car l'envoi du token au backend a besoin de l'utilisateur authentifié.
- [x] **Nouvelle tentative automatique** si l'utilisateur n'a pas pu être créé : dès le retour de la connexion, ou après 15 s. Elle resynchronise ensuite les favoris et renvoie le token de notification. L'ancien double appel (`main` puis splash) servait de seconde chance ; ce mécanisme la remplace.
- [x] **Permission de notifications différée** ([fcm_service.dart](lib/core/services/fcm_service.dart)) : `initialize()` n'affiche plus jamais la fenêtre système et ne récupère le token que si la permission est déjà accordée. `requestPermissionAndRegister()` la demande 3 s après l'affichage de l'écran principal ([main_navigation_page.dart](lib/presentation/pages/main_navigation_page.dart)), donc après l'écran de bienvenue.
- [x] **8 tests** ([app_startup_test.dart](test/app_startup_test.dart)) : succès, échec, exception absorbée, et surtout « ne bloque pas au-delà du délai maximum » quand le réseau ne répond jamais.

**Vérification** (simulateur iOS 27.2 neuf, API volontairement injoignable) : l'écran de démarrage Flutter s'affiche en moins de 3 s ; l'écran de bienvenue apparaît en moins de 18 s, sans aucune demande de notifications ; sur l'écran principal, la demande apparaît **par-dessus l'app**, quelques secondes après son affichage.

> ℹ️ **Pour les tests sur simulateur :** le Trousseau iOS survit à la désinstallation de l'app, donc l'utilisateur anonyme est retrouvé sans réseau. Une demande de notifications restée sans réponse peut aussi persister sur un simulateur et réapparaître au lancement, même avec le code corrigé. Pour un test réellement neuf, utiliser un simulateur jamais utilisé avec l'app.

**Reste à faire :** `Firebase.initializeApp` reste avant `runApp` (opération locale, rapide). Le délai d'affichage minimum du splash (2,5 s) est volontaire mais pourrait être réduit.

### 5. Les erreurs en production ne sont enregistrées nulle part — 🟡 partiel

**Constat initial :** le handler de `runZonedGuarded` était vide, et `FlutterError.onError` se contentait d'écrire dans la console.

**Corrections (30/11/2026)**

- [x] Paquet `firebase_crashlytics` ajouté.
- [x] [main.dart](lib/main.dart) envoie à Crashlytics :
  - les erreurs du framework Flutter (`FlutterError.onError`) ;
  - les erreurs asynchrones remontées par le moteur (`PlatformDispatcher.instance.onError`) ;
  - les erreurs Dart non interceptées de la zone (`runZonedGuarded`).
- [x] Collecte **désactivée en debug** (`setCrashlyticsCollectionEnabled(!kDebugMode)`).
- [x] Android : plugin Gradle `com.google.firebase.crashlytics` 3.0.6, pour envoyer le fichier de correspondance R8 et rendre lisibles les crashs des builds release.

**Reste à faire**

- [x] **iOS :** étape de build « Crashlytics Upload Symbols » ajoutée au projet Xcode (après « Thin Binary »). Elle envoie les symboles (dSYM) hors Debug, avec le script `Crashlytics/run` de Firebase (installé par Swift Package Manager) et `Runner/GoogleService-Info.plist`. Si le script est introuvable, le build continue avec un avertissement.
- [x] **Outil de test caché :** 7 touchers sur le numéro de version de la page « À propos » ouvrent un menu « Erreur Dart » (non fatale) / « Crash natif ».

**Reste à faire**

- [ ] **Vérifier dans la console Firebase** qu'une erreur et un crash de test remontent, sur un build release Android puis iOS. Le rapport d'un crash natif n'est envoyé qu'au lancement suivant.
- [ ] **Sur le Mac :** construire l'app en Release et vérifier que l'étape « Crashlytics Upload Symbols » passe (projet Xcode modifié depuis Windows, non vérifié dans Xcode).

### 6. Risque de rejet sur le Play Store et l'App Store — ⬜ à faire

- La permission `ACCESS_BACKGROUND_LOCATION` est déclarée, mais l'app ne suit pas la position en arrière-plan. Google exige une justification et une vidéo pour cette permission ; sans usage réel, la soumission sera rejetée.
- Même problème côté iOS avec `NSLocationAlwaysAndWhenInUseUsageDescription`.
- **Demande de localisation au démarrage (corrigée le 30/11/2026) :** la barre d'onglets construisait les cinq écrans dès l'ouverture, donc `MapPage` demandait la localisation avant même que l'utilisateur ouvre la carte. Les onglets sont désormais construits à leur première ouverture.
- [x] **Supprimé (30/11/2026) :** `ACCESS_BACKGROUND_LOCATION` du manifest Android et `NSLocationAlwaysAndWhenInUseUsageDescription` de `Info.plist`. Aucun code ne demandait la localisation en arrière-plan ; seule la permission « pendant l'utilisation » reste.

### 7. Aucun test automatisé — 🟡 partiel

- [test/widget_test.dart](test/widget_test.dart) est le test « compteur » du template Flutter. Il échoue, car l'app n'a pas de bouton `+`.
- [x] **78 vrais tests ajoutés** (30/11/2026) : 9 pour les infos pratiques, 8 pour le démarrage (point 4), 28 pour le cache, 30 pour le contenu hors ligne (point 13) et 3 pour la localisation (point 14). Détail des 9 premiers : [practical_info_test.dart](test/practical_info_test.dart) couvre le modèle (sur une vraie réponse de l'API) et la page « Infos pratiques » (chargement, échec puis nouvelle tentative, sections dépliées).
- [x] **Test « compteur » remplacé** (01/12/2026) : [widget_test.dart](test/widget_test.dart) vérifie l'écran d'erreur dans les 3 langues, le sens droite-à-gauche en arabe et le bouton « Réessayer » (6 tests).
- [x] **Services testés** (01/12/2026) :
  - [retry_helper_test.dart](test/retry_helper_test.dart) (11) : délais entre tentatives, erreurs retentées ou non (réseau, 5xx oui ; 4xx, annulation non), abandon après le nombre maximum, messages traduits sans détail technique ;
  - [auth_service_test.dart](test/auth_service_test.dart) (6) : utilisateur anonyme retrouvé sans réseau au relancement, jeton envoyé dans `Authorization`, connexion réussie ou refusée, session retrouvée au relancement, déconnexion qui efface le jeton et les réservations en cache ;
  - [favorites_service_test.dart](test/favorites_service_test.dart) (8) : ajout, retrait, doublons, ajout hors ligne, synchronisation depuis le serveur.
- [x] **Deux bugs trouvés et corrigés en écrivant les tests** :
  - **Favoris effacés au démarrage hors ligne** : `FavoritesService.syncFromAPI()`, appelé à chaque démarrage, enregistrait des listes vides quand le serveur ne répondait pas, et effaçait tous les favoris locaux. Si seul le repli `/favorites/pois` répondait, les favoris d'événements, de circuits et d'activités étaient effacés. Désormais, seules les catégories reçues remplacent les données locales. Les deux tests de régression échouent bien sur l'ancien code.
  - **Délai entre deux tentatives** (`RetryHelper`) : la formule donnait 0 ms puis 2 s, 4 s ; la première nouvelle tentative partait sans attendre. C'est maintenant 1 s, 2 s, 4 s, 8 s (plafond 10 s), comme documenté.
- [x] **Favoris modifiés hors ligne (01/12/2026)** : un ajout ou un retrait qui n'a pas pu être envoyé (pas de réseau, pas encore de jeton, erreur serveur) est mis en **file d'attente** (SharedPreferences, `favorites_pending_changes`). Seule la dernière intention par élément est gardée (ajouter puis retirer hors ligne = un seul retrait). La file est envoyée au retour du réseau (`FavoritesService.startPendingSync`, lancé au démarrage) et avant chaque synchronisation depuis le serveur ; ce qui n'a toujours pas pu partir est réappliqué sur la liste reçue, pour ne jamais perdre la modification. Un élément supprimé du serveur (404/410) est abandonné.
- [x] **Ajout de favori qui retirait le favori sur le serveur** : côté backend, `POST /favorites/{pois|events|tours|activities}/{id}` appelle `toggleFavorite()`, c'est-à-dire qu'il **bascule** au lieu d'ajouter. Si le serveur avait déjà le favori (ajouté depuis un autre appareil, ou envoi rejoué), « ajouter » le retirait. L'app lit maintenant `is_favorited` dans la réponse et renvoie l'ajout s'il a basculé dans le mauvais sens. Couvert par 16 tests ([favorites_service_test.dart](test/favorites_service_test.dart)), avec un faux serveur qui reproduit ce comportement.
- [x] **Backend corrigé et vérifié en production** (01/12/2026) : `FavoriteController::addPoi/addEvent/addTour/addActivity` font un ajout idempotent. Test sur `91.134.241.240` : deux POST successifs répondent `added` puis `already_favorited`, avec `is_favorited: true`, et le favori reste présent (lieux, circuits, activités ; événements non testés faute d'événement publié). Deux utilisateurs anonymes de test (`claude-favorites-test-…`) restent en base, sans favoris. Le contournement côté app reste en place et compatible.
- [ ] **Backend : les tests effacent la base locale.** `phpunit.xml` a la base SQLite en mémoire commentée, et les tests utilisent `RefreshDatabase` : `php artisan test` vide la base MySQL `djvi`. Décommenter `DB_CONNECTION=sqlite` / `DB_DATABASE=:memory:` (si les migrations le supportent) ou utiliser une base de test dédiée.
- [x] **Préférences de l'utilisateur anonyme (01/12/2026)** : elles étaient enregistrées au format `Map.toString()` (pas du JSON) et jamais relues. Elles sont maintenant enregistrées en JSON et relues au relancement ; une ancienne valeur illisible donne les valeurs par défaut. 2 tests ajoutés. Rien dans l'app ne lit encore ces préférences : aucun effet visible aujourd'hui.

---

### 13. Le mode hors ligne ne fonctionnait pas après une relance — ✅ fait

**Constat initial**

L'app affichait « Mode hors ligne – Données en cache disponibles », mais **l'accueil était vide** à la réouverture sans réseau. Reproduit sur simulateur : cache rempli en ligne, puis relancement hors ligne → « Aucun lieu / circuit recommandé » et une erreur.

- **Purge du cache à chaque ouverture :** `HomePage` vidait le cache des lieux, circuits, événements et activités avant de charger, et `DiscoverPage` celui des lieux. La barre d'onglets construisant tous les écrans d'un coup, cela se produisait à chaque démarrage. Au changement de langue, `LocalizationService` vidait tout aussi.
- **Clés de cache sans les paramètres de la requête :** `pois_all_<langue>` était écrite par six appelants différents (accueil : 15 lieux, Découvrir : 100, préchargement : lieux « à la une »…) qui se relisaient entre eux. Les circuits et activités n'avaient même pas de clé par langue.
- **Nettoyage automatique toutes les 4 h :** `clearExpiredCache()` supprimait les entrées dont la durée de validité (30 min à 2 h) était dépassée, c'est-à-dire exactement les données de secours.
- **Repli sur le cache seulement si iOS signale « hors ligne » :** avec le Wi-Fi ou la data actifs mais sans accès Internet, le cache périmé était supprimé et l'erreur affichée. Les listes de circuits et d'activités n'avaient aucun cache.
- **Téléchargement hors ligne sans effet :** il écrivait des clés `offline_*` que **aucun écran ne lisait** (et téléchargeait « Ali-Sabieh » au lieu de « Ali Sabieh »). La synchronisation automatique n'était jamais démarrée.

**Corrections (30/11/2026)**

- [x] **Une clé de cache par requête et par langue** (`CacheKeys.forQuery`) pour les lieux, événements, circuits et activités.
- [x] **Données périmées conservées 7 jours** : « périmé » veut dire « à rafraîchir », plus « à supprimer ». Le nettoyage ne retire que ce qui a plus de 7 jours.
- [x] **Repli sur la dernière donnée connue** si le réseau échoue ou met plus de 4 s à répondre (lieux, événements, circuits, activités, et les détails de lieux et d'événements déjà visités). Nouveau `CacheService.fetchCached()` pour les listes de circuits et d'activités, qui n'étaient pas mises en cache.
- [x] **Plus aucune purge** au démarrage, au rafraîchissement par glissement ni au changement de langue (les clés étant par langue, le contenu des autres langues reste utilisable hors ligne).
- [x] **Sémantique de `useCache: false`** : force le réseau mais enregistre le résultat. La page Événements, qui l'utilisait en permanence, ne gardait rien.
- [x] **Téléchargement hors ligne rebranché** : il remplit les vraies clés avec les requêtes exactes des écrans (accueil, Découvrir, carte, régions, Événements, Circuits, Activités) et pré-télécharge jusqu'à 80 images. Le préchargement du démarrage utilise lui aussi les requêtes des écrans.
- [x] **Onglets construits à la demande** (voir aussi le point 6).
- [x] **Pages de détail** (lieux, événements, circuits, activités) : mises en cache dès qu'elles sont ouvertes, et, si elles ne l'ont jamais été, **construites à partir des listes en cache** (informations partielles, mais la page s'ouvre). Le téléchargement hors ligne récupère aussi jusqu'à 80 fiches complètes.
- [x] **Régions, tour-opérateurs, avis et réservations** mis en cache (`fetchCached`). Les réservations sont rangées **par utilisateur** (clé issue du jeton) et **supprimées à la déconnexion**.
- [x] **Une vraie erreur n'est jamais masquée par le cache** : 401, 403, 404 et 410 (`CacheService.isAuthoritativeError`) ne déclenchent pas le repli, pour ne pas afficher un contenu supprimé ou interdit comme s'il était valide.
- [x] **Synchronisation automatique au retour du réseau** démarrée au lancement (`AppStartup.startAutoSync`), au plus **une fois toutes les 10 minutes**, sans images ni fiches détaillées ; l'accueil se recharge aussi tout seul quand la connexion revient.
- [x] **58 tests** : [cache_service_test.dart](test/cache_service_test.dart) et [offline_content_test.dart](test/offline_content_test.dart) (services réels, faux réseau, vraies réponses de l'API).

**Vérification** (simulateur iOS 27.2 neuf, deux passes) : cache rempli en ligne, puis relancement **hors ligne** : lieux (avec photos), circuits et activités s'affichent depuis le cache, sans erreur. Deuxième passe : un lieu **jamais ouvert en ligne** (« L'archipel des Sept Frères ») s'ouvre hors ligne avec sa fiche, construite à partir de la liste en cache.

**Reste à faire**

- [ ] **Vérifier sur un appareil réel** (et sur Android), en mode avion.
- [ ] **Carte :** les tuiles OpenFreeMap ne fonctionnent hors ligne que pour les zones déjà consultées. Non vérifié.
- [ ] **Non vérifiés sur simulateur** : téléchargement hors ligne avec le vrai téléchargement d'images (testé avec `withImages: false`), synchronisation automatique au retour du réseau, pages de détail des circuits, activités, événements et régions hors ligne (couvertes par les tests, pas vues à l'écran).
- [ ] **Fiche de secours partielle :** une fiche construite à partir de la liste n'a pas tous les champs (description longue, galerie, etc.) tant qu'elle n'a pas été ouverte en ligne ou téléchargée.
- [ ] **Réservations en cache non chiffré** (SharedPreferences) : supprimées à la déconnexion ; à déplacer dans le stockage sécurisé si ce contenu est jugé sensible.
- [ ] **Connectivité :** `ConnectivityService` reflète l'état de l'interface réseau, pas l'accès réel à Internet ; le repli sur le cache après 4 s compense.

### 14. Carte : points sans réaction et localisation sans fin — ✅ fait

**Constat** (simulateur iOS 27.2) : toucher un point ou un regroupement ne faisait rien, et le bouton de localisation tournait indéfiniment.

- **Touchers ignorés :** les couches de points et de regroupements sont interactives. Avec `maplibre_gl`, un toucher dessus part en `onFeatureTapped` et n'atteint jamais `onMapClick`, sauf si `featureTapsTriggersMapClick` est activé. La page n'écoutait que `onMapClick`.
- **Localisation sans fin :** `Geolocator.getCurrentPosition()` n'avait aucune limite de temps. iOS ignore l'erreur « position indisponible » (simulateur sans position simulée, intérieur sans signal) et attend indéfiniment.

**Corrections (30/11/2026)**

- [x] `featureTapsTriggersMapClick: true` dans [map_page.dart](lib/presentation/pages/map_page.dart) (**à conserver**).
- [x] Position limitée à 10 s (`LocationService.positionTimeout`), puis dernière position connue, sinon `null`.
- [x] Message « Position indisponible pour le moment » (fr / en / ar) quand la permission est accordée mais qu'il n'y a pas de signal, au lieu de « Permission refusée ».
- [x] **3 tests** : [location_service_test.dart](test/location_service_test.dart) (faux plugin sans signal GPS).

**Vérification** (simulateur) : le bouton cesse de tourner après 10 s, et le toucher sur un lieu ouvre sa fiche (confirmé à la main).

### 15. Présentation du pays pilotée par l'API — ✅ fait

**Avant :** les textes (33 clés de traduction) et 7 photos chargées directement depuis Wikimedia Commons (risque d'erreur 429) étaient écrits en dur dans l'app.

**Maintenant (02/12/2026) :** le back-end fournit `GET /api/country-presentation` (administrable, traduit côté serveur, photos hébergées chez nous avec leurs variantes WebP).

- [x] [country_presentation.dart](lib/core/models/country_presentation.dart) : modèle tolérant (un élément incomplet est ignoré, une clé d'icône inconnue prend l'icône `info`).
- [x] [country_presentation_service.dart](lib/core/services/country_presentation_service.dart) : cache par langue (1 h), repli sur la dernière version connue hors ligne ou si le serveur tombe, jamais masqué si le contenu a été supprimé (404).
- [x] L'accueil affiche la carte depuis le cache puis la remplace par la version à jour ; elle est préchargée pendant le splash (avec sa photo) et incluse dans le téléchargement hors ligne (photos comprises). Si rien n'est disponible, la carte est simplement absente.
- [x] La page dédiée reçoit le contenu de l'accueil (ouverture immédiate), sinon le charge (erreur avec nouvel essai, actualisation par glissement). Grand format pour la carte, l'en-tête et les sections, vignettes pour les crédits.
- [x] Supprimés : `country_photos.dart` et les 32 clés de traduction de contenu (reste `countryPageTitle`, et `splashCountryName` pour le pied du splash).
- [x] **21 tests** : [country_presentation_test.dart](test/country_presentation_test.dart), sur la vraie réponse de l'API (`test/fixtures/country_presentation_fr.json`).
- [ ] À vérifier : les textes en anglais et en arabe (seule la réponse française est dans les tests) et l'affichage de droite à gauche de la page.

### 16. Liste des tour-opérateurs tronquée — ✅ fait

**Constat :** l'app n'affichait que 15 opérateurs alors que le serveur en a 94. L'API pagine (15 par page par défaut, `per_page` plafonné à 50 : au-delà, erreur 422) et l'app ne lisait que la première page.

- [x] `TourOperatorService.getTourOperators()` lit **toutes les pages** (50 par page, soit 2 requêtes pour 94 opérateurs ; les pages suivantes en parallèle), sans doublon, avec un garde-fou de 20 pages. Les pages sont mises en cache une par une : tout reste disponible hors ligne.
- [x] Si une page suivante échoue, les autres opérateurs s'affichent quand même et la page manquante est redemandée à l'ouverture suivante. Si la première page échoue, c'est une erreur, comme avant.
- [x] **10 tests** : [tour_operator_service_test.dart](test/tour_operator_service_test.dart), avec un faux serveur qui pagine comme le vrai.
- [ ] Un écran qui afficherait 94 opérateurs d'un coup est long à faire défiler : une recherche ou un filtre par région serait utile.

---

## 🟡 Qualité du code et maintenabilité — 🟡 partiel

### Fait le 30/11/2026

`flutter analyze` passe de **202 à 84 remarques**, sans aucune erreur ni warning (hors fichier généré). Les 84 restantes sont les 83 dépréciations `material_ui` (voir plus bas) et une fonction inutilisée dans `review.g.dart` (généré). Tests : 78 réussis, seul l'ancien test « compteur » échoue (point 7).

- [x] **`BuildContext` après `await` (34 cas)** : vérifications `mounted` / `context.mounted` ajoutées. Plusieurs cas pouvaient vraiment planter : `setState` après la fermeture de la page (fiche activité, carte, écran de démarrage), et dans les Réglages le message « Cache vidé » utilisait le contexte de la boîte de dialogue déjà fermée. Le préchargement d'images s'arrête si l'écran qui l'a lancé disparaît.
- [x] **Code mort** : 63 méthodes privées jamais appelées, 13 champs et 10 variables inutilisés, 2 `default` inatteignables et 13 imports devenus inutiles sont supprimés (environ 1 500 lignes en moins).
- [x] **`??` inutiles (25)** sur des champs jamais nuls, retirés. Pour `response.message` (réservation de circuit), le texte de repli est conservé quand le message est vide.
- [x] **Profil** : les statistiques (favoris, inscriptions) étaient chargées par deux appels réseau mais plus affichées nulle part. Chargement supprimé.
- [x] **Abonnements** : `PreloadService.initialize()` est rendu idempotent (un second appel créait un minuteur et un écouteur de langue en double). Les écoutes de `FCMService` sont déjà protégées par `_isInitialized` et vivent aussi longtemps que l'app : pas de fuite.
- [x] `withOpacity` : déjà remplacé partout par `withValues`.
- [x] **Images (30/11/2026)** : les 14 `Image.network` et le dernier `NetworkImage` (liste de la carte) passent par `cached_network_image` (cache disque), avec les mêmes images de repli et indicateurs de chargement. **Effet sur le mode hors ligne :** le téléchargement hors ligne range les images dans le cache de `cached_network_image`, que `Image.network` ne lisait pas. Les carrousels des pages de détail (lieux, événements, activités, circuits), les fiches de la carte, les logos d'opérateurs et les cartes simples peuvent désormais afficher hors ligne les images déjà téléchargées ou vues.

> ℹ️ **Dépréciations `material_ui` (83) non traitées volontairement :** Flutter 3.47+ demande de remplacer `package:flutter/material.dart` par le paquet `material_ui`. Le Mac est en Flutter 3.44.8, où ce paquet n'existe pas : migrer casserait le build iOS. À faire quand les deux machines seront sur la même version de Flutter.

- [x] **Textes en dur traduits (01/12/2026)** : environ 300 chaînes françaises écrites en dur passent par les fichiers ARB, en français, anglais et arabe (environ 180 nouvelles clés, et de nombreuses clés existantes enfin utilisées). Couvre les pages, les widgets, les messages d'erreur (`RetryHelper`, `ErrorStateWidget`, écran de crash), les libellés des modèles (statuts, difficultés, types de circuit, invitations à créer un compte) et les pluriels (« il y a 3 jours », « 2 lieux »). Hors widgets, `currentL10n()` ([l10n_helper.dart](lib/core/utils/l10n_helper.dart)) donne les traductions de la langue courante. Plus aucune traduction manquante en anglais ni en arabe (`untranslated_ar.json` vide). Restent volontairement en français : les logs, les messages internes d'exceptions (jamais affichés) et l'outil de test Crashlytics caché.
- [x] **Pages légales traduites** : Conditions d'utilisation et Politique de confidentialité en FR/EN/AR. ⚠️ *Traduction faite par Claude, à faire relire par un juriste avant publication.*
- [x] **Réglages (menu latéral) nettoyés** : la page affichait surtout des options factices, rien n'était enregistré ni appliqué (langue, mode sombre, notifications, rappels, géolocalisation, zoom, région préférée, « Cartes hors ligne 200 MB », « Sauvegarde cloud » qui affichait « Sauvegarde réussie » sans rien faire, « Restaurer »). Ne restent que les options qui marchent : mode hors ligne, cache des images, liens vers les vraies pages légales, et la vraie version de l'app.
- [x] **Fichiers inutilisés supprimés** : `LanguageRestartPage`, `RegionListPage`, `CategoryFilterWidget`. `ConversionTriggerService` / `ConversionPrompt` sont gardés (fonction prévue, jamais branchée) et traduits.
- [x] **Bugs trouvés en traduisant** : l'indicateur de chargement des boutons « Synchroniser » / « Télécharger » (mode hors ligne) dépendait du texte français du titre ; il ne s'affichait jamais en anglais ou en arabe. Il suit maintenant l'état réel. Les messages d'erreur de connexion et d'inscription n'affichent plus le détail technique de l'exception (`$e`).

- [x] **`reservations_page.dart` découpé (01/12/2026)** : 2 033 → 766 lignes. La page garde le chargement, la liste et les actions (annuler, supprimer) ; le reste est dans [widgets/reservations/](lib/presentation/widgets/reservations/) : `reservation_cards.dart` (3 cartes avec callbacks), `reservation_details_sheets.dart` (3 fiches de détail), `reservation_formatting.dart` (dates, couleurs, lignes) et `reservation_buckets.dart` (rangement par section, logique pure). Comportement inchangé, sauf deux corrections :
  - **dernière réservation qui ne disparaissait pas** : une réponse vide du serveur (circuits, activités) était ignorée ; après l'annulation ou la suppression de la dernière réservation, elle restait affichée. Une réponse réussie remplace maintenant toujours la liste ;
  - le message d'erreur n'affiche plus le détail technique de l'exception.
  - 9 tests ([reservations_test.dart](test/reservations_test.dart)) : dates passées, formatage, rangement par section, boutons des cartes. Non vérifié à l'écran.

### Reste à faire

| Problème | Détail |
| --- | --- |
| **Fichiers trop gros** | ~~`reservations_page.dart` fait 2033 lignes~~ (découpé le 01/12/2026, voir plus haut) ; `event_detail` et `poi_detail` font environ 1500 lignes, `tour_detail`, `tour_operator_detail` et `activity_detail` de 1100 à 1300 (après le retrait du code mort). Il faut les découper en widgets. |
| **Duplication** | Les pages détail des POI, événements, activités et tours ont la même structure, de même que 4 formulaires de réservation. Un composant générique réduirait beaucoup de code. |
| **Gestion d'état hybride** | `flutter_riverpod` est installé, mais il n'est utilisé que dans 4 fichiers. Le reste repose sur 29 singletons et `setState`. Il vaut mieux généraliser Riverpod, déjà présent, plutôt que migrer vers BLoC. |
| **Cache** | `cache_service.dart` stocke de gros JSON dans `SharedPreferences`. Hive, Isar ou sqflite conviendraient mieux. |

---

## 🔵 Hygiène du projet — 🟡 presque terminé

- [x] `pubspec.yaml` : description corrigée (01/12/2026). Le nom de paquet `vd_gem` est **gardé volontairement** : il n'est pas visible par l'utilisateur, et le changer modifierait les imports `package:vd_gem/…` de plus de 100 fichiers. La version `1.0.0+1` sera à monter à la première publication.
- [x] Doublon commenté de `cached_network_image` retiré de `pubspec.yaml`.
- [ ] Plus de 120 paquets ont des versions majeures plus récentes (`flutter pub outdated`).
- [ ] Commits non descriptifs (« jan2026 update », « last fix »…) : l'historique ne permet pas de comprendre les changements.
- [x] `CLAUDE.md` (01/12/2026) : les sections en double ou en triple sont retirées (1 045 → environ 435 lignes, aucun contenu perdu). URL d'API, prochaines étapes (renvoi vers `audit.md`), stratégie de test et gestion d'état (Riverpod plutôt que BLoC) corrigées ; référence à `ERROR_HANDLING_GUIDE.md`, qui n'existe pas, retirée.
- [x] `SurfaceMode=texture` retiré de `AndroidManifest.xml` (30/11/2026) : c'était probablement un contournement pour Google Maps, inutile avec MapLibre, et il ralentissait l'affichage de toute l'app.
- [x] **233 clés de traduction inutilisées** supprimées des trois fichiers ARB (dont 63 des anciens Réglages factices et celles de l'ancien calcul d'itinéraire).
- [x] Fichiers traînants supprimés du dépôt : `app_*.arb.bak` / `.backup`, `ios/*/keys.plist.example` (modèles de clé Google Maps). `android/build/` est ignoré par git et `problems-report.html` n'est plus suivi.

---

## Nouveaux points apparus pendant les travaux

- [x] **Pages de détail lentes à s'ouvrir (01/12/2026)** : les fiches lieu, événement et circuit affichaient un écran de chargement plein écran jusqu'à la réponse du réseau, alors qu'elles avaient déjà les données de la liste. Elles s'affichent maintenant **immédiatement** avec ces données (puis, pour les lieux, avec la fiche en cache si elle a déjà été ouverte) et se complètent quand la fiche arrive, avec une fine barre de progression en haut. En cas d'échec, le contenu reste affiché (message discret avec « Réessayer » pour les lieux). La réservation d'un circuit attend la fiche complète. La page d'activité ne reçoit qu'un identifiant : non concernée.
- [ ] **Images trop lourdes (mesuré le 01/12/2026)** : les 23 photos à la une des lieux pèsent **6,7 Mo** (moyenne 300 Ko, jusqu'à 875 Ko) et mettent 0,6 à 1,7 s chacune à arriver. L'API ne fournit pas de miniature (`thumbnail_url` = image originale). À faire côté backend : générer des miniatures (environ 400 px de large, WebP ou JPEG qualité 75) pour les listes et une version moyenne (environ 1 200 px) pour les fiches ; l'app pourra ensuite utiliser la miniature dans les listes.
- [ ] **Listes lentes et lourdes côté API** : `GET /pois?per_page=15` répond en 0,7 à 0,9 s (premier octet) pour 70 Ko, contre 0,3 s pour la fiche d'un lieu. Chaque lieu de la liste embarque ses opérateurs avec leur description complète, et chaque page renvoie la liste des filtres et des catégories. À vérifier côté backend : requêtes N+1 (eager loading), champs inutiles dans les listes.

- [ ] **Pages légales à faire valider** (trouvé le 01/12/2026) :
  - Deux versions des Conditions existaient : celle affichée par l'app (gardée et traduite) et une autre, plus ancienne ou plus récente, dans les fichiers ARB, avec d'autres coordonnées (`info@…` au lieu de `legal@visitdjibouti.dj`). Elle a été remplacée par la version affichée.
  - La section 6 des Conditions affirme que « les paiements sont sécurisés et conformes aux normes PCI-DSS », alors que l'app ne traite aucun paiement. La Politique de confidentialité parle de cookies et d'un réglage pour les gérer, qui n'existe pas, et ne mentionne ni Firebase (Crashlytics, notifications) ni le stockage local.
  - À faire relire et corriger par un juriste ; à terme, servir ces textes depuis le backend (comme les infos pratiques).

- [ ] **Identifiants d'app incohérents** (trouvé le 30/11/2026) :
  - Android : `com.visitdjibouti.app` ; mais `firebase_options.dart` donne l'identifiant Firebase de l'app `com.example.visitdjibouti`. Côté natif (Crashlytics, notifications), Android utilise l'app Firebase `com.visitdjibouti.app` de `google-services.json`.
  - iOS : `com.example.visitdjibouti` en Debug et Release, mais `com.visitdjibouti.app` en Profile. `GoogleService-Info.plist` est déclaré pour `com.example.visitdjibouti`.
  - **À décider avant publication :** un identifiant définitif unique (probablement `com.visitdjibouti.app`), déclaré dans Firebase pour Android et iOS, puis `flutterfire configure` pour régénérer `firebase_options.dart`, `google-services.json` et `GoogleService-Info.plist`. Google Play refuse les identifiants `com.example.*`.

- [x] Vérifier le build Android : le build debug réussit.
- [x] **Carte testée sur le simulateur iOS** : affichage, regroupements, tap sur un lieu (points 12 et 14).
- [ ] **Tester la carte sur un appareil réel et sur Android :** position (point bleu), ouverture de Google Maps pour l'itinéraire.
- [x] **Build release Android** (`flutter build apk --release`) réussi le 30/11/2026 avec R8, MapLibre, AGP 9 et Crashlytics (APK de 95,7 Mo, fichier de correspondance R8 généré). Reste à lancer cet APK sur un appareil.
- [x] **iOS :** `pod install` lancé sur un Mac : le pod GoogleMaps est retiré et MapLibre est installé (voir « Correctifs iOS »).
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

## Reprise du travail sur un autre PC

**Branche :** `claude/met-tpi-su-01GzSurQpS5p2cHdkHoHc8CN`. Tout le travail du 30/11/2026 y est commité ; il faut le pousser depuis le Mac, puis faire `git pull` sur l'autre PC.

**Remise en route**

1. `flutter pub get` puis `flutter gen-l10n` (les fichiers de traduction générés sont versionnés).
2. iOS : `cd ios && pod install`. La cible est 15.5 et le cycle de vie UIScene est obligatoire (voir « iOS Build Constraints » dans `CLAUDE.md`).
3. `flutter test` : 128 tests, tous réussis.
4. `flutter analyze` : 0 erreur, 84 remarques (83 dépréciations `material_ui` + 1 dans un fichier généré).

**Pièges à connaître**

- **Deux versions de Flutter :** ce Mac a Flutter 3.44.8, l'autre PC une version plus récente. Seule la ligne utile de `pubspec.lock` (dépendance de dev `plugin_platform_interface`) est commitée. Si `flutter pub get` modifie le fichier à cause du SDK (test_api, meta, dart), ou si `windows/flutter/generated_plugin*` change d'ordre, **ne pas commiter ce bruit**.
- **Simulateur :** une demande de notifications ou de localisation laissée sans réponse survit à la désinstallation et masque l'app au lancement. Utiliser un simulateur jamais utilisé, ou répondre une fois à la fenêtre. Pour une position, Features > Location.
- **Mémoire de Claude Code :** elle est locale à chaque PC. Ce qu'il faut savoir est dans `CLAUDE.md` (règles hors ligne, démarrage, carte, iOS, simulateur) et dans ce fichier.

**Prochaines étapes, par priorité**

1. **Révoquer la clé Google** qui a fuité (console Google Cloud, action manuelle).
2. Passer l'API en **HTTPS** (point 2).
3. ~~Retirer la localisation en arrière-plan (point 6)~~ ✅
4. ~~Ajouter Crashlytics (point 5)~~ ✅ ; reste l'envoi des symboles iOS (sur le Mac).
5. ~~Retirer `SurfaceMode=texture`~~ ✅
6. Tester sur **appareil réel et Android** : hors ligne en mode avion, carte, migration du stockage sécurisé, build release.
7. Tests des services : auth, retry, favoris.
8. Hygiène : nom du projet (`vd_gem`), clés ARB inutilisées, doublons dans `CLAUDE.md`.

---

## Ordre de correction recommandé

1. **Immédiatement :**
   - révoquer la clé Google qui a fuité ;
   - tester sur un appareil la nouvelle carte et la conservation de l'utilisateur après mise à jour.
2. **Avant publication :**
   - passer l'API en HTTPS ;
   - ~~retirer la localisation en arrière-plan~~ ✅ ;
   - ~~ajouter Crashlytics~~ ✅ (symboles iOS à brancher) ;
   - ~~retirer `SurfaceMode=texture`~~ ✅.
3. **Ensuite :**
   - écrire les tests des services ;
   - nettoyer les warnings d'analyse ;
   - découper les grosses pages ;
   - uniformiser la gestion d'état avec Riverpod ;
   - passer `flutter_secure_storage` en v11, une fois la v10 publiée et installée par les utilisateurs.
