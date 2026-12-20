# 0004 — ReviewEngine abstrait

## Contexte

La logique Dart doit se tester sans canal natif. Le même principe existe déjà avec `PlayerEngine` dans kito_player.

## Décision

Une interface `ReviewEngine` sépare la logique Dart du canal : `MethodChannelReviewEngine` en production, `FakeReviewEngine` dans les tests. Le plugin n'est pas fédéré.

## Conséquences

- Aucun `MethodChannel` hors de `lib/src/engine/`.
- Pas de dépendance directe à `plugin_platform_interface`.
- Une autre implémentation peut être injectée par `init(engine: ...)`.
