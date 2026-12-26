# Tester la carte de notation sur un vrai téléphone

La carte ne s'affiche que pour une app installée par Google Play. Ce guide utilise l'app d'exemple, `com.kito.kito_app_review_example`.

Sources : [Test in-app reviews](https://developer.android.com/guide/playcore/in-app-review/test), [quotas](https://developer.android.com/guide/playcore/in-app-review#quotas), [partage interne d'app](https://support.google.com/googleplay/android-developer/answer/9844679).

## Ce que permet chaque canal

| Installation | `isAvailable` | Carte | Envoi de l'avis | Quota |
| --- | --- | --- | --- | --- |
| `flutter run` ou `adb` | `false` | non prévue | non | sans objet |
| Partage interne d'app | `true` | oui | **non**, le bouton d'envoi est désactivé | recommandé par Google pour l'éviter |
| Piste de test interne | `true` | oui | pas de blocage annoncé par Google | non appliqué |
| Production | `true` | selon Google | oui, avis public | appliqué, valeur non publiée |

## 1. Préparer la Play Console (une seule fois)

Google demande que l'`applicationId` soit disponible **au moins sur la piste de test interne**, même pour tester avec le partage interne d'app.

1. Créer l'app dans la Play Console.
2. Créer une clé d'upload. La Play Console refuse sur ses pistes un build signé avec la clé de debug. `keytool` est fourni avec Android Studio :

   ```powershell
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore "$env:USERPROFILE\kito-upload.jks" -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

3. Créer `example/android/key.properties`. Ce fichier et la clé sont ignorés par git : ne jamais les publier.

   ```properties
   storePassword=<mot de passe>
   keyPassword=<mot de passe>
   keyAlias=upload
   storeFile=C:\\Users\\<utilisateur>\\kito-upload.jks
   ```

4. Produire le build (étape 2) et l'envoyer dans **Tester et publier > Tests > Tests internes**.
5. Ajouter son compte Google à la liste des testeurs, ouvrir le lien d'inscription, puis installer l'app une fois depuis le Play Store. Elle entre ainsi dans la bibliothèque Google Play du compte.

## 2. Produire le build

Depuis `example/` :

```powershell
flutter build appbundle --release --build-number=1
```

Le fichier est `example/build/app/outputs/bundle/release/app-release.aab`.

| | Piste de test interne | Partage interne d'app |
| --- | --- | --- |
| Format | AAB | AAB ou APK |
| Mode | release | release ou debug |
| Signature | clé d'upload | n'importe laquelle, Google signe à nouveau |
| `--build-number` | plus grand à chaque envoi | peut être réutilisé |

Sans `key.properties`, le build release est signé avec la clé de debug. Cela suffit pour le partage interne.

## 3. Partager et installer

1. Sur le téléphone, activer le partage interne : Play Store > **Paramètres** > **À propos**, toucher 7 fois la version du Play Store, puis activer **Partage interne d'app**.
2. Envoyer l'AAB sur la [page de partage interne](https://play.google.com/console/internal-app-sharing) et copier le lien. Il expire après 60 jours et sert à 100 personnes au plus.
3. Désinstaller toute version installée par câble : sa signature est différente.

   ```powershell
   adb uninstall com.kito.kito_app_review_example
   ```

4. Ouvrir le lien sur le téléphone et installer l'app depuis le Play Store.

## 4. Ce qu'on doit observer

L'app s'ouvre sur la démo. Ses règles sont raccourcies pour le test : 2 lancements, 2 exports réussis, aucun délai depuis l'installation.

| Action | Attendu |
| --- | --- |
| Ouvrir l'app, la fermer complètement, la rouvrir | le panneau de debug compte 2 lancements |
| « Exporter une photo », deux fois | après le 2ᵉ export, la carte de notation apparaît ; le journal indique « demande envoyée au Play Store » |
| Exporter une 3ᵉ fois | aucune carte ; le journal indique pourquoi la demande est refusée |
| « Noter l'app » | le Play Store s'ouvre sur `com.kito.kito_app_review_example` |
| « Tout réinitialiser » | tout repart de zéro, pour refaire le test |

L'icône en forme de clé, en haut à droite, ouvre l'écran « Diagnostic natif ». Il appelle le Play Store directement, sans aucune règle :

| Action | Attendu |
| --- | --- |
| Ouvrir l'écran | `isAvailable` = `true`, `installerPackage` = `com.android.vending` |
| « Lancer le flux natif (diagnostic) » | la carte de notation apparaît ; le journal affiche « flux terminé » une fois qu'elle est fermée |
| « Ouvrir la fiche Play Store » | le Play Store s'ouvre sur `com.kito.kito_app_review_example` |

### Ce qui est normal

- **Impossible d'envoyer l'avis** avec le partage interne : Google désactive le bouton.
- **Fiche « introuvable »** tant que l'app n'est pas publiée, ou si le compte n'est pas testeur. L'important est que le Play Store s'ouvre sur le bon identifiant.
- **« flux terminé » sans carte.** Google ne dit jamais si la carte s'est affichée.

### La carte n'apparaît pas

Le quota limite le nombre d'affichages par utilisateur. Google ne publie pas sa valeur et peut la changer. Il n'est pas appliqué sur la piste de test interne. Vérifier donc d'abord les autres causes données par Google :

1. L'`applicationId` n'est pas disponible sur la piste de test interne.
2. L'app n'est pas dans la bibliothèque Google Play du compte : l'installer une fois depuis le Play Store.
3. Le compte choisi dans le Play Store n'est pas le compte principal du téléphone.
4. Le compte a déjà noté l'app : supprimer l'avis dans le Play Store.
5. Le compte est protégé (compte d'entreprise, par exemple) : utiliser un compte Gmail.
6. Le Play Store ou les services Google Play ont été installés à la main.

## Pourquoi `isAvailable` vaut `false` avec `flutter run`

`flutter run` installe l'app par câble. Le Play Store n'est donc pas sa source d'installation, et `installerPackage` n'est pas `com.android.vending`. Or `isAvailable` exige que le Play Store soit présent **et** qu'il ait installé l'app. C'est le comportement attendu, pas une panne.

Dans la démo, le journal affiche alors « demande impossible : app non installée par le Play Store » quand les règles sont remplies.

Dans l'écran de diagnostic, « Lancer le flux natif » répond quand même « flux terminé », sans carte ni erreur (constaté sur un Pixel 6 sous Android 17). Une réponse sans erreur ne prouve donc rien : c'est `isAvailable` qui dit si la carte peut s'afficher.

Les boutons restent utilisables : « Ouvrir la fiche Play Store » ouvre le Play Store, qui affiche « Élément introuvable » tant que l'app n'est pas publiée.
