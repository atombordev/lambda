# Lambda design reference

Open [index.html](index.html) directly in a browser; no server, build, network,
or dependencies are needed. Use the top-right button (also operable with Tab and
Space/Enter) to switch between the explicit light and dark palettes. The page
starts in light mode each time. It is an offline, static visual reference: the
layer editor, result and schematic do not calculate or edit anything.

The sample uses the existing [illustrative catalog](../assets/README.md): 25 cm
brick at 0.89 W/(m·K), 10 cm insulation board at 0.03 W/(m·K), and 1.5 cm
laboratory-reference gypsum plaster at 0.2444 W/(m·K), outside to inside. The
displayed 0.26 W/(m²·K) is rounded from `1 / (0.04 + 0.25/0.89 +
0.10/0.03 + 0.015/0.2444 + 0.13)`. The drawing is illustrative; the plaster
specimen and other catalog values are not product declarations or general
design values. The model is not a claim of full standards compliance.

## Translating to Flutter

This guide changes no Flutter implementation. The existing `appTheme` and
`MaterialApp` in `lib/main.dart` are provisional. When implementation is
authorized, translate the CSS tokens into explicit light and dark `ThemeData`
and `ColorScheme` values, including surface, on-surface, outline, primary and
focus colors. Use `theme`, `darkTheme` and an accessible theme control; do not
rely on color alone for meaning. Result-card colors are separate from regular
surfaces. The actual source of truth for the example palettes is `styles.css`:

| Token | Light | Dark | Role |
| --- | --- | --- | --- |
| page | `#ddd9d1` | `#181614` | Background and wide gutters |
| header | `#f0ede7` | `#201d1a` | Slim top bar |
| surface | `#f7f4ee` | `#282421` | Detached cards |
| ink | `#203039` | `#f2ede5` | Primary text |
| muted | `#59646a` | `#c6bdb2` | Supporting text |
| accent | `#aa451e` | `#ff9a68` | Terracotta accents and focus |
| result | `#343a30` | `#292c23` | High-emphasis U-value card |
| line | `#d6d1c8` | `#514a43` | Outlines and dividers |

Use a system serif for display headings and a legible system sans-serif for
body, labels and values; no font assets are required. The page uses a roughly
8 px spacing rhythm, 24–30 px card padding, 24 px desktop gutters, 7 px card
corners, restrained borders and subtle shadow. At wide widths the editor is
larger than the right result/schematic column, with assumptions full width.
Use `LayoutBuilder` or equivalent adaptive widgets to stack the main columns
around 1050 logical pixels and individual rows/cards on smaller screens.
Treat the breakpoint as a starting point, not a device category; check text
scaling, keyboard focus, touch targets and narrow widths in the real app.

English text here is sample content, not a localization source. Preserve the
Flutter ARB localization approach, locale-aware numbers and translated material
names. Future functional UI must follow the POC's validation, fixed catalog
conductivities, provenance and limitations in [the project plan](../projectplan.md).
