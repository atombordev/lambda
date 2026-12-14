# Thermal Transmittance Calculator — Project Plan

## Purpose

Define an architectural tool for assembling a wall from construction layers and calculating its thermal transmittance (U-value). Phase 1 is a practical calculator using the EN ISO 6946 method; it does not claim regulatory certification or replace a complete building-physics assessment.

## Existing constraints and reference

- The repository currently contains only a minimal `README.md`; it has no application code, architecture, dependency choices, or test setup to extend. No framework or existing behavior is assumed by this plan.
- The supplied reference, [Uszamito.html](https://depo.bercsenyi.bme.hu/extra/Uszamito.html), could not be inspected: direct page access was denied in this session, and web search did not return source-grounded details about its calculator. Its interface, formula, and defaults are therefore not treated as requirements.
- The target platform and rollout strategy are undecided. More than one platform may be considered, but a multi-platform requirement has not been confirmed.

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

## Open decisions

1. Which platform or platforms should be targeted, and what rollout sequence is appropriate? A multi-platform implementation is not yet a requirement.
2. Which exact generic starter materials and conductivity values should be included, and which acceptable sources, citations, and provenance records support each value?
3. For Phase 2, what indoor/outdoor temperature defaults, curve model and presentation, and explicit assumptions should be used?
