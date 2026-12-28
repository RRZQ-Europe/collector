# Collector for Android

Open the folder containing settings.gradle in Android Studio. Use the bundled JDK and Android SDK platform 37. The minimum Android version is 9 (API 28).

Run `./gradlew assembleDebug` to build an installable test APK in app/build/outputs/apk/debug. Use the Android Studio signed bundle or APK workflow with your own signing key for distribution. Run `node tests/model.cjs` to check the data model.

## Using Collector

Tap + to create a collection. Long-press or swipe a crate to rename it, change its local cover, or delete it. Without a cover, the first item's main photo fills the frame. Open Fields to configure a collection. Use arrows to reorder fields and photos, the star to select a main photo, and one line per dropdown choice. Tap a photo to enlarge it.

The settings gear opens REST sync. Enter the server base URL without /api and the user key, turn on Sync and tap Save or Sync now. Prefer HTTPS. Test connection checks /api/alive without sending the key. A successful check alone does not validate credentials. Changing the server or key can upload existing local records to that space. Use a disposable test space before connecting important data. Local data stays on this device when sync is disabled. Uninstalling or clearing app data removes local records and photos.

## Implementation and verification

MainActivity hosts bundled HTML, CSS and JavaScript with Android WebView. It handles private atomic JSON storage, JPEG files, Android Keystore encryption of the saved key, activity lifecycle, camera and document picker intents, and HTTP calls. The interface uses the supplied iOS artwork and translation catalog. Some strings remain English. Reordering controls and dialogs differ from SwiftUI. The app does not use iCloud.

The client schedules sync after changes and on activation. It pushes changed records including deletion timestamps, transfers photos separately, and pulls from five minutes before the last server timestamp. A newer updatedAt wins. It does not run as an always-on background service.

Tested on an Android 17 emulator with synthetic data and a local mock REST server. Production server compatibility, physical camera hardware, and complete localization coverage remain unverified.
