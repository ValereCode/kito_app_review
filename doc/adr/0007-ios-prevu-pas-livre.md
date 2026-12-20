# 0007 — iOS prévu, pas livré

## Contexte

La v1 vise Android. Le support iOS (StoreKit) demande un Mac pour compiler et tester, indisponible pour l'instant.

## Décision

iOS n'est pas livré en v1. Les noms de méthodes du canal et l'API Dart restent neutres : pas de « Play » dans les noms publics.

## Conséquences

- `pubspec.yaml` ne déclare que la plateforme `android`, et le dépôt n'a pas de dossier `ios/`.
- Un `KitoAppReviewPlugin.swift` pourra s'ajouter plus tard sans changement cassant.
