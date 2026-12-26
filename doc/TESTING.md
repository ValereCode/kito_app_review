# Testing the review card on a real phone

The card can only appear for an app installed from Google Play. This guide uses the example app, `com.kito.kito_app_review_example`.

Sources: [Test in-app reviews](https://developer.android.com/guide/playcore/in-app-review/test), [quotas](https://developer.android.com/guide/playcore/in-app-review#quotas), [internal app sharing](https://support.google.com/googleplay/android-developer/answer/9844679).

## What each channel allows

| Install channel | `isAvailable` | Card | Review submission | Quota |
| --- | --- | --- | --- | --- |
| `flutter run` or `adb` | `false` | not expected | no | not applicable |
| Internal app sharing | `true` | yes | **no**, the submit button is disabled | Google recommends this channel to avoid it |
| Internal test track | `true` | yes | no block documented by Google | not enforced |
| Production | `true` | up to Google | yes, as a public review | enforced, value not published |

## 1. Set up the Play Console (once)

Google requires the `applicationId` to be available **at least on the internal test track**, even to test through internal app sharing.

1. Create the app in the Play Console.
2. Create an upload key. The Play Console refuses, on its tracks, a build signed with the debug key. `keytool` ships with Android Studio:

   ```powershell
   & "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkey -v -keystore "$env:USERPROFILE\kito-upload.jks" -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

3. Create `example/android/key.properties`. Git ignores this file and the key: never publish them.

   ```properties
   storePassword=<password>
   keyPassword=<password>
   keyAlias=upload
   storeFile=C:\\Users\\<user>\\kito-upload.jks
   ```

4. Build the app (step 2) and upload it to **Test and release > Testing > Internal testing**.
5. Add your Google account to the testers list, open the opt-in link, then install the app once from the Play Store. This puts it in the account's Google Play library.

## 2. Build the app

From `example/`:

```powershell
flutter build appbundle --release --build-number=1
```

The file is `example/build/app/outputs/bundle/release/app-release.aab`.

| | Internal test track | Internal app sharing |
| --- | --- | --- |
| Format | AAB | AAB or APK |
| Mode | release | release or debug |
| Signing | upload key | any key, Google signs it again |
| `--build-number` | higher on each upload | can be reused |

Without `key.properties`, the release build is signed with the debug key. That is enough for internal app sharing.

## 3. Share and install

1. On the phone, turn on internal app sharing: Play Store > **Settings** > **About**, tap the Play Store version 7 times, then turn on **Internal app sharing**.
2. Upload the AAB on the [internal sharing page](https://play.google.com/console/internal-app-sharing) and copy the link. It expires after 60 days and works for at most 100 people.
3. Uninstall any version installed by cable: its signature is different.

   ```powershell
   adb uninstall com.kito.kito_app_review_example
   ```

4. Open the link on the phone and install the app from the Play Store.

## 4. What you should see

The app opens on the demo. Its rules are shortened for testing: 2 launches, 2 successful exports, no delay since install.

| Action | Expected |
| --- | --- |
| Open the app, close it completely, open it again | the debug panel counts 2 launches |
| "Export a photo", twice | after the 2nd export, the review card appears; the log says "request sent to the Play Store" |
| Export a 3rd time | no card; the log says why the request is refused |
| "Rate the app" | the Play Store opens on `com.kito.kito_app_review_example` |
| "Reset everything" | everything starts again from zero, to run the test again |

The wrench icon, top right, opens the "Native diagnostics" screen. It calls the Play Store directly, without any rule:

| Action | Expected |
| --- | --- |
| Open the screen | `isAvailable` = `true`, `installerPackage` = `com.android.vending` |
| "Run the native flow (diagnostics)" | the review card appears; the log shows "flow finished" once it is closed |
| "Open the Play Store listing" | the Play Store opens on `com.kito.kito_app_review_example` |

### What is normal

- **The review cannot be submitted** with internal app sharing: Google disables the button.
- **Listing "not found"** as long as the app is not published, or if the account is not a tester. What matters is that the Play Store opens on the right ID.
- **"flow finished" without a card.** Google never tells whether the card appeared.

### The card does not appear

The quota limits how often each user sees the card. Google does not publish its value and may change it. It is not enforced on the internal test track. So check Google's other causes first:

1. The `applicationId` is not available on the internal test track.
2. The app is not in the account's Google Play library: install it once from the Play Store.
3. The account selected in the Play Store is not the phone's primary account.
4. The account has already reviewed the app: delete the review in the Play Store.
5. The account is restricted (a work account, for example): use a Gmail account.
6. The Play Store or Google Play services were sideloaded.

## Why `isAvailable` is `false` with `flutter run`

`flutter run` installs the app by cable. The Play Store is therefore not its install source, and `installerPackage` is not `com.android.vending`. Yet `isAvailable` requires the Play Store to be present **and** to have installed the app. This is expected behavior, not a failure.

In the demo, the log then shows "request not possible: app not installed by the Play Store" once the rules are met.

On the diagnostics screen, "Run the native flow" still answers "flow finished", with no card and no error (observed on a Pixel 6 running Android 17). An answer without an error therefore proves nothing: `isAvailable` is what tells whether the card can appear.

The buttons still work: "Open the Play Store listing" opens the Play Store, which shows "Item not found" as long as the app is not published.
