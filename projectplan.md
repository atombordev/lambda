# Thermal Transmittance Calculator — Project Plan

## Purpose

Define an architectural tool for assembling a wall from construction layers and calculating its thermal transmittance (U-value). Phase 1 is a practical calculator using the EN ISO 6946 method; it does not claim regulatory certification or replace a complete building-physics assessment.

## Existing constraints and reference

- The repository currently contains only a minimal `README.md`; it has no application code, architecture, dependency choices, or test setup to extend. No framework or existing behavior is assumed by this plan.
- Earlier access to [Uszamito.html](https://depo.bercsenyi.bme.hu/extra/Uszamito.html) failed, but subsequent inspection succeeded. It shows ordered layers from outside to inside, thickness/material selection, a U-value result, a temperature-drop canvas, storage, and historical regulatory comparisons. Use its interactions as inspiration only: do not copy its code or data, adopt storage, or treat historical regulation as current requirements.
- The user selected Flutter/Dart with a Web-first rollout. Android and Linux packaged applications are subsequent targets, using shared application code with platform-specific builds and validation.

## Product requirements

### Phase 1 — Layered-wall U-value calculator

- Let an architectural user compose a wall from an ordered list of layers and add or remove layers. Show the physical layer order clearly; changing order alone does not change the one-dimensional Phase 1 U-value.
- Provide a curated starter catalog limited to representative generic masonry/brick, insulation, and plaster entries. Selecting an entry supplies its fixed thermal conductivity; users cannot override the catalog value. Each value must have traceable source/citation and provenance and be clearly labelled a generic reference value, not a manufacturer product declaration. Do not invent or ship unsupported material values.
- Collect each layer’s thickness in SI units, primarily centimeters. Catalog conductivity \(\lambda\) is in W/(m·K). Label units and convert thickness from centimeters to meters for calculation.
- Calculate using the EN ISO 6946 method, including the applicable internal and external surface resistances for the wall calculation conditions. For the one-dimensional layered assembly, calculate each layer resistance as \(R_i = d_i / \lambda_i\), where \(d_i\) is in meters, then \(R_\mathrm{total} = R_\mathrm{si} + \sum R_i + R_\mathrm{se}\) and \(U = 1 / R_\mathrm{total}\). Do not omit the surface resistances or imply regulatory certification, a particular standard edition, or an unspecified jurisdictional requirement.
- Display the resulting U-value in W/(m²·K), rounded to two decimal places. Retain full calculation precision internally; rounding is for display only. Show the ordered layer assembly and enough calculation context, including the applicable surface-resistance basis, to make the result understandable.
- Recalculate when a layer is added, removed, or its thickness/material changes. Reordering may update the assembly presentation, but must not be represented as changing the one-dimensional U-value.
- Validate that required inputs are present, finite, and positive; thickness and catalog conductivity must use consistent SI units. Apply the surface resistances applicable under the EN ISO 6946 wall calculation conditions; do not treat them as editable material conductivities. Do not show a calculated result for an incomplete or invalid assembly; identify the affected layer or value and explain the correction needed.
- Keep the result suitable for preliminary architectural comparison and state the calculation basis and assumptions. Do not present it as a compliance determination.
- Keep data session-only. Do not add save/load, accounts, or synchronization.

### Phase 2 — Temperature-drop visualization

- Add a separate visualization based on the same ordered layers and thermal properties as the Phase 1 assembly.
- Let the user edit indoor and outdoor boundary temperatures. Numeric defaults and the curve’s exact model, presentation, and assumptions remain to be decided for this phase.
- Show how temperature changes through the layers, with layer boundaries identifiable and the relationship between the curve and the assembly clear.
- Use an agreed resistance model and state its assumptions. Do not present the visualization as transient simulation or as authoritative beyond that model.
- Keep this phase separate from the initial U-value release; the calculator must be useful without the visualization.

## Acceptance criteria

### Phase 1

- A user can compose a wall using representative masonry/brick, insulation, and plaster catalog entries, with editable layer thicknesses in centimeters and fixed catalog \(\lambda\) values in W/(m·K).
- Each starter catalog value is accompanied by traceable provenance and a citation, and is labelled a generic reference value rather than a manufacturer declaration.
- For a valid assembly, the calculator applies the EN ISO 6946 method, including applicable surface resistances, and displays the U-value in W/(m²·K) to two decimal places while retaining full precision for calculation.
- The displayed U-value responds to adding, removing, or changing the material or thickness of a layer. Reordering layers changes only their displayed order and does not change the one-dimensional Phase 1 result.
- Equivalent supported thickness values after unit conversion yield the same unrounded result. Missing, non-numeric, non-finite, zero, or negative thicknesses and invalid material selections prevent a result and receive actionable feedback.
- The assembly, units, generic-reference nature of catalog values, and calculation basis are clear. The result is not described as regulatory certification or compliance approval.
- Wall data exists only for the current session; no account, save/load, or sync feature is included.

### Phase 2

- A user can edit indoor and outdoor boundary temperatures; agreed defaults, model, and presentation are stated when this phase is scoped.
- For a valid assembly and boundary temperatures, the chart follows the layer order, identifies interfaces, and shows temperature change consistent with the agreed resistance model.
- Changing a layer or boundary temperature updates the visualization, and invalid or incomplete inputs are surfaced rather than plotted as valid results.

## Explicit non-goals

- Implementing the calculator or chart is outside this document-only handoff.
- Regulatory pass/fail assessment, professional certification, and claims of compliance are out of scope.
- The initial scope does not include thermal bridges, multi-dimensional heat flow, moisture or condensation analysis, transient/dynamic simulation, or whole-building energy modeling.
- Manufacturer-specific product declarations and user-overridable catalog conductivity are out of scope for Phase 1.
- Accounts, persistence beyond the current session, and synchronization are out of scope.
- The temperature-drop visualization is not part of Phase 1.

## Implementation plan

This is a documentation-only handoff. The technology selection is confirmed; the architecture and narrowly scoped calculation model below are implementation recommendations, not authorization to start coding or claims of full EN ISO 6946 conformance.

### Catalog sources and initialization

An open source can provide a partial seed, but openness alone does not establish suitability as a design conductivity value. Review both redistribution rights and the meaning/reference conditions of each entry before including it. Standards are not automatically open datasets.

| Candidate | Verified findings | Recommendation and release constraint |
|---|---|---|
| [LBNL Modelica Buildings solids](https://github.com/lbl-srg/modelica-buildings/blob/master/Buildings/HeatTransfer/Data/Solids.mo) | Generic Brick and InsulationBoard records are available. They do not establish complete plaster coverage or automatic suitability as EN/ISO design values. GypsumBoard has `k=0.16` in its record but `k=0.58` in its description. Gypsum board is not plaster. | Consider consistent, reviewed records as a partial seed only. Hold inconsistent entries until resolved; do not silently select a value or substitute board for plaster. |
| [LBNL license](https://github.com/lbl-srg/modelica-buildings/blob/master/Buildings/UsersGuide/License.mo) | Modified three-clause BSD terms include an added contribution paragraph. Redistribution is allowed subject to the stated notices and conditions. | Preserve required notices and record the actual license; do not describe it as unmodified BSD-3-Clause or clearance for unrelated sources. |
| [EnergyPlus ASHRAE materials](https://github.com/NatLabRockies/EnergyPlus/blob/develop/datasets/ASHRAE_2005_HOF_Materials.idf) | Broader dataset explicitly derived from ASHRAE 2005 Handbook tables. | Review dataset-specific provenance and rights before import. Software open-source licensing is not blanket clearance for handbook-derived data. |
| [baubook data sourcing](https://www.baubook.info/en/data-sourcing) | Relevant physical reference and product data, free registration, and XML/API access are available; interface agreement terms apply. | Possible source for review, not established here as freely redistributable. No live API integration is needed. |
| [ISO 10456](https://www.iso.org/standard/40966.html) and [ISO copyright](https://www.iso.org/copyright.html) | Declared/design values and reference conditions are distinct; standards content is copyright-protected. | Use lawfully accessed standards to review suitability, not as permission to reproduce protected tables. |
| [ÖKOBAUDAT downloads](https://www.oekobaudat.de/en/service/downloads.html) | Primarily LCA/EPD-oriented data. | Do not assume a ready generic conductivity catalog or established licensing for the proposed use. |

Recommend a small, curated, bundled and versioned JSON snapshot rather than runtime downloads. No exact catalog size or complete source selection is approved. Exact entries, especially plaster, their rights, and suitability for the calculation basis remain release gates.

Each reviewed entry should include a stable ID, name, category, conductivity in W/(m·K), and generic/reference status. Record applicable temperature, moisture, density, or source limitations where relevant; explicitly identify unknown conditions rather than inventing them. Include source record/path, pinned release or commit, retrieval date, citation, attribution, and license provenance. Review and add entries directly; a general importer, database, live sync, or backend is unnecessary for this seed.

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
- Bundle the reviewed JSON catalog as an application asset. Decode and validate it into typed domain data, expose provenance to the user, and keep selected conductivity fixed.
- Keep the wall assembly in memory for the current session. UI state owns editing; domain functions own validation, cm-to-m conversion, layer resistance, total resistance including applicable surface resistances, and U-value calculation.
- Return explicit validation failures for invalid or empty assemblies; never substitute a fabricated material value or show a stale result as valid.
- Retain full numerical precision throughout the domain core. Apply two-decimal U-value formatting only at the display boundary.
- Share the layer editor, result/provenance display, catalog, and calculation across targets. Use the same adaptive interface, adjusting layouts for screen size and touch, keyboard, and pointer input. Limit platform-specific code to requirements discovered during builds or interaction checks.
- Keep Flutter's generated platform integration files in the repository, without placing business logic in them. Review catalog changes and provenance as carefully as code changes.

### Planned repository layout

The following is an illustrative starting structure for one repository across all three platforms, not a description of files that already exist:

```text
lambda/
├── lib/
│   ├── main.dart          # Application entry point
│   ├── domain/            # Layers, materials, validation, and calculations
│   ├── catalog/           # Load and validate bundled material data
│   └── ui/                # Layer editor, results, shared presentation
├── assets/
│   └── materials.json     # Reviewed values and source metadata
├── test/
│   ├── domain/            # Calculation and validation tests
│   ├── catalog/           # Data integrity tests
│   └── ui/                # Interaction tests
├── web/                   # Web-specific Flutter files
├── android/               # Android-specific Flutter files
├── linux/                 # Linux-specific Flutter files
├── projectplan.md
├── pubspec.yaml           # Dart/Flutter dependencies and assets
└── README.md
```

Keep the calculation core independent of the interface and platform APIs so the later temperature visualization can reuse it. Use focused tests for calculation behavior, catalog integrity, and user interactions.

### Proposed calculation scope to confirm

Start with homogeneous planar layers in an external vertical wall under a one-dimensional steady-state model. This is a proposed restriction, not a newly approved product decision. Before coding the calculation, confirm the applicable standard edition, wall conditions, surface-resistance values and basis, any applicable corrections, and independent reference cases. Resolve how generic reference conductivities may be used and label their limitations.

Do not represent the simple layer-sum model as covering every assembly in EN ISO 6946. Reject unsupported assembly types rather than silently treating them as homogeneous layers. Surface-resistance constants and physical catalog values must come from reviewed sources; this document supplies none.

### Ordered milestones and release gates

1. **Review the catalog and calculation basis.** Confirm the proposed wall scope, standard edition/application assumptions, applicable surface resistances and corrections, and independently worked numerical examples. Review and select representative masonry/brick, insulation, and plaster entries with licensing and physical provenance. Gate: no disputed or unsupported values, and no unresolved suitability issue hidden behind a successful result.
2. **Establish the Flutter project and early target checks, once implementation is authorized.** Verify Web, Android, and Linux toolchain/build compatibility early, before UI investment. Review plugins across all three targets and prefer avoiding unnecessary plugins. Gate: basic builds on each target, or a recorded platform-specific blocker resolved before claiming target readiness.
3. **Implement the pure Dart domain core and bundled catalog.** Cover unit conversion, catalog integrity, input validation, layer resistance, applicable surface resistances, total resistance, and unrounded U-value. Gate: independent numerical examples agree within a justified numerical tolerance; conversion, invalid/empty assembly, order invariance, and no-premature-rounding cases pass.
4. **Implement the Flutter layer editor and result/provenance view.** Support adding/removing layers, material selection, thickness editing, ordered presentation, fixed conductivity, actionable errors, and a two-decimal result. Gate: focused interaction checks prove valid editing works and invalid edits cannot leave a misleading result; citations and generic-reference labels are visible.
5. **Release Web first, then package Android and Linux.** Validate the Web build and deployment, followed by separately built and validated Android/Linux packages. Check keyboard/pointer use on Web/Linux and touch/numeric input on Android, layout, layer editing, result formatting, provenance access, and session-only behavior. Gate: each released target passes its own build and interaction checks; one platform's success does not imply another's readiness.
6. **Scope and implement Phase 2 only when authorized.** Reuse the layer/resistance core for a steady-state temperature chart with editable indoor/outdoor temperatures. Decide defaults, exact model and presentation, including surface/interface depiction. Gate: independent temperature examples and boundary/interface consistency agree with the approved model, with invalid-input feedback and per-target interaction checks.

## Unresolved decisions and stop condition

1. Confirm the proposed homogeneous external vertical-wall restriction, applicable standard edition, surface-resistance values/conditions and corrections, and independent numerical reference cases.
2. Select the exact sourced generic starter catalog, including plaster, and resolve licensing, attribution, reference conditions, inconsistencies, and suitability for design calculations.
3. Resolve concrete Web deployment and Android/Linux packaging details during the authorized platform checks; Flutter/Dart and the Web-first sequence are already selected.
4. For Phase 2, decide indoor/outdoor defaults, steady-state curve model, presentation, and explicit assumptions.

Stop this task after saving and reviewing this document. Do not scaffold an app, fetch/import a production dataset, implement calculations, add dependencies, or open a PR. Later implementation requires authorization; physical-data and calculation-basis gates must be resolved before shipping a calculator.
