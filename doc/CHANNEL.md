# Contrat du canal `kito_app_review`

Un seul `MethodChannel`, nommé `kito_app_review`. Les deux côtés suivent ce tableau.

| Méthode | Arguments | Réponse en cas de succès | Codes d'erreur possibles |
| --- | --- | --- | --- |
| `isAvailable` | aucun | `bool` | aucun : toute erreur interne donne `false` |
| `getAppInfo` | aucun | `Map` : `versionName` (String), `versionCode` (int), `firstInstallTime` (int, ms epoch), `installerPackage` (String ou null) | `app_info_failed` |
| `requestReview` | aucun | `null` quand le flux de Google est terminé | `no_activity`, `already_in_progress`, `review_flow_failed` |
| `openStoreListing` | aucun | `bool` (une activité a été ouverte) | aucun : toute erreur donne `false` |

## Précisions

- **Message d'erreur :** il reprend celui de l'exception d'origine. Il sert au debug, pas à l'affichage.
- **`isAvailable` :** `true` seulement si le Play Store est installé **et** si l'app a été installée par lui.
- **`getAppInfo` :** les quatre clés sont toujours présentes. `versionName` est vide si l'app n'en déclare pas.
- **`requestReview` :** une réponse `null` ne dit ni que la carte s'est affichée, ni que l'utilisateur a noté. Google ne donne pas cette information.
- **Moteur Flutter détaché :** un flux en cours est annulé, et l'appel ne reçoit pas de réponse.

## Où sont les constantes

| Côté | Noms et codes |
| --- | --- |
| Kotlin | `ChannelContract.kt` |
| Dart | `MethodChannelReviewEngine` (méthodes), `ReviewEngineErrorCode` (codes) |

Côté Dart, un code absent du tableau devient `ReviewEngineErrorCode.unknown`, et le message garde le code reçu. Une réponse de `getAppInfo` mal formée devient `appInfoFailed`.
