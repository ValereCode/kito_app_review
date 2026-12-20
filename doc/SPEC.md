# Spec — Plugin Flutter kito\_app\_review

Dec 20, 2026 · @SETODJI VALÈRE

## Vision et périmètre

La v1 est un plugin Flutter Android, avec son propre code Kotlin, qui affiche la carte de notation Google Play **au bon moment**, selon des règles configurables, sans jamais enfreindre les consignes de Google. Il remplace `in_app_review` dans tes apps et ne dépend d’aucun plugin tiers non maintenu.

**Pourquoi un plugin à soi** : `in_app_review` n’est plus mis à jour depuis environ 7 mois et ne supporte pas le Kotlin intégré. Le code natif nécessaire est court (environ 50 lignes de Kotlin), donc le maintenir soi-même coûte peu. On gagne le contrôle des versions de Play Core et de Gradle.

**Promesse au développeur** : trois appels suffisent. `KitoAppReview.instance.init()` au démarrage, `logEvent()` après un moment positif, `requestIfEligible()` à un point calme du parcours. Le plugin décide seul s’il est temps de demander.

**Inclus en v1**

- Carte de notation Google Play (Play In-App Review API) via Kotlin
- Ouverture de la fiche Play Store, pour un bouton « Noter l’app » dans les réglages
- Détection de disponibilité : app installée depuis le Play Store et Play Store présent sur l’appareil
- Infos app lues côté natif : version, date de première installation, source d’installation (aucune dépendance `package_info_plus`)
- Règles de déclenchement : lancements, jours depuis l’installation, événements significatifs, délai entre demandes, plafonds par version et au total, une demande par session au plus
- État persistant derrière une interface injectable, implémentation par défaut avec `shared_preferences`
- Résultats typés (demande envoyée, non éligible avec raison, indisponible, erreur) et flux d’événements pour l’analytique
- Mode debug : forcer l’éligibilité, afficher l’état, tout réinitialiser

**Exclu de la v1**

- iOS (StoreKit) : plus tard, quand un Mac sera disponible pour compiler et tester
- Formulaire de retour interne (« Signaler un problème ») : composant séparé, plus tard, jamais enchaîné à la notation
- Autres magasins (Huawei AppGallery, Amazon, Samsung)
- Web, desktop, macOS

**Plateforme cible v1** : Android uniquement (`minSdk` par défaut de Flutter, appareils avec le Play Store), testé sur ton téléphone.

## Conformité Google Play

