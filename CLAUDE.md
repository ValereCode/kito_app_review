# kito_app_review

Plugin Flutter **Android uniquement** qui affiche la carte de notation Google Play (Play In-App Review API) au bon moment, selon des règles configurables, en respectant strictement les consignes de Google. Il est destiné à pub.dev et remplace `in_app_review`. La source de vérité est [`doc/SPEC.md`](doc/SPEC.md) ; les décisions figées sont dans [`doc/adr/`](doc/adr/).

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

## Commandes utiles

| But | Dossier | Commande |
| --- | --- | --- |
| Format | racine | `dart format lib test example/lib example/test` |
| Analyse (plugin et exemple) | racine | `flutter analyze` |
| Tests Dart | racine | `flutter test` |
| Tests de l'exemple | `example/` | `flutter test` |
| Tests Kotlin | `example/android/` | `./gradlew :kito_app_review:testDebugUnitTest` |
| Vérification avant publication | racine | `dart pub publish --dry-run` |
| Lancer l'exemple | `example/` | `flutter run` |

Les tests Kotlin ont besoin du wrapper Gradle, qui n'est pas versionné. Après un clone, lancer d'abord `flutter build apk --debug --config-only` dans `example/`.

Sous Windows, `dart format .` échoue dès que `example/build/` existe : certains chemins dépassent 260 caractères. Utiliser la commande du tableau.

## Skills à utiliser

- `flutter-package-gate` : à la fin de chaque jalon.
- `flutter-widget-testing` : pour tout test Dart.
- `pub-release` : pour publier.
