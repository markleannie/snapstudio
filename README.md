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

## Local data and permissions

Captured frames, finished strips, preferences, and gallery metadata are stored locally. SNAPSTUDIO requests camera access when the booth opens and Photos access only when a user chooses Save to Photos. Sharing is initiated only from the native share sheet.

## Project layout

- `lib/features/` contains Home, Booth, Capture, Editor, Gallery, and Settings screens.
- `lib/core/models/` contains the template and filter definitions.
- `lib/core/services/composition_service.dart` renders filtered high-resolution strips.
- `lib/core/data/app_database.dart` owns the local Drift/SQLite gallery metadata.
- `lib/core/state/studio_state.dart` holds session state and local preferences.