Le plugin rend la voie conforme facile et la voie non conforme impossible ou visiblement déconseillée. Chaque règle de Google ci-dessous a sa traduction dans le code ou la documentation ([consignes officielles](https://developer.android.com/guide/playcore/in-app-review)).

| Règle Google | Traduction dans kito\_app\_review |
| --- | --- |
| Aucune question avant ou pendant la carte (« Vous aimez l’app ? », « Noteriez-vous 5 étoiles ? ») | Aucune API de pré-question ni de filtrage des utilisateurs satisfaits. Le README l’explique en tête, avec un encadré « Ce que ce plugin ne fera jamais » |
| Pas de bouton qui déclenche directement la carte (quota possiblement atteint) | `requestIfEligible()` est documentée comme réservée aux moments du parcours ; le bouton des réglages appelle `openStoreListing()`. Un `assert` en debug signale un appel à `requestIfEligible()` moins de 1 s après un tap |
| Aucune surcouche sur ou autour de la carte, ne pas la retirer par programme | Le plugin n’affiche rien lui-même autour de l’appel natif et n’expose aucune méthode pour fermer la carte |
| Demander après une expérience suffisante de l’app | Règles par défaut prudentes (section suivante), pas de demande au premier lancement |
| Ne pas solliciter de façon excessive ; quota temporel de Google | Délai minimal entre demandes, plafonds par version et au total, une demande par session au plus |
| L’app continue normalement, que l’avis soit donné ou non | `requestIfEligible()` ne lève jamais d’exception vers l’app : toute erreur devient un résultat `error` |

**Limite assumée** : l’API de Google ne dit ni si la carte s’est affichée, ni si l’utilisateur a noté. Le plugin ne promet donc que « demande envoyée » (`ReviewOutcome.requested`), jamais « affichée » ou « notée ».

## Architecture

Un plugin Flutter non fédéré, Android uniquement, avec une couche Dart qui contient toute la logique et une couche Kotlin réduite au strict nécessaire.

**Décisions figées**

1. **Kotlin intégré dès le départ.** Configuration Gradle en Kotlin DSL, support du Kotlin intégré de Flutter, dépendance `com.google.android.play:review-ktx` en dernière version stable. Aucun code Java.
2. **Natif minimal.** Le Kotlin ne fait que quatre choses : lancer la carte, ouvrir la fiche, dire si c’est disponible, lire les infos de l’app. Aucune règle métier côté natif.
3. **`MethodChannel` simple**, canal `kito_app_review`. Pigeon est inutile pour quatre méthodes.
4. **`ReviewEngine` abstrait** entre la logique Dart et le canal : `MethodChannelReviewEngine` en production, `FakeReviewEngine` dans les tests. Même principe que `PlayerEngine` dans kito\_player.
5. **Stockage injectable.** Interface `ReviewStateStore`, implémentation par défaut `SharedPreferencesReviewStore`. C’est la seule dépendance Dart du plugin.
6. **Horloge injectable** (`ReviewClock`) pour tester les délais sans attendre.
7. **iOS prévu, pas livré.** Les noms de méthodes du canal et l’API Dart restent neutres (pas de « Play » dans les noms publics), pour qu’un `KitoAppReviewPlugin.swift` puisse s’ajouter plus tard sans changement cassant.

**Canal natif**

| Méthode | Retour | Comportement Kotlin |
| --- | --- | --- |
| `isAvailable` | `bool` | Play Store installé et app installée depuis le Play Store (`getInstallSourceInfo` dès API 30, sinon `getInstallerPackageName`) |
| `getAppInfo` | `Map` : `versionName`, `versionCode`, `firstInstallTime` (ms), `installerPackage` | Lu via `PackageManager` |
| `requestReview` | `void` | `ReviewManagerFactory.create`, `requestReviewFlow()`, puis `launchReviewFlow(activity, info)` ; répond quand le flux se termine |
| `openStoreListing` | `bool` | `Intent` `market://details?id=<package>`, repli sur l’URL https du Play Store |

Le plugin implémente `ActivityAware` : sans activité attachée, `requestReview` répond par une erreur `no_activity` au lieu de planter.

**Arborescence**

```
kito_app_review/
├─ lib/
│  ├─ kito_app_review.dart        # exports publics uniquement
│  └─ src/
│     ├─ kito_app_review.dart     # façade KitoAppReview
│     ├─ rules/                    # ReviewRules, évaluation, Eligibility
│     ├─ state/                    # ReviewState, ReviewStateStore, impl. shared_preferences
│     ├─ engine/                   # ReviewEngine, MethodChannelReviewEngine
│     ├─ models/                   # ReviewOutcome, ReviewEvent, AppInfo
│     └─ clock.dart
├─ android/
│  ├─ build.gradle.kts
│  ├─ src/main/kotlin/…/KitoAppReviewPlugin.kt
│  └─ src/test/kotlin/…            # tests unitaires Kotlin
├─ example/
├─ test/
├─ doc/adr/
└─ CLAUDE.md
```

## API publique

Une façade singleton, `KitoAppReview.instance`, plus des objets de configuration et de résultat immuables.

```dart
// main.dart
await KitoAppReview.instance.init(
  rules: const ReviewRules(
    minLaunches: 5,
    minDaysSinceInstall: 3,
    minSignificantEvents: 3,
    cooldown: Duration(days: 30),
    maxRequestsPerVersion: 1,
    maxRequestsTotal: 4,
  ),
);

// Après un moment positif (export réussi, niveau terminé…)
KitoAppReview.instance.logEvent('export_success');

// À un point calme du parcours, jamais sur un bouton
final outcome = await KitoAppReview.instance.requestIfEligible();

// Bouton « Noter l'app » dans les réglages
await KitoAppReview.instance.openStoreListing();
```

**Façade `KitoAppReview`**

| Membre | Rôle |
| --- | --- |
| `init({rules, store, engine, clock, debug})` | Charge l’état, lit les infos de l’app, compte un lancement, détecte un changement de version. Idempotent dans une même session |
| `logEvent([String? name])` | Incrémente le compteur d’événements significatifs (le nom sert à l’analytique) |
| `checkEligibility()` | Renvoie `Eligibility` : `isEligible` et la liste des raisons de refus, sans rien déclencher |
| `requestIfEligible()` | Évalue les règles ; si éligible, appelle le moteur et enregistre la demande. Renvoie un `ReviewOutcome` |
| `openStoreListing()` | Ouvre la fiche Play Store ; renvoie `bool` |
| `suppressFor(Duration)` | Bloque toute demande pendant une durée (après une erreur, un plantage, un moment négatif) |
| `events` | `Stream<ReviewEvent>` : lancement compté, événement enregistré, demande envoyée, refus avec raison, erreur |
| `state` | Copie de l’état courant (`ReviewState`), pour le debug |
| `reset()` | Remet l’état à zéro (debug et tests) |

**`ReviewOutcome`** (classe scellée) : `ReviewRequested`, `ReviewNotEligible(reasons)`, `ReviewUnavailable(reason)` (pas de Play Store, app pas installée depuis le Play Store, pas d’activité), `ReviewFailed(error)`.

**`IneligibilityReason`** (enum) : `notInitialized`, `tooFewLaunches`, `tooFewDaysSinceInstall`, `tooFewSignificantEvents`, `cooldownActive`, `versionCapReached`, `totalCapReached`, `alreadyRequestedThisSession`, `suppressed`.

**Mode debug** : `init(debug: ReviewDebug(forceEligible: true, logToConsole: true))`. `forceEligible` contourne les règles mais pas le quota de Google ; il est ignoré en release (`kReleaseMode`).

## Règles de déclenchement

Une demande part seulement si toutes les conditions sont vraies. `checkEligibility()` les évalue toutes, sans s’arrêter à la première, pour que le debug montre chaque raison de refus.

| Ordre | Condition | Défaut | Raison de refus |
| --- | --- | --- | --- |
| 1 | `init()` a été appelé | — | `notInitialized` |
| 2 | Pas de suspension en cours (`suppressFor`) | — | `suppressed` |
| 3 | Aucune demande déjà envoyée dans cette session | 1 par session | `alreadyRequestedThisSession` |
| 4 | Nombre de lancements ≥ `minLaunches` | 5 | `tooFewLaunches` |
| 5 | Jours depuis la première installation ≥ `minDaysSinceInstall` | 3 | `tooFewDaysSinceInstall` |
| 6 | Événements significatifs depuis la dernière demande ≥ `minSignificantEvents` | 3 | `tooFewSignificantEvents` |
| 7 | Temps écoulé depuis la dernière demande ≥ `cooldown` | 30 jours | `cooldownActive` |
| 8 | Demandes pour la version actuelle < `maxRequestsPerVersion` | 1 | `versionCapReached` |
| 9 | Demandes au total < `maxRequestsTotal` | 4 | `totalCapReached` |

La disponibilité (Play Store, source d’installation, activité) est vérifiée **après** les règles, au moment de l’appel natif. Elle donne `ReviewUnavailable`, pas un refus de règle.

**État persistant** (`ReviewState`, immuable, sérialisé en JSON sous une seule clé versionnée `kito_app_review.v1`) : `launchCount`, `significantEvents`, `firstSeenAt`, `lastRequestAt`, `totalRequests`, `requestsByVersion`, `lastVersion`, `suppressedUntil`.

**Règles de comptage**

- Un lancement = un appel à `init()` par processus. Un retour d’arrière-plan ne compte pas.
- `significantEvents` revient à 0 après chaque demande envoyée.
- Date d’installation : `firstInstallTime` natif si disponible, sinon `firstSeenAt` (premier `init()`).
- Changement de version détecté à `init()` : le compteur de la nouvelle version part de 0 ; les autres compteurs ne bougent pas.
- État illisible ou corrompu : on repart d’un état vide, on émet un `ReviewEvent.error`, et on ne lève jamais d’exception.

## Jalons

Trois jalons mènent à la 0.1.0 sur pub.dev, précédés d’un J0 de mise en place. Claude Code s’arrête à chaque porte et attend ta validation.

| Jalon | Périmètre | Porte de validation |
| --- | --- | --- |
| J0 · Mise en place | Plugin créé (Android seul, Kotlin), pubspec, analyse, Gradle en Kotlin DSL avec Kotlin intégré, arborescence, app d’exemple, `CLAUDE.md`, ADR, hook de formatage, CI | `flutter analyze` à 0 ; `example` compile en APK ; dry-run sans warning hors README |
| J1 · Pont natif Android | `KitoAppReviewPlugin.kt` (4 méthodes, `ActivityAware`), `ReviewEngine`, `MethodChannelReviewEngine`, `FakeReviewEngine`, modèles `AppInfo` et erreurs ; tests Kotlin avec `FakeReviewManager` de Play Core | Tests Dart et Kotlin verts ; l’app d’exemple installée via le partage interne d’app lance la carte de notation sur ton téléphone ; `openStoreListing` ouvre la bonne fiche |
| J2 · Règles et état | `ReviewRules`, évaluation, `Eligibility`, `ReviewState` et `ReviewStateStore`, `SharedPreferencesReviewStore`, horloge injectable, `suppressFor`, flux `ReviewEvent`, mode debug | Chaque condition testée dans les deux sens avec une horloge factice ; couverture 100 % de `rules/` et `state/` ; état corrompu géré sans exception |
| J3 · Documentation et publication 0.1.0 | App d’exemple avec panneau de debug (état, raisons, boutons), README avec encadré conformité et guide de test Play Store, dartdoc complète, CHANGELOG | 160/160 pub points en dry-run ; puis intégration dans une de tes apps, via la piste de test interne |

## Qualité et tests

Toute la logique se teste en Dart sans téléphone. Seul le pont natif demande un vrai appareil et une app distribuée par le Play Store.

- **Tests Dart** : règles, état et façade avec `FakeReviewEngine`, un faux store en mémoire et une horloge factice. Le canal natif est testé avec `TestDefaultBinaryMessengerBinding` (noms de méthodes, arguments, conversion des erreurs). Utiliser le skill `flutter-widget-testing`.
- **Tests Kotlin** : `android/src/test`, JUnit, avec le `FakeReviewManager` fourni par Play Core pour simuler la demande et le lancement de la carte sans le Play Store.
- **Test réel** : la carte ne s’affiche que pour une app installée depuis Google Play. On utilise le partage interne d’app de la Play Console pour l’app d’exemple au J1, puis une piste de test interne au J3. Le guide de test officiel de Google précise ce que permet chaque canal (affichage, envoi d’avis, quota) : Claude Code le relit au J1 et résume la procédure dans le README.
- **Analyse** : `very_good_analysis` côté Dart ; avertissements Kotlin traités comme des erreurs dans `build.gradle.kts`.
- **CI** : format, analyze, tests Dart, `./gradlew test` dans `example/android`, `dart pub publish --dry-run`.
- **pub.dev** : objectif 160/160 ; `topics: [review, rating, in-app-review, google-play, android]` ; licence MIT ; publisher vérifié ; SemVer avec 0.x jusqu’à l’usage réel dans deux apps.
- **Validation des jalons** : skill `flutter-package-gate` à chaque porte ; skill `pub-release` pour publier.

## Règles et anti-patterns pour Claude Code

Ce bloc va tel quel dans le `CLAUDE.md` du dépôt.

**Toujours**

- Lire cette spec et les ADR avant chaque jalon, et s’arrêter à la porte pour validation
- Garder toute la logique en Dart ; le Kotlin se limite aux quatre méthodes du canal
- Passer par `ReviewEngine` : aucun `MethodChannel` hors de `lib/src/engine/`
- Convertir toute erreur native en `ReviewOutcome` ; `requestIfEligible()` et `openStoreListing()` ne lèvent jamais d’exception vers l’app
- Injecter horloge, store et moteur ; aucun `DateTime.now()` en dehors de `clock.dart`
- Garder les dépendances Play Core et Gradle à jour, avec le Kotlin intégré
- Mettre à jour `CHANGELOG.md` et la dartdoc dans le même commit que le code

**Jamais**

- Ajouter une question, une boîte de dialogue ou un écran avant ou autour de la carte de notation, ou un filtrage « utilisateurs satisfaits d’abord », même sur demande d’un exemple
- Proposer `requestIfEligible()` derrière un bouton dans l’exemple ou le README ; le bouton utilise `openStoreListing()`
- Afficher une surcouche pendant la carte ou tenter de la fermer
- Affirmer dans l’API ou la doc que la carte « s’est affichée » ou que l’utilisateur « a noté »
- Ajouter une dépendance autre que `shared_preferences` (ni `in_app_review`, ni `package_info_plus`, ni `url_launcher`)
- Écrire du Java ou une configuration Gradle en Groovy
- Laisser `forceEligible` actif en release
- Laisser des `print` ; utiliser le logger interne activé par `ReviewDebug.logToConsole`
