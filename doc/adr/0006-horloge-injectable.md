# 0006 — Horloge injectable

## Contexte

Plusieurs règles dépendent du temps : jours depuis l'installation, délai entre demandes, suspension. Un test ne peut pas attendre 30 jours.

## Décision

Le temps passe par une interface `ReviewClock`, injectée par `init(clock: ...)`.

## Conséquences

- Aucun `DateTime.now()` en dehors de `lib/src/clock.dart`.
- Chaque règle de délai se teste dans les deux sens avec une horloge factice.
