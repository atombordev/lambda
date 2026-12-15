# lambda

This is an early Flutter application foundation for Web, Android, and Linux.
The screen and theme are provisional; the calculator is not implemented.

## Setup and checks

Install Flutter 3.35.6 (stable) and its bundled Dart SDK. For Android, install
JDK 21 and the Android SDK (including platform 36), and accept the SDK licenses. For Linux,
install Clang, CMake, Ninja, pkg-config, and GTK 3 development libraries.
See the [Flutter installation guide](https://docs.flutter.dev/get-started/install)
for platform-specific prerequisites. Run `flutter doctor -v` to inspect them.

```sh
flutter pub get
flutter gen-l10n
flutter analyze
flutter test
flutter run -d chrome
flutter build web
flutter build apk --debug
flutter build linux --debug
```

Chrome is required for `flutter run -d chrome`, but not for `flutter build web`.
Android and Linux builds require their respective host toolchains; a successful
Web build does not verify either target.

## Presentation and localization

Colors and button styles live in `appTheme` in `lib/main.dart`. They are
intentionally provisional and can be changed when the visual design is ready.
User-facing screen text lives in `lib/l10n/app_en.arb`; add locale ARB files
there for future translations. Flutter generates localization classes with
`flutter gen-l10n` or during a build. English is the only translation currently supplied.

The [material reference catalog](assets/materials.json) is a replaceable
snapshot, not a design-value database. See [catalog documentation](assets/README.md)
for sources, licensing, limitations, and validation. The catalog and its
attribution are bundled for later use; the foundation does not yet load them.