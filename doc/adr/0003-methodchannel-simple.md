# 0003 — MethodChannel simple

## Contexte

Le template Flutter propose Pigeon, qui génère du code Dart et Kotlin typé. Le plugin n'a que quatre méthodes natives.

## Décision

Un seul `MethodChannel`, nommé `kito_app_review`, avec les méthodes `isAvailable`, `getAppInfo`, `requestReview` et `openStoreListing`. Pas de Pigeon.

## Conséquences

- Pas de code généré ni de dépendance de génération.
- Les noms de méthodes, les arguments et les conversions d'erreurs ne sont pas vérifiés à la compilation : des tests les couvrent des deux côtés.
