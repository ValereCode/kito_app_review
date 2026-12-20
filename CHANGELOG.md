## 0.0.1

- Mise en place initiale du dépôt.
- Pont natif Android : disponibilité, infos de l'app, flux de notation Google Play et ouverture de la fiche.
- `ReviewEngine` et `MethodChannelReviewEngine`, avec des erreurs typées (`ReviewEngineException`).
- `FakeReviewEngine` dans `package:kito_app_review/testing.dart`, pour les tests des apps.
- `KitoAppReview` : `init`, `logEvent`, `requestIfEligible`, `checkEligibility`, `suppressFor`, `openStoreListing`, `events`, `state` et `reset`.
- `ReviewRules` : lancements, jours depuis l'installation, événements significatifs, délai entre demandes, plafonds par version et au total, une demande par session.
- État conservé avec `shared_preferences`, ou avec ton propre `ReviewStateStore`.
- Une demande qui échoue ne compte pas.
- `ReviewDebug` : ignorer les règles (sans effet en release) et écrire les événements dans la console.
- En debug, une erreur est signalée si `requestIfEligible()` est appelée moins d'une seconde après un tap.
- Règle R8 fournie avec le plugin : sans elle, `review-ktx` 2.0.2 fait échouer les builds release.
