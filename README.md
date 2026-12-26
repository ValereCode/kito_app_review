# kito_app_review

[![pub package](https://img.shields.io/pub/v/kito_app_review.svg)](https://pub.dev/packages/kito_app_review)

Affiche la carte de notation Google Play au bon moment, selon des règles configurables, en respectant strictement les consignes de Google.

**Android uniquement.** iOS est prévu, mais pas encore livré.

> ### Ce que ce plugin ne fera jamais
>
> - **Poser une question avant ou pendant la carte** (« Vous aimez l'app ? », « Noteriez-vous 5 étoiles ? »). Google l'interdit.
> - **Filtrer les utilisateurs satisfaits** pour ne montrer la carte qu'à eux. Aucune API ne le permet.
> - **Déclencher la carte depuis un bouton.** Le quota de Google est peut-être déjà atteint, et le bouton ne ferait alors rien. Un bouton « Noter l'app » doit ouvrir la fiche Play Store.
>
> Voir les [consignes officielles de Google](https://developer.android.com/guide/playcore/in-app-review).

## Fonctionnalités

- Carte de notation Google Play, via l'API Play In-App Review et un code Kotlin propre au plugin.
- Ouverture de la fiche Play Store, pour un bouton « Noter l'app ».
- Règles prudentes et configurables : lancements, jours depuis l'installation, moments positifs, délai entre deux demandes, plafonds.
- Résultats typés, et un flux d'événements pour l'analytique.
- Aucune dépendance en dehors de `shared_preferences`.

## Installation

```yaml
dependencies:
  kito_app_review: ^0.1.0
```

L'app doit utiliser :

- Flutter 3.50 ou plus ;
- Android Gradle Plugin 9 ou plus, avec le Kotlin intégré (`android.builtInKotlin=true`) ;
- Java 17 et `minSdk` 24 ou plus.

## Utilisation

Trois appels suffisent. Le plugin décide seul s'il est temps de demander.

```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Au démarrage : charge l'état et compte un lancement.
  await KitoAppReview.instance.init();
  runApp(const MyApp());
}

// Après un moment positif : export réussi, niveau terminé…
KitoAppReview.instance.logEvent('export_success');

// À un moment calme du parcours, jamais sur un bouton.
final outcome = await KitoAppReview.instance.requestIfEligible();
```

Quel que soit le résultat, l'app continue normalement et n'affiche rien à ce sujet. Aucune méthode ne lève d'exception.

### Bouton « Noter l'app »

Un bouton ouvre la fiche Play Store. Il ne lance jamais la carte de notation.

```dart
TextButton(
  onPressed: KitoAppReview.instance.openStoreListing,
  child: const Text("Noter l'app"),
)
```

En debug, une erreur est signalée dans la console si `requestIfEligible()` est appelée moins d'une seconde après un tap.

## Règles

Une demande part seulement si toutes les conditions sont vraies. Les valeurs par défaut sont volontairement prudentes.

```dart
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
```

| Condition | Défaut | Raison du refus |
| --- | --- | --- |
| `init()` a été appelé | — | `notInitialized` |
| Aucune pause en cours (`suppressFor`) | — | `suppressed` |
| Aucune demande dans cette session | 1 par session | `alreadyRequestedThisSession` |
| Lancements ≥ `minLaunches` | 5 | `tooFewLaunches` |
| Jours depuis l'installation ≥ `minDaysSinceInstall` | 3 | `tooFewDaysSinceInstall` |
| Événements depuis la dernière demande ≥ `minSignificantEvents` | 3 | `tooFewSignificantEvents` |
| Temps depuis la dernière demande ≥ `cooldown` | 30 jours | `cooldownActive` |
| Demandes pour cette version < `maxRequestsPerVersion` | 1 | `versionCapReached` |
| Demandes au total < `maxRequestsTotal` | 4 | `totalCapReached` |

À savoir :

- Un lancement est un appel à `init()` par processus. Un retour d'arrière-plan ne compte pas.
- Les événements repartent de zéro après chaque demande envoyée.
- La version est le `versionName` de l'app, ou son `versionCode` s'il est vide.
- Une demande qui échoue ne compte pas : les règles en autorisent une autre.
- `checkEligibility()` donne toutes les raisons de refus, sans rien envoyer.

### Suspendre les demandes

Après une erreur ou un moment négatif, bloque toute demande pendant un temps. Une pause plus longue déjà en cours est conservée.

```dart
KitoAppReview.instance.suppressFor(const Duration(days: 7));
```

## Résultats

`requestIfEligible()` renvoie un `ReviewOutcome`. Google ne dit jamais si la carte s'est affichée, ni si l'utilisateur a laissé un avis : aucun résultat ne le prétend.

| Résultat | Signification |
| --- | --- |
| `ReviewRequested` | La demande a été envoyée au Play Store. |
| `ReviewNotEligible(reasons)` | Les règles refusent la demande, pour toutes ces raisons. |
| `ReviewUnavailable(reason)` | Les règles l'acceptent, mais l'appareil ne le permet pas : `noStore`, `notInstalledFromStore` ou `noActivity`. |
| `ReviewFailed(error)` | Le Play Store a renvoyé une erreur. |

## Événements

`events` décrit tout ce que fait le plugin, pour l'analytique. Abonne-toi avant `init()` pour ne rien manquer.

```dart
KitoAppReview.instance.events.listen((event) {
  switch (event) {
    case ReviewRequestSent(:final version):
      analytics.log('review_request_sent', {'version': version});
    case ReviewErrorOccurred(:final error):
      crashReporter.log(error);
    default:
      break;
  }
});
```

| Événement | Quand |
| --- | --- |
| `ReviewLaunchCounted` | `init()` a compté un lancement. |
| `ReviewSignificantEventLogged` | `logEvent()` a compté un moment positif. |
| `ReviewRequestSent` | Une demande a été envoyée au Play Store. |
| `ReviewRequestRefused` | Les règles ont refusé une demande. |
| `ReviewRequestUnavailable` | L'appareil ne permet pas la demande. |
| `ReviewErrorOccurred` | Quelque chose a échoué ; le plugin continue. |

## Mode debug

```dart
await KitoAppReview.instance.init(
  debug: const ReviewDebug(forceEligible: true, logToConsole: true),
);
```

- `forceEligible` ignore les règles, mais pas le quota de Google. Il est sans effet en release.
- `logToConsole` écrit chaque événement dans la console.
- `state` donne l'état conservé, et `reset()` remet tout à zéro.

L'[app d'exemple](example/lib/main.dart) a un panneau de debug : état, raisons de refus et journal des événements.

## Stockage

L'état tient dans une seule clé `shared_preferences`, `kito_app_review.v1`. Pour utiliser le stockage de ton app, implémente `ReviewStateStore` :

```dart
await KitoAppReview.instance.init(store: MyReviewStateStore());
```

Un état illisible est remplacé par un état vide, avec un événement `ReviewErrorOccurred`.

## Tester ton app

`package:kito_app_review/testing.dart` fournit un faux Play Store, un stockage en mémoire et une horloge que tu fais avancer.

```dart
final engine = FakeReviewEngine();
final clock = FakeReviewClock(DateTime.utc(2026));
final review = KitoAppReview.forTesting();
await review.init(
  store: MemoryReviewStateStore(),
  engine: engine,
  clock: clock,
);

clock.advance(const Duration(days: 30));
expect(await review.requestIfEligible(), isA<ReviewNotEligible>());
```

Le mode debug signale tout appel à `requestIfEligible()` moins d'une seconde après un tap. Si ton test de widget simule une tâche lancée par un tap, comme un export, fais avancer `clock` de la durée de cette tâche, comme le ferait le temps réel.

## Tester la carte sur un vrai téléphone

La carte ne s'affiche que pour une app installée par Google Play.

| Installation | Carte | Envoi de l'avis | Quota de Google |
| --- | --- | --- | --- |
| `flutter run` ou `adb` | non | non | sans objet |
| Partage interne d'app | oui | non, le bouton d'envoi est désactivé | recommandé par Google pour l'éviter |
| Piste de test interne | oui | pas de blocage annoncé | non appliqué |
| Production | selon Google | oui, avis public | appliqué, valeur non publiée |

1. Rends l'app disponible au moins sur la piste de test interne de la Play Console.
2. Installe-la depuis le Play Store, par cette piste ou par le partage interne d'app.
3. Atteins un moment où les règles sont remplies : `checkEligibility()` et `forceEligible` aident en debug.

Si la carte n'apparaît pas, vérifie d'abord ces points : le compte a-t-il déjà noté l'app ? Est-ce le compte principal du téléphone ? L'app est-elle dans sa bibliothèque Google Play ? Le guide complet, [doc/TESTING.md](doc/TESTING.md), donne les étapes et les autres causes.

## Limites

- Google ne dit ni si la carte s'est affichée, ni si l'utilisateur a noté.
- Google limite le nombre d'affichages par utilisateur, sans publier ce quota.
- Seul Google Play est pris en charge, sur Android.

## Licence

[MIT](LICENSE)
