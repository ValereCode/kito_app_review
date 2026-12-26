# kito_app_review_example

Demo app for the `kito_app_review` plugin (Android only).

## Running the app

1. Plug in an Android phone with USB debugging turned on, or start an emulator.
2. From this folder:

   ```sh
   flutter pub get
   flutter run
   ```

To build a debug APK: `flutter build apk --debug`.

The `applicationId` is `com.kito.kito_app_review_example`. It is used for internal app sharing in the Play Console: do not change it.

To see the review card, the app must be installed from Google Play: see [doc/TESTING.md](../doc/TESTING.md).
