# Thermal Transmittance Calculator — Project Plan

## Purpose

Define a proof-of-concept (POC) for assembling a wall from construction layers and calculating its thermal transmittance (U-value). Phase 1 uses a simplified, EN ISO 6946-inspired calculation; it is not verified full compliance, regulatory certification, or a substitute for building-physics assessment.

## Existing constraints and reference

- The repository contains a Flutter application, a versioned [material catalog](assets/materials.json), its [documentation](assets/README.md), license notice, and Python validation script.
- Earlier access to [Uszamito.html](https://depo.bercsenyi.bme.hu/extra/Uszamito.html) failed, but subsequent inspection succeeded. It shows ordered layers from outside to inside, thickness/material selection, a U-value result, a temperature-drop canvas, storage, and historical regulatory comparisons. Use its interactions as inspiration only: do not copy its code or data, adopt storage, or treat historical regulation as current requirements.
- The user selected Flutter/Dart with a Web-first rollout. Android and Linux packaged applications are subsequent targets, using shared application code with platform-specific builds and validation.

## Product requirements

### Phase 1 — Layered-wall U-value calculator

- Let an architectural user compose a wall from an ordered list of layers and add or remove layers. Show the physical layer order clearly; changing order alone does not change the one-dimensional Phase 1 U-value.
- Use the bundled, replaceable POC catalog, including generic, experimental and manufacturer product references. Selecting an entry supplies its fixed catalog conductivity; users cannot override it. Show source/citation, manufacturer and product type where known, reference status, conditions and limitations. Clearly distinguish product declarations, manufacturer design values and specimen references; do not invent unsupported values or imply standards compliance. Experimental earth, wood and stone measurements describe their particular specimens, not universal material or design values.
- Search the offline catalog by localized name, category, manufacturer or product type, with grouped results showing source status and conductivity.
- Collect each layer’s thickness in SI units, primarily centimeters. Catalog conductivity \(\lambda\) is in W/(m·K). Label units and convert thickness from centimeters to meters for calculation.
- Model a vertical exterior wall with one-dimensional steady-state heat flow through individually homogeneous planar layers. For this POC use \(R_\mathrm{si} = 0.13\) and \(R_\mathrm{se} = 0.04\) m²·K/W. Calculate each layer resistance as \(R_i = d_i / \lambda_i\), where \(d_i\) is in meters, then \(R_\mathrm{total} = R_\mathrm{si} + \sum R_i + R_\mathrm{se}\) and \(U = 1 / R_\mathrm{total}\). These assumptions are not a claim of full standard compliance or universal applicability.
- Display the resulting U-value in W/(m²·K), rounded to two decimal places. Retain full calculation precision internally; rounding is for display only. Show the ordered layer assembly and enough calculation context, including the applicable surface-resistance basis, to make the result understandable.
- Recalculate when a layer is added, removed, or its thickness/material changes. Reordering may update the assembly presentation, but must not be represented as changing the one-dimensional U-value.
- Validate that required inputs are present, finite, and positive; thickness and catalog conductivity must use consistent SI units. Apply the fixed POC surface resistances, not editable material conductivities. Do not show a calculated result for an incomplete or invalid assembly; identify the affected layer or value and explain the correction needed.
- State the calculation basis and assumptions. Results and illustrative data are not certified or suitable for real design or compliance decisions without independent review.
- Provide English initially and prepare the architecture for additional languages. Localize user-visible strings, including material names and validation/errors, and use locale-aware number display and input as appropriate. Stable material identifiers, numeric quantities, and source citations remain language-independent; translations beyond English are future work.
- Keep data session-only. Do not add save/load, accounts, or synchronization.

### Phase 2 — Temperature-drop visualization

- Add a separate visualization based on the same ordered layers and thermal properties as the Phase 1 assembly.
- Let the user edit indoor and outdoor boundary temperatures. The illustrative POC defaults are 20 °C indoors and −5 °C outdoors; they are not standards-required boundary conditions.
- Show how temperature changes through the layers, with layer boundaries identifiable and the relationship between the curve and the assembly clear.
- Use the Phase 1 steady-state resistances: heat flux is (indoor − outdoor temperature) / total resistance, with the fixed surface resistances included. Plot surface and interface temperatures against physical layer thickness, outside to inside. Do not present the visualization as transient simulation or as authoritative beyond that model.
- Keep this phase separate from the initial U-value release; the calculator must be useful without the visualization.

## Acceptance criteria

### Phase 1

- A user can compose a wall using the existing illustrative catalog, including its masonry, insulation, and laboratory plaster references, with editable layer thicknesses in centimeters and fixed catalog \(\lambda\) values in W/(m·K).
- Each catalog value is accompanied by traceable provenance, citation, reference status, conditions and limitations. Product values retain the source's declared or design-value meaning and are not represented as independently certified or universally applicable.
- For a valid assembly, the calculator applies the stated one-dimensional POC model and surface resistances, and displays the U-value in W/(m²·K) to two decimal places while retaining full precision for calculation. A single 20 cm layer at \(\lambda = 0.8\) W/(m·K) yields \(R_\mathrm{total} = 0.42\) m²·K/W and \(U \approx 2.38\) W/(m²·K), before display rounding.
- The displayed U-value responds to adding, removing, or changing the material or thickness of a layer. Reordering layers changes only their displayed order and does not change the one-dimensional Phase 1 result.
- Equivalent supported thickness values after unit conversion yield the same unrounded result. Missing, non-numeric, non-finite, zero, or negative thicknesses and invalid material selections prevent a result and receive actionable feedback.
- The assembly, units, illustrative nature and limitations of catalog values, and calculation basis are clear. The result is not described as safe for real design, regulatory certification, or compliance approval.
- English user-visible text, including material names and errors, uses localization resources; the design supports later languages and locale-aware numeric input and presentation without changing identifiers, quantities, or citations. No additional translations are claimed to exist.
- Wall data exists only for the current session; no account, save/load, or sync feature is included.

### Phase 2

- A user can edit indoor and outdoor boundary temperatures; agreed defaults, model, and presentation are stated when this phase is scoped.
- For a valid assembly and boundary temperatures, the chart follows the layer order, identifies interfaces, and shows temperature change consistent with the agreed resistance model.
- Changing a layer or boundary temperature updates the visualization, and invalid or incomplete inputs are surfaced rather than plotted as valid results.

## Explicit non-goals

- Implementing the calculator or chart is outside this document-only handoff.
- Regulatory pass/fail assessment, professional certification, production-quality data, full standards/physical suitability assessment, and claims of compliance are out of scope. These require separate work before production or design claims.
- The initial scope does not include thermal bridges, multi-dimensional heat flow, moisture or condensation analysis, transient/dynamic simulation, or whole-building energy modeling.
- User-overridable catalog conductivity is out of scope. Manufacturer product examples are included as factual, source-linked POC references; permissions are not represented as cleared, and no production or redistribution-rights conclusion is made.
- Accounts, persistence beyond the current session, and synchronization are out of scope.
- The temperature-drop visualization is not part of Phase 1.

## Implementation plan

This plan is the acceptance and forward-release checklist for Phase 1. The bundled calculation core, illustrative catalog, localized layer editor, result/provenance view, responsive schematic and assumptions are implemented. Platform packaging and additional interaction validation remain target-specific; a full standards-suitability review or production-grade dataset is not a prerequisite for the POC and no production or compliance claim is made.

### Catalog sources and initialization

Use the versioned JSON snapshot, not runtime downloads. Its [catalog documentation](assets/README.md) records source references, attribution, known licensing terms, unknown conditions, exclusions and gaps. The snapshot includes representative manufacturer examples of masonry and insulation, but remains selective. The plaster, adobe, cedar and granite references are particular laboratory specimens rather than broadly representative design values. The snapshot is illustrative POC input, not validated production or design data; source reuse terms for manufacturer product records have not been assessed.

Retain stable IDs, conductivity, reference status, conditions, limitations and traceable source metadata, plus manufacturer and product type where sourced. Preserve applicable open-license notices and source attribution. For manufacturer records, cite factual product data without reproducing expressive source material and do not claim reuse clearance; review source terms before use beyond the POC. Review future additions for provenance, rights, units and physical meaning. Structural validation does not establish physical suitability. A general importer, database, live sync, or backend is unnecessary.

### Technology choice and alternatives

| Option | Source-grounded capabilities | Fit and decision |
|---|---|---|
| Flutter/Dart | Official [supported platforms](https://docs.flutter.dev/reference/supported-platforms) and [Web FAQ](https://docs.flutter.dev/platform-integration/web/faq) cover Web, Android, and Linux. Plugin support still requires platform review. | Selected: one shared Flutter application, Web first, then Android and Linux builds. Offline Web installation/caching is not automatic or requested. |
| TypeScript Web + Tauri | [Tauri](https://v2.tauri.app/start/) supports packaging a web frontend into platform applications. | Viable alternative, not selected; would introduce a different packaging/toolchain path. |
| Python Flet | [Flet publishing](https://flet.dev/docs/publish/) uses Flutter tooling with a Python runtime. | Viable Python-oriented alternative, not selected; it is not simply a dependency-free Python executable. |
| Go Fyne | Fyne documents [Web](https://docs.fyne.io/started/webapp/) and [mobile](https://docs.fyne.io/started/mobile/) targets. | Alternative, not selected; target support and interaction behavior would need their own validation. |

Flutter shares UI and domain code, not one universal binary. Build, package, and validate each target separately. A compiled Flutter Linux application does not imply GTK-native widgets: its Flutter-rendered UI is distinct from a GTK widget application.

### Minimal architecture

- One Flutter application with plain Dart modules for catalog data and a UI-independent domain core; no multiple packages, microservices, backend, FFI, or database unless a later concrete requirement justifies them.
- Bundle the existing JSON catalog as an application asset. Decode and validate it into typed domain data, expose provenance and limitations to the user, and keep selected conductivity fixed.
- Keep the wall assembly in memory for the current session. UI state owns editing; domain functions own validation, cm-to-m conversion, layer resistance, total resistance including the fixed POC surface resistances, and U-value calculation.
- Return explicit validation failures for invalid or empty assemblies; never substitute a fabricated material value or show a stale result as valid.
- Retain full numerical precision throughout the domain core. Apply two-decimal U-value formatting only at the display boundary.
- Use Flutter localization resources for English and future languages, including material names keyed by stable IDs and validation/errors. Keep IDs, numeric quantities, and citations language-independent; parse and format numbers according to the active locale as appropriate.
- Share the layer editor, result/provenance display, catalog, and calculation across targets. Use the same adaptive interface, adjusting layouts for screen size and touch, keyboard, and pointer input. Limit platform-specific code to requirements discovered during builds or interaction checks.
- Keep Flutter's generated platform integration files in the repository, without placing business logic in them. Review catalog changes and provenance as carefully as code changes.

### Repository layout

The repository shares one Flutter application across the supported platforms. The UI, core, catalog, and tests are organized as follows:

```text
lambda/
├── lib/
│   ├── main.dart          # Application entry point and theme switching
│   ├── domain/            # Layers, materials, validation, and calculations
│   ├── catalog/           # Load and validate bundled material data
│   ├── l10n/              # English resources and future translations
│   └── ui/                # Themes, editor, result, and live wall schematic
├── assets/
│   ├── materials.json     # Existing illustrative values and source metadata
│   ├── README.md          # Existing catalog sources and limitations
│   └── MODELICA-LICENSE.txt
├── scripts/
│   └── validate_materials.py  # Existing catalog validator
├── test/
│   ├── thermal_core_test.dart  # Calculation and catalog integrity tests
│   └── widget_test.dart        # Editor and responsive UI interaction tests
├── web/                   # Web-specific Flutter files
├── android/               # Android-specific Flutter files
├── linux/                 # Linux-specific Flutter files
├── projectplan.md
├── pubspec.yaml           # Dart/Flutter dependencies and assets
└── README.md
```

Keep the calculation core independent of the interface and platform APIs so the later temperature visualization can reuse it. Use focused tests for calculation behavior, catalog integrity, localization, and user interactions. The existing Python catalog validation can migrate to Dart once the infrastructure exists, preserving equivalent integrity checks.

### POC calculation scope

Use individually homogeneous planar layers in a vertical exterior wall under a one-dimensional steady-state model, with the fixed surface resistances stated above. For the independent arithmetic check, \(0.20 / 0.8 = 0.25\) m²·K/W, so \(R_\mathrm{total} = 0.13 + 0.25 + 0.04 = 0.42\) m²·K/W and \(U = 1 / 0.42 \approx 2.38\) W/(m²·K) before display rounding.

Do not represent the simple layer-sum model as covering every assembly or correction in EN ISO 6946. Reject unsupported assembly types rather than silently treating them as homogeneous layers. A standard-suitability and physical-data review, including applicable conditions and corrections, is required before production or real-design claims, not before starting the POC.

### Ordered milestones and release gates

1. **Establish the POC basis and catalog.** Completed. Use the stated wall assumptions, fixed resistances, worked example and existing illustrative catalog. Gate: input provenance, attribution and known limitations remain visible and intact; do not present unreviewed data or the POC model as suitable for real design. Complete representative data and full standards review are not POC gates.
2. **Establish the Flutter project and verify target builds.** The shared Flutter app is established. Verify Web, Android, and Linux build compatibility and review any future plugins across all targets. Gate: successful builds and target-specific interaction checks before claiming release readiness; a Web build does not verify Android or Linux.
3. **Implement the pure Dart domain core and bundled catalog.** Implemented and covered by focused tests for unit conversion, catalog integrity, input validation, layer resistance, fixed POC surface resistances, total resistance, and unrounded U-value. Keep the worked example, independent numerical cases, conversion, invalid/empty assembly, order invariance, and no-premature-rounding checks passing.
4. **Implement the Flutter layer editor and result/provenance view.** Implemented with add/remove/reorder, material selection, centimeter thickness editing, fixed conductivity, actionable errors, English localization resources, locale-aware numbers, and a two-decimal result. Focused interaction checks cover valid editing, invalid-result suppression, references/limitations, and future language support.
5. **Release Web first, then package Android and Linux.** Validate the Web build and deployment, followed by separately built and validated Android/Linux packages. Check keyboard/pointer use on Web/Linux and touch/numeric input on Android, layout, layer editing, result formatting, provenance access, and session-only behavior. Gate: each released target passes its own build and interaction checks; one platform's success does not imply another's readiness.
6. **Implement Phase 2.** Reuse the layer/resistance core for a steady-state temperature chart with editable indoor/outdoor temperatures, the POC defaults and surface/interface depiction described above. Gate: independent temperature examples and boundary/interface consistency agree with the model, with invalid-input feedback and per-target interaction checks.

## Unresolved decisions and task boundary

1. Resolve concrete Web deployment and Android/Linux packaging details during the authorized platform checks; Flutter/Dart and the Web-first sequence are already selected.
2. Decide which additional languages and translations to introduce later.
3. Before any production or real-design claims, review applicable standards, corrections, physical suitability, and production-quality data and resolve the documented catalog gaps.

Phase 1 intentionally excludes temperature visualization, production data import, persistence, accounts, synchronization, conductivity overrides, and regulatory pass/fail behavior. Treat the catalog and model as preliminary until the separate standards, data-suitability, and target-release reviews are complete.
