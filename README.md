# SNAPSTUDIO

A local-first Korean-inspired photobooth app for Android and iOS. The app includes a multi-frame camera session, individual retakes, live and exported color looks, a data-driven strip library, caption and sticker decorations, a local SQLite gallery, JPEG/PNG export, and native save/share actions.

## Requirements

- Flutter 3.38.10 or later in the 3.x line
- Dart 3.10.9 or later in the 3.x line
- Android SDK / Android Studio for Android builds
- macOS with Xcode for iOS builds

## Run

```sh
flutter pub get
flutter run
```

## Verify

```sh
flutter analyze
flutter test
flutter build apk --debug
```

The iOS target includes camera and Photos usage descriptions. Build it on macOS with Xcode using `flutter build ios`; an iOS build cannot be produced on Linux.

## Build and install on iPhone with Codemagic

The root-level `codemagic.yaml` defines the `snapstudio-ios-testflight` workflow. It builds a signed iOS IPA on Codemagic and uploads it to TestFlight. Before running it, you need:

- An active Apple Developer Program membership and an app record in App Store Connect with bundle ID `com.snapstudio.snapstudio`.
- An App Store Connect API key with App Manager access.
- A Codemagic secret environment variable group named `snapstudio_ios_signing` containing:
  - `APP_STORE_CONNECT_PRIVATE_KEY`: the contents of the downloaded `.p8` API key file.
  - `APP_STORE_CONNECT_KEY_IDENTIFIER`: the API key's Key ID.
  - `APP_STORE_CONNECT_ISSUER_ID`: the Issuer ID shown in App Store Connect.
  - `CERTIFICATE_PRIVATE_KEY`: a 2048-bit RSA private key in PEM format. Generate it with `ssh-keygen -t rsa -b 2048 -m PEM -f ios_distribution_private_key -q -N ""`, then add the contents of that private key file.

The workflow reads these values directly, so it does not require a named App Store Connect integration in Codemagic. Keep all private keys in Codemagic; do not commit them.

The workflow uses these App Store Connect API key variables to fetch or create the Apple Distribution certificate and App Store provisioning profile during the build. Connect this GitHub repository in Codemagic, scan the branch containing `codemagic.yaml`, and start the `SNAPSTUDIO iOS TestFlight` workflow. After the build finishes and Apple processes it, add your Apple ID as a TestFlight internal tester in App Store Connect. Accept Apple's invitation on your iPhone, install the TestFlight app, then install SNAPSTUDIO from there. Apple signing credentials and API keys belong in Codemagic, never in this repository.

## Local data and permissions

Captured frames, finished strips, preferences, and gallery metadata are stored locally. SNAPSTUDIO requests camera access when the booth opens and Photos access only when a user chooses Save to Photos. Sharing is initiated only from the native share sheet.

## Project layout

- `lib/features/` contains Home, Booth, Capture, Editor, Gallery, and Settings screens.
- `lib/core/models/` contains the template and filter definitions.
- `lib/core/services/composition_service.dart` renders filtered high-resolution strips.
- `lib/core/data/app_database.dart` owns the local Drift/SQLite gallery metadata.
- `lib/core/state/studio_state.dart` holds session state and local preferences.
