## 0.1.0

Première version publique.

- `KitoAppReview` : `init`, `logEvent`, `requestIfEligible`, `checkEligibility`, `suppressFor`, `openStoreListing`, `events`, `state` et `reset`. Aucune méthode ne lève d'exception.
- `ReviewRules` : lancements, jours depuis l'installation, événements significatifs, délai entre demandes, plafonds par version et au total, une demande par session.
- Résultats typés (`ReviewOutcome`) et flux d'événements (`ReviewEvent`) pour l'analytique.
- État conservé avec `shared_preferences`, ou avec ton propre `ReviewStateStore`. Un état illisible repart de zéro.
- Une demande qui échoue ne compte pas.
- `ReviewDebug` : ignorer les règles (sans effet en release) et écrire les événements dans la console.
- En debug, une erreur est signalée si `requestIfEligible()` est appelée moins d'une seconde après un tap.
- Pont natif Android en Kotlin : disponibilité, infos de l'app, carte de notation Google Play et fiche du Play Store.
- Règle R8 fournie avec le plugin : sans elle, `review-ktx` 2.0.2 fait échouer les builds release.
- `package:kito_app_review/testing.dart` : `FakeReviewEngine`, `MemoryReviewStateStore` et `FakeReviewClock`, pour les tests des apps.
- App d'exemple avec un panneau de debug.
