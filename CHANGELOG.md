## 0.0.1

- Mise en place initiale du dépôt.
- Pont natif Android : disponibilité, infos de l'app, flux de notation Google Play et ouverture de la fiche.
- `ReviewEngine` et `MethodChannelReviewEngine`, avec des erreurs typées (`ReviewEngineException`).
- `FakeReviewEngine` dans `package:kito_app_review/testing.dart`, pour les tests des apps.
- Règle R8 fournie avec le plugin : sans elle, `review-ktx` 2.0.2 fait échouer les builds release.
