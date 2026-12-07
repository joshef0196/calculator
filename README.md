# calculator

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Publishing to Google Play

1. Create an upload key once, and keep the file and passwords safe. If you
   lose them you cannot update the app.

   ```
   keytool -genkey -v -keystore %USERPROFILE%\upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
   ```

2. Create `android/key.properties` (it is git-ignored):

   ```
   storePassword=<the keystore password>
   keyPassword=<the key password>
   keyAlias=upload
   storeFile=C:/Users/<you>/upload-keystore.jks
   ```

3. Raise `version` in `pubspec.yaml` for every upload (for example
   `1.0.1+2`; the number after `+` must always go up).

4. Build the bundle and upload
   `build/app/outputs/bundle/release/app-release.aab` in Play Console:

   ```
   flutter build appbundle
   ```
