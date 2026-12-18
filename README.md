# Lambda

Lambda is a Flutter proof-of-concept for assembling a layered exterior wall
and calculating its thermal transmittance (U-value). It targets Web, Android,
and Linux from one shared application.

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

## Calculator and presentation

The app starts with an empty wall. Add layers in outside-to-inside order,
search the offline catalog by material name, category, manufacturer, or
product type, select a reference,
and enter a positive thickness in
centimeters. Conductivity is fixed by the catalog. Results recalculate as the
assembly changes; incomplete or invalid layers suppress both the U-value and
the wall-section schematic. The schematic's segment widths are proportional
to entered thickness.

The result uses the POC model described below and displays two decimal places.
The interface includes the fixed surface resistances, each selected material's
provenance and limitations, and a clear preliminary-data notice. The design is
an adaptive four-card layout with explicit light and dark themes. Wall data is
held in memory for the current app session and is not saved. The calculator
header follows the [design guide](design-guide/index.html); the wordmark stays
visible and the subtitle is hidden at widths of 700 px and below. Flutter
bundles renamed Latin and symbol subsets of the guide's Chromium fallback fonts
(Liberation 2.1.5 and Noto Sans Math) so it does not depend on host fonts for the
header. See the [font license](assets/fonts/OFL.txt). Layer actions
stay at the trailing edge, and numeric fields stack when labels need more room.

The selector groups materials by category and shows product/manufacturer,
reference status and conductivity; source details remain available after
selection. The snapshot includes representative manufacturer brick, clay-block,
AAC and insulation examples as well as generic and experimental references.
Product values preserve their source qualifiers and are not independently
verified design values; manufacturer reuse terms have not been assessed.
User-facing
interface text and stable-ID material names live in
`lib/l10n/app_en.arb`; English is the only supplied UI translation. Add future
translations as ARB resources and run `flutter gen-l10n` after changing them.
Thickness input and displayed numeric values use the device's locale while the
current UI remains English.
The steady-state temperature profile defaults to 20 °C indoors and −5 °C
outdoors; these editable POC defaults are not standards-required boundary
conditions. It uses the same layer and surface resistances as the U-value,
plots physical layer thickness outside to inside, and lists surface and
interface temperatures. Heat flux is positive from inside to outside. Invalid
walls or temperatures suppress the profile. It is not a transient, moisture,
two-dimensional, or compliance calculation.
The app uses the standalone `material_ui` package. Its Material types differ
from Flutter's deprecated in-SDK Material types, so future dependencies using
the old types may require migration or compatibility work. See the
[Flutter migration guide](https://docs.flutter.dev/release/breaking-changes/material-ui-and-cupertino-ui).

The [material reference catalog](assets/materials.json) is a replaceable
illustrative snapshot, not a design-value database. See
[catalog documentation](assets/README.md) for sources, licensing, limitations,
and validation. Catalog provenance and limitations are available from each
selected layer in the app.

## Calculation core

The UI-independent Dart core in `lib/domain/thermal_calculation.dart` accepts
an ordered list of catalog IDs and thicknesses in centimeters. It resolves
fixed catalog conductivities, returns ordered layer resistances, total
resistance and an unrounded U-value, or throws a typed `CalculationException`
with a code and, where applicable, the affected layer index. The layer editor
uses the same core and maps invalid input to localized feedback. Catalog
parsing similarly reports a `CatalogException` with a code and field path;
catalog loading failures are shown with a retry action.

The model assumes homogeneous planar layers in an external vertical wall,
one-dimensional steady-state heat flow, and surface resistances of 0.13 and
0.04 m²·K/W. The catalog is illustrative and neither it nor this simplified
model establishes full EN ISO 6946 conformance or suitability for construction
design. See the [catalog documentation](assets/README.md) for limitations.