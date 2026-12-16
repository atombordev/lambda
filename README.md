# lambda

This is an early Flutter application foundation for Web, Android, and Linux.
The screen and theme are provisional; the calculator UI is not implemented.

## Setup and checks

Install Flutter 3.50.3 (stable) and its bundled Dart SDK. For Android, install
JDK 21 and the Android SDK (including platform 36, Build-Tools 36, and NDK
28.2.13676358), and accept the SDK licenses. For Linux,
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

For `flutter run -d chrome`, run `flutter doctor -v` and `flutter devices` to
check that web support is enabled and a browser is detected. Flutter may not
find Chromium automatically even when it is on `PATH`. On Linux, if Chromium
is installed, point Flutter at its executable for the command, for example:

```sh
CHROME_EXECUTABLE="$(command -v chromium-browser)" flutter run -d chrome
```

Use the actual executable path if it has a different name. If web support is
disabled, enable it with `flutter config --enable-web`, then check devices
again. Alternatively, `flutter run -d web-server` serves the app for manual
opening in a browser, with more limited debugging. No browser is required for
`flutter build web`.
Android and Linux builds require their respective host toolchains; a successful
Web build does not verify either target. Android uses AGP 9's built-in Kotlin
and new DSL; future Android plugins must be compatible with them.

## Presentation and localization

The offline [light and dark design reference](design-guide/README.md) shows a
proposed calculator layout and its translation to Flutter; it is not an
implemented calculator.

Colors and button styles live in `appTheme` in `lib/main.dart`. They are
intentionally provisional and can be changed when the visual design is ready.
User-facing screen text lives in `lib/l10n/app_en.arb`; add locale ARB files
there for future translations. Run `flutter gen-l10n` before checks or builds
and after changing translations. English is the only translation currently supplied.
The app uses the standalone `material_ui` package. Its Material types differ
from Flutter's deprecated in-SDK Material types, so future dependencies using
the old types may require migration or compatibility work. See the
[Flutter migration guide](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui).

The [material reference catalog](assets/materials.json) is a replaceable
snapshot, not a design-value database. See [catalog documentation](assets/README.md)
for sources, licensing, limitations, and validation. The catalog and its
attribution are bundled, and `loadBundledCatalog` loads them for future UI use.

## Calculation core

The UI-independent Dart core in `lib/domain/thermal_calculation.dart` accepts
an ordered list of catalog IDs and thicknesses in centimeters. It resolves
fixed catalog conductivities, returns ordered layer resistances, total
resistance and an unrounded U-value, or throws a typed `CalculationException`
with a code and, where applicable, the affected layer index. Catalog parsing
similarly reports a `CatalogException` with a code and field path; asset
loading errors propagate to the caller. These codes can be mapped to localized
messages by a future UI.

The model assumes homogeneous planar layers in an external vertical wall,
one-dimensional steady-state heat flow, and surface resistances of 0.13 and
0.04 m²·K/W. The catalog is illustrative and neither it nor this simplified
model establishes full EN ISO 6946 conformance or suitability for construction
design. See the [catalog documentation](assets/README.md) for limitations.