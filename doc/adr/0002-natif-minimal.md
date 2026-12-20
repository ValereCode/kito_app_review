# 0002 — Natif minimal

## Contexte

Le code natif demande un vrai appareil et une app distribuée par le Play Store pour être testé de bout en bout. La logique Dart se teste sans téléphone.

## Décision

Le Kotlin ne fait que quatre choses : lancer la carte, ouvrir la fiche, dire si c'est disponible, lire les infos de l'app. Aucune règle métier côté natif.

## Conséquences

- Toutes les règles et tout l'état vivent en Dart et se testent avec `flutter test`.
- Le code Kotlin reste court et peu coûteux à maintenir.
- Une nouvelle règle ne modifie jamais le Kotlin.
