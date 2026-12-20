# kito_app_review_example

App de démonstration du plugin `kito_app_review` (Android uniquement).

## Lancer l'app

1. Branche un téléphone Android avec le débogage USB activé, ou démarre un émulateur.
2. Depuis ce dossier :

   ```sh
   flutter pub get
   flutter run
   ```

Pour produire un APK de debug : `flutter build apk --debug`.

L'`applicationId` est `com.kito.kito_app_review_example`. Il sert au partage interne d'app sur la Play Console : ne pas le changer.
