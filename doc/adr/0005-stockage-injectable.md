# 0005 — Stockage injectable

## Contexte

Les compteurs et les dates des demandes doivent survivre au redémarrage de l'app. Certaines apps ont déjà leur propre stockage.

## Décision

Une interface `ReviewStateStore`, avec `SharedPreferencesReviewStore` comme implémentation par défaut. `shared_preferences` est la seule dépendance Dart du plugin.

## Conséquences

- Les tests utilisent un store en mémoire.
- Une app peut fournir son propre stockage par `init(store: ...)`.
- Toute autre dépendance Dart est refusée (`in_app_review`, `package_info_plus`, `url_launcher`…).
