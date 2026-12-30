# Caffino

A coffee ordering project with a Flutter customer app and a local café server. The approved V5 browser design is included in [server/index.html](server/index.html) so the original remains available for comparison.

## Flutter app

Open the mobile folder in VS Code. This project uses Flutter 3.50.4 and Dart 3.14.4. Run these commands in a terminal at the repository root.

```sh
cd mobile
flutter pub get
flutter run -d chrome
```

For an Android device or a running emulator, use `flutter devices` and then `flutter run -d DEVICE_ID`. The first build may download SDK and Gradle components.

Tap the Caffino wordmark to replay the milk pour, or tap the cup to change its latte art. The centre button opens BrewAI. The menu supports filters, saved items, drink options and a pickup bag. The default demo saves favourites, the bag and test receipts on the device. Use sample names. Advance the demo status in My orders to try the passport. BrewAI filters the menu locally. It has no cloud model connected.

## Original V5 and staff workflow

Open server/index.html directly for the offline V5 demo. To try the SQLite server with Node 24, use a separate terminal at the project root.

```sh
cd server
npm ci
npm test
npm start
```

Open [the local café](http://localhost:8080/). See [the server guide](server/README.md) for optional Google sign-in and staff access. The browser app includes Google account support, staff queue and a name preview tool. Those features are not yet ported to the Flutter client.

## Android debug orders

An optional guest submission flow connects Android to the server over USB or an emulator using adb reverse. With only your selected Android device connected, run the following from mobile while the server is running.

```sh
adb reverse tcp:8080 tcp:8080
flutter run --dart-define=API_URL=http://127.0.0.1:8080
```

Use a debug build. This sends real requests to the local test database. Flutter displays submitted receipts locally. Check live staff status through the browser. To remove the development tunnel, run `adb reverse --remove tcp:8080`. For Flutter Web use the default offline demo. The API connection above is for Android.

## Tests

Run `flutter test` from mobile and `npm test` from server with the local server stopped. Node tests use a temporary database. Build Flutter Web with `flutter build web --no-web-resources-cdn`. Host the resulting build/web directory on a local HTTP server for browser testing.

## Design notes

The milk pour is a bundled 24 fps animation rendered from the original V5 canvas code. The cup, coffee photography, textures and typefaces are bundled assets. Native Flutter controls, spacing and icon shapes may differ from the web design. The Android project uses development signing only. This is a local learning project. Payments, production accounts, AWS deployment and Bedrock are outside this build.

Font notices are included in mobile/assets. Keep database files, local settings, API tokens and signing keys out of Git.
