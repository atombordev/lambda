import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lambda/catalog/bundled_catalog.dart';
import 'package:lambda/catalog/material_catalog.dart';
import 'package:lambda/domain/thermal_calculation.dart';
import 'package:lambda/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'calculator_header.dart';
import 'wall_schematic.dart';

typedef MaterialCatalogLoader = Future<MaterialCatalog> Function();

class WallCalculatorScreen extends StatefulWidget {
  const WallCalculatorScreen({
    required this.isDark,
    required this.onToggleTheme,
    this.catalogLoader = loadBundledCatalog,
    super.key,
  });

  final bool isDark;
  final VoidCallback onToggleTheme;
  final MaterialCatalogLoader catalogLoader;

  @override
  State<WallCalculatorScreen> createState() => _WallCalculatorScreenState();
}

class _WallCalculatorScreenState extends State<WallCalculatorScreen> {
  late Future<MaterialCatalog> _catalogFuture;
  final List<_LayerDraft> _layers = [];
  final _indoorTemperature = TextEditingController(text: '20');
  final _outdoorTemperature = TextEditingController(text: '-5');
  int _nextLayerId = 0;

  String get _numberLocale =>
      WidgetsBinding.instance.platformDispatcher.locale.toString();

  @override
  void initState() {
    super.initState();
    _catalogFuture = Future<MaterialCatalog>.sync(widget.catalogLoader);
  }

  @override
  void dispose() {
    _indoorTemperature.dispose();
    _outdoorTemperature.dispose();
    for (final layer in _layers) {
      layer.thickness.dispose();
    }
    super.dispose();
  }

  void _reloadCatalog() {
    setState(() {
      _catalogFuture = Future<MaterialCatalog>.sync(widget.catalogLoader);
    });
  }

  void _addLayer({required bool outer}) {
    setState(() {
      final layer = _LayerDraft(_nextLayerId++);
      if (outer) {
        _layers.insert(0, layer);
      } else {
        _layers.add(layer);
      }
    });
  }

  void _removeLayer(_LayerDraft layer) {
    setState(() {
      _layers.remove(layer);
      layer.thickness.dispose();
    });
  }

  void _moveLayer(int from, int to) {
    if (to < 0 || to >= _layers.length) return;
    setState(() {
      final layer = _layers.removeAt(from);
      _layers.insert(to, layer);
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: CalculatorHeader(
        viewportWidth: MediaQuery.sizeOf(context).width,
        isDark: widget.isDark,
        onToggleTheme: widget.onToggleTheme,
      ),
      body: SafeArea(
        child: FutureBuilder<MaterialCatalog>(
          future: _catalogFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return _CatalogLoading(message: strings.loadingCatalog);
            }
            if (snapshot.hasError || !snapshot.hasData) {
              return _CatalogFailure(
                message: strings.catalogLoadFailed,
                retryLabel: strings.retry,
                onRetry: _reloadCatalog,
              );
            }
            return _buildCalculator(context, snapshot.data!);
          },
        ),
      ),
    );
  }

  Widget _buildCalculator(BuildContext context, MaterialCatalog catalog) {
    final strings = AppLocalizations.of(context)!;
    final validations = _validateLayers(catalog, strings);
    final isValid =
        _layers.isNotEmpty &&
        validations.every(
          (validation) =>
              validation.materialError == null &&
              validation.thicknessError == null,
        );
    ThermalResult? result;
    var calculationFailed = false;
    if (isValid) {
      try {
        result = calculateWall(
          catalog,
          validations.map((validation) => validation.layer!).toList(),
        );
      } on CalculationException {
        calculationFailed = true;
      }
    }
    final indoor = _validateTemperature(_indoorTemperature.text, strings);
    final outdoor = _validateTemperature(_outdoorTemperature.text, strings);
    TemperatureProfile? profile;
    var profileFailed = false;
    if (result != null && indoor.value != null && outdoor.value != null) {
      try {
        profile = calculateTemperatureProfile(
          result,
          indoorTemperature: indoor.value!,
          outdoorTemperature: outdoor.value!,
        );
      } on CalculationException {
        profileFailed = true;
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 1050;
        final horizontalPadding = constraints.maxWidth >= 700 ? 24.0 : 12.0;
        final editor = _LayerEditorCard(
          catalog: catalog,
          layers: _layers,
          validations: validations,
          numberLocale: _numberLocale,
          onAddOuter: () => _addLayer(outer: true),
          onAddInner: () => _addLayer(outer: false),
          onRemove: _removeLayer,
          onMove: _moveLayer,
          onChanged: () => setState(() {}),
        );
        final resultCard = _ResultCard(
          result: result,
          hasLayers: _layers.isNotEmpty,
          calculationFailed: calculationFailed,
          numberLocale: _numberLocale,
        );
        final schematic = _SchematicCard(
          layers: result?.layers,
          hasLayers: _layers.isNotEmpty,
        );
        final temperatureCard = _TemperatureCard(
          wall: result,
          profile: profile,
          profileFailed: profileFailed,
          indoorController: _indoorTemperature,
          outdoorController: _outdoorTemperature,
          indoor: indoor,
          outdoor: outdoor,
          numberLocale: _numberLocale,
          onChanged: () => setState(() {}),
        );
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            horizontalPadding,
            28,
            horizontalPadding,
            36,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: editor),
                        const SizedBox(width: 24),
                        Expanded(
                          flex: 2,
                          child: Column(
                            children: [
                              resultCard,
                              const SizedBox(height: 24),
                              schematic,
                            ],
                          ),
                        ),
                      ],
                    )
                  else ...[
                    editor,
                    const SizedBox(height: 16),
                    resultCard,
                    const SizedBox(height: 16),
                    schematic,
                  ],
                  const SizedBox(height: 24),
                  temperatureCard,
                  const SizedBox(height: 24),
                  _AssumptionsCard(catalogVersion: catalog.version),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  _TemperatureValidation _validateTemperature(
    String input,
    AppLocalizations strings,
  ) {
    if (input.trim().isEmpty) {
      return _TemperatureValidation(error: strings.temperatureRequiredError);
    }
    try {
      final value = _parseLocalizedNumber(
        input.trim(),
        NumberFormat.decimalPattern(_numberLocale),
      );
      if (value.isFinite) return _TemperatureValidation(value: value);
    } on FormatException {
      // Use the same error for malformed and non-finite numeric input.
    }
    return _TemperatureValidation(error: strings.temperatureNumberError);
  }

  List<_LayerValidation> _validateLayers(
    MaterialCatalog catalog,
    AppLocalizations strings,
  ) {
    return [
      for (final draft in _layers) _validateLayer(draft, catalog, strings),
    ];
  }

  _LayerValidation _validateLayer(
    _LayerDraft draft,
    MaterialCatalog catalog,
    AppLocalizations strings,
  ) {
    final material = draft.materialId == null
        ? null
        : catalog.materialById(draft.materialId!);
    String? materialError;
    if (material == null) materialError = strings.chooseMaterialError;

    final text = draft.thickness.text.trim();
    double? thickness;
    String? thicknessError;
    if (text.isEmpty) {
      thicknessError = strings.thicknessRequiredError;
    } else {
      try {
        final format = NumberFormat.decimalPattern(_numberLocale);
        thickness = _parseLocalizedNumber(text, format);
      } on FormatException {
        thicknessError = strings.thicknessNumberError;
      }
      if (thicknessError == null && !thickness!.isFinite) {
        thicknessError = strings.thicknessFiniteError;
      } else if (thicknessError == null && thickness! <= 0) {
        thicknessError = strings.thicknessPositiveError;
      }
    }

    return _LayerValidation(
      materialError: materialError,
      thicknessError: thicknessError,
      layer: material == null || thicknessError != null
          ? null
          : WallLayer(materialId: material.id, thicknessCm: thickness!),
    );
  }
}

class _TemperatureValidation {
  const _TemperatureValidation({this.value, this.error});
  final double? value;
  final String? error;
}

class _LayerDraft {
  _LayerDraft(this.id);

  final int id;
  final TextEditingController thickness = TextEditingController();
  String? materialId;
}

class _LayerValidation {
  const _LayerValidation({
    required this.materialError,
    required this.thicknessError,
    required this.layer,
  });

  final String? materialError;
  final String? thicknessError;
  final WallLayer? layer;
}

class _CatalogLoading extends StatelessWidget {
  const _CatalogLoading({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Semantics(
      label: message,
      liveRegion: true,
      child: const CircularProgressIndicator(),
    ),
  );
}

class _CatalogFailure extends StatelessWidget {
  const _CatalogFailure({
    required this.message,
    required this.retryLabel,
    required this.onRetry,
  });

  final String message;
  final String retryLabel;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, color: Theme.of(context).colorScheme.error),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: Text(retryLabel)),
        ],
      ),
    ),
  );
}

class _LayerEditorCard extends StatelessWidget {
  const _LayerEditorCard({
    required this.catalog,
    required this.layers,
    required this.validations,
    required this.numberLocale,
    required this.onAddOuter,
    required this.onAddInner,
    required this.onRemove,
    required this.onMove,
    required this.onChanged,
  });

  final MaterialCatalog catalog;
  final List<_LayerDraft> layers;
  final List<_LayerValidation> validations;
  final String numberLocale;
  final VoidCallback onAddOuter;
  final VoidCallback onAddInner;
  final ValueChanged<_LayerDraft> onRemove;
  final void Function(int from, int to) onMove;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final compact = MediaQuery.sizeOf(context).width < 700;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(compact ? 16 : 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.layerEditorTitle,
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontFamily: 'serif', fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              strings.layerEditorSubtitle,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: onAddOuter,
                icon: const Icon(Icons.add),
                label: Text(strings.addOuterLayer),
              ),
            ),
            const SizedBox(height: 16),
            if (layers.isEmpty)
              Text(
                strings.emptyAssembly,
                style: Theme.of(context).textTheme.bodyMedium,
              )
            else
              for (final (index, layer) in layers.indexed) ...[
                if (index > 0) const SizedBox(height: 12),
                _LayerEditorRow(
                  key: ValueKey(layer.id),
                  catalog: catalog,
                  layer: layer,
                  index: index,
                  layerCount: layers.length,
                  validation: validations[index],
                  numberLocale: numberLocale,
                  onChanged: onChanged,
                  onRemove: () => onRemove(layer),
                  onMoveUp: () => onMove(index, index - 1),
                  onMoveDown: () => onMove(index, index + 1),
                ),
              ],
            const SizedBox(height: 16),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: OutlinedButton.icon(
                onPressed: onAddInner,
                icon: const Icon(Icons.add),
                label: Text(strings.addInnerLayer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LayerEditorRow extends StatelessWidget {
  const _LayerEditorRow({
    required super.key,
    required this.catalog,
    required this.layer,
    required this.index,
    required this.layerCount,
    required this.validation,
    required this.numberLocale,
    required this.onChanged,
    required this.onRemove,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final MaterialCatalog catalog;
  final _LayerDraft layer;
  final int index;
  final int layerCount;
  final _LayerValidation validation;
  final String numberLocale;
  final VoidCallback onChanged;
  final VoidCallback onRemove;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final material = layer.materialId == null
        ? null
        : catalog.materialById(layer.materialId!);
    final scheme = Theme.of(context).colorScheme;
    final layerColor = schematicLayerColor(scheme, index);
    final layerTextColor =
        ThemeData.estimateBrightnessForColor(layerColor) == Brightness.dark
        ? Colors.white
        : Colors.black;
    final compact = MediaQuery.sizeOf(context).width < 700;
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final badge = Container(
                key: ValueKey('layer-color-${layer.id}'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                decoration: BoxDecoration(
                  color: layerColor,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  strings.layerNumber(index + 1),
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: layerTextColor),
                ),
              );
              final actions = Wrap(
                alignment: WrapAlignment.end,
                children: [
                  IconButton(
                    tooltip: strings.materialReferenceTitle,
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: material == null
                        ? null
                        : () => showDialog<void>(
                            context: context,
                            builder: (context) =>
                                _MaterialProvenance(material: material),
                          ),
                    icon: const Icon(Icons.info_outline),
                  ),
                  IconButton(
                    tooltip: strings.moveLayerUp(index + 1),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: index == 0 ? null : onMoveUp,
                    icon: const Icon(Icons.arrow_upward),
                  ),
                  IconButton(
                    tooltip: strings.moveLayerDown(index + 1),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: index == layerCount - 1 ? null : onMoveDown,
                    icon: const Icon(Icons.arrow_downward),
                  ),
                  IconButton(
                    tooltip: strings.removeLayer(index + 1),
                    style: IconButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline),
                    color: Theme.of(context).colorScheme.error,
                  ),
                ],
              );
              if (constraints.maxWidth < 264) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: badge,
                    ),
                    actions,
                  ],
                );
              }
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(child: badge),
                  const SizedBox(width: 8),
                  actions,
                ],
              );
            },
          ),
          const SizedBox(height: 8),
          Semantics(
            button: true,
            child: InkWell(
              key: ValueKey('material-${layer.id}'),
              onTap: () async {
                final selected = await showDialog<String>(
                  context: context,
                  builder: (context) => _MaterialSelector(
                    catalog: catalog,
                    selectedId: layer.materialId,
                    numberLocale: numberLocale,
                  ),
                );
                if (!context.mounted || selected == null) return;
                layer.materialId = selected;
                onChanged();
              },
              child: InputDecorator(
                decoration: InputDecoration(
                  labelText: strings.materialLabel,
                  errorText: validation.materialError,
                  suffixIcon: const Icon(Icons.arrow_drop_down),
                ),
                child: Text(
                  material == null
                      ? strings.noMaterialSelected
                      : _localizedMaterialName(strings, material),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final thickness = TextField(
                key: ValueKey('thickness-${layer.id}'),
                controller: layer.thickness,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                  signed: false,
                ),
                textInputAction: TextInputAction.done,
                inputFormatters: [
                  FilteringTextInputFormatter.deny(RegExp(r'[\r\n]')),
                ],
                decoration: InputDecoration(
                  labelText: strings.thicknessLabel,
                  suffixText: strings.centimetersUnit,
                  errorText: validation.thicknessError,
                ),
                onChanged: (_) => onChanged(),
              );
              final conductivity = TextFormField(
                key: ValueKey('conductivity-${layer.id}-${layer.materialId}'),
                initialValue: material == null
                    ? strings.noMaterialSelected
                    : NumberFormat(
                        '0.################',
                        numberLocale,
                      ).format(material.conductivity),
                readOnly: true,
                decoration: InputDecoration(
                  labelText: strings.conductivityLabel,
                ),
              );
              final scaledLabelSize = MediaQuery.textScalerOf(context)
                  .scale(16);
              const fieldGap = 12.0;
              const minFieldWidth = 168.0;
              if (constraints.maxWidth <
                  fieldGap + 2 * minFieldWidth * scaledLabelSize / 16) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    thickness,
                    const SizedBox(height: fieldGap),
                    conductivity,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: thickness),
                  const SizedBox(width: fieldGap),
                  Expanded(child: conductivity),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _MaterialSelector extends StatefulWidget {
  const _MaterialSelector({
    required this.catalog,
    required this.selectedId,
    required this.numberLocale,
  });

  final MaterialCatalog catalog;
  final String? selectedId;
  final String numberLocale;

  @override
  State<_MaterialSelector> createState() => _MaterialSelectorState();
}

class _MaterialSelectorState extends State<_MaterialSelector> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final query = _query.trim().toLowerCase();
    final groups = <String, List<CatalogMaterial>>{};
    for (final material in widget.catalog.materials) {
      final category = _localizedCategory(strings, material.category);
      if (query.isNotEmpty &&
          ![
            _localizedMaterialName(strings, material),
            category,
            material.manufacturer ?? '',
            material.productType ?? '',
          ].any((field) => field.toLowerCase().contains(query))) {
        continue;
      }
      groups.putIfAbsent(category, () => []).add(material);
    }
    final categories = groups.keys.toList()..sort();
    final rows = <({String? heading, CatalogMaterial? material})>[
      for (final category in categories) ...[
        (heading: category, material: null),
        for (final material in groups[category]!)
          (heading: null, material: material),
      ],
    ];
    final format = NumberFormat('0.################', widget.numberLocale);
    return AlertDialog(
      title: Text(strings.selectMaterial),
      content: SizedBox(
        width: 560,
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          children: [
            TextField(
              key: const ValueKey('material-search'),
              autofocus: true,
              controller: _search,
              focusNode: _searchFocus,
              decoration: InputDecoration(
                labelText: strings.searchMaterials,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: strings.clearMaterialSearch,
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                          _searchFocus.requestFocus();
                        },
                        icon: const Icon(Icons.clear),
                      ),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: rows.isEmpty
                  ? Center(child: Text(strings.noMaterialsFound))
                  : ListView.builder(
                      itemCount: rows.length,
                      itemBuilder: (context, index) {
                        final row = rows[index];
                        final material = row.material;
                        if (material == null) {
                          return Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                            child: Text(
                              row.heading!,
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                          );
                        }
                        return ListTile(
                          key: ValueKey('material-choice-${material.id}'),
                          title: Text(
                            _localizedMaterialName(strings, material),
                          ),
                          subtitle: Text(
                            [
                              if (material.manufacturer != null)
                                material.manufacturer!,
                              if (material.productType != null)
                                material.productType!,
                              _localizedReferenceStatus(
                                strings,
                                material.status,
                              ),
                              '${format.format(material.conductivity)} W/(m·K)',
                            ].join(' · '),
                          ),
                          selected: material.id == widget.selectedId,
                          onTap: () => Navigator.of(context).pop(material.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.close),
        ),
      ],
    );
  }
}

class _MaterialProvenance extends StatelessWidget {
  const _MaterialProvenance({required this.material});

  final CatalogMaterial material;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(strings.materialReferenceTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (material.manufacturer != null)
              _MetadataLine(
                label: strings.manufacturerLabel,
                value: material.manufacturer!,
              ),
            if (material.productType != null)
              _MetadataLine(
                label: strings.productTypeLabel,
                value: material.productType!,
              ),
            _MetadataLine(
              label: strings.referenceStatusLabel,
              value: _localizedReferenceStatus(strings, material.status),
            ),
            _MetadataLine(
              label: strings.materialConditionsLabel,
              value: material.conditions,
            ),
            _MetadataLine(
              label: strings.materialLimitationsLabel,
              value: material.limitations,
            ),
            _MetadataLine(
              label: strings.sourceCitationLabel,
              value: material.source.citation,
            ),
            _MetadataLine(
              label: strings.sourceRecordLabel,
              value: material.sourceRecord,
            ),
            _MetadataLine(
              label: strings.sourceRevisionLabel,
              value: material.source.revision,
            ),
            _MetadataLine(
              label: strings.sourceAccessedLabel,
              value: material.source.accessed,
            ),
            _MetadataLine(
              label: strings.sourceUrlLabel,
              value: material.source.url,
              selectable: true,
            ),
            _MetadataLine(
              label: strings.sourceLicenseLabel,
              value: material.source.license,
            ),
            _MetadataLine(
              label: strings.sourceLicenseUrlLabel,
              value: material.source.licenseUrl,
              selectable: true,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(strings.close),
        ),
      ],
    );
  }
}

class _MetadataLine extends StatelessWidget {
  const _MetadataLine({
    required this.label,
    required this.value,
    this.selectable = false,
  });

  final String label;
  final String value;
  final bool selectable;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(label, style: style?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          if (selectable)
            SelectableText(value, style: style)
          else
            Text(value, style: style),
        ],
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({
    required this.result,
    required this.hasLayers,
    required this.calculationFailed,
    required this.numberLocale,
  });

  final ThermalResult? result;
  final bool hasLayers;
  final bool calculationFailed;
  final String numberLocale;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<CalculatorColors>()!;
    final valid = result != null;
    final foreground = const Color(0xFFF7F4EE);
    final supporting = const Color(0xFFDEDBD1);
    final valueText = valid
        ? NumberFormat('0.00', numberLocale).format(result!.uValue)
        : null;
    return Card(
      color: colors.result,
      child: Padding(
        padding: const EdgeInsets.all(26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              strings.resultTitle,
              style: Theme.of(context).textTheme.labelLarge
                  ?.copyWith(color: supporting, letterSpacing: 1.1),
            ),
            const SizedBox(height: 10),
            if (valid) ...[
              Text(
                valueText!,
                key: const ValueKey('u-value'),
                style: Theme.of(context).textTheme.displayMedium?.copyWith(
                  fontFamily: 'serif',
                  color: foreground,
                  fontWeight: FontWeight.w700,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                strings.uValueUnit,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(color: foreground),
              ),
              const SizedBox(height: 12),
              Text(
                strings.totalResistance(
                  NumberFormat(
                    '0.000',
                    numberLocale,
                  ).format(result!.totalResistance),
                ),
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: supporting),
              ),
            ] else
              Text(
                calculationFailed
                    ? strings.calculationCouldNotBeCompleted
                    : hasLayers
                    ? strings.correctLayersForResult
                    : strings.addLayerForResult,
                style: Theme.of(context).textTheme.bodyLarge
                    ?.copyWith(color: foreground),
              ),
            const SizedBox(height: 16),
            Divider(color: supporting.withValues(alpha: 0.6)),
            const SizedBox(height: 8),
            Text(
              strings.resultDisclaimer,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: supporting),
            ),
          ],
        ),
      ),
    );
  }
}

class _SchematicCard extends StatelessWidget {
  const _SchematicCard({required this.layers, required this.hasLayers});

  final List<LayerResistance>? layers;
  final bool hasLayers;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final validLayers = layers;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.schematicTitle,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontFamily: 'serif', fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            if (validLayers == null)
              Text(
                hasLayers
                    ? strings.schematicUnavailable
                    : strings.schematicEmpty,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              )
            else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(strings.outsideLabel),
                  Text(strings.insideLabel),
                ],
              ),
              const SizedBox(height: 6),
              LayerSchematic(
                layers: validLayers,
                semanticsLabel: strings.schematicAccessibilityLabel,
              ),
              const SizedBox(height: 8),
              Text(
                strings.schematicScaleNote,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              for (final (index, layer) in validLayers.indexed)
                _SchematicLegendRow(index: index, layer: layer),
            ],
          ],
        ),
      ),
    );
  }
}

class _SchematicLegendRow extends StatelessWidget {
  const _SchematicLegendRow({required this.index, required this.layer});

  final int index;
  final LayerResistance layer;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final color = Theme.of(context).colorScheme;
    final numberFormat = NumberFormat('0.####', _numberLocaleName());
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 14,
            height: 14,
            decoration: BoxDecoration(
              color: schematicLayerColor(color, index),
              border: Border.all(color: color.outline),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              strings.schematicLayerLabel(
                strings.layerNumber(index + 1),
                _localizedMaterialName(strings, layer.material),
              ),
            ),
          ),
          Text(
            '${numberFormat.format(layer.layer.thicknessCm)} '
            '${strings.centimetersUnit}',
          ),
        ],
      ),
    );
  }
}

class _TemperatureCard extends StatelessWidget {
  const _TemperatureCard({
    required this.wall,
    required this.profile,
    required this.profileFailed,
    required this.indoorController,
    required this.outdoorController,
    required this.indoor,
    required this.outdoor,
    required this.numberLocale,
    required this.onChanged,
  });

  final ThermalResult? wall;
  final TemperatureProfile? profile;
  final bool profileFailed;
  final TextEditingController indoorController;
  final TextEditingController outdoorController;
  final _TemperatureValidation indoor;
  final _TemperatureValidation outdoor;
  final String numberLocale;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final format = NumberFormat('0.##', numberLocale);
    final actualProfile = profile;
    final actualWall = wall;
    Widget field(
      String label,
      String key,
      TextEditingController controller,
      _TemperatureValidation validation,
    ) => TextField(
      key: ValueKey(key),
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(
        decimal: true,
        signed: true,
      ),
      decoration: InputDecoration(
        labelText: label,
        suffixText: strings.temperatureUnit,
        errorText: validation.error,
      ),
      onChanged: (_) => onChanged(),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.temperatureTitle,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontFamily: 'serif', fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Text(strings.temperatureDefaultsNote),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final fields = [
                  field(
                    strings.outdoorTemperature,
                    'outdoor-temperature',
                    outdoorController,
                    outdoor,
                  ),
                  field(
                    strings.indoorTemperature,
                    'indoor-temperature',
                    indoorController,
                    indoor,
                  ),
                ];
                if (constraints.maxWidth < 400 ||
                    MediaQuery.textScalerOf(context).scale(1) > 1.3) {
                  return Column(
                    children: [
                      fields[0],
                      const SizedBox(height: 12),
                      fields[1],
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: fields[0]),
                    const SizedBox(width: 12),
                    Expanded(child: fields[1]),
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            if (actualProfile == null || actualWall == null)
              Text(
                profileFailed
                    ? strings.calculationCouldNotBeCompleted
                    : strings.temperatureUnavailable,
              )
            else ...[
              Text(strings.heatFlux(format.format(actualProfile.heatFlux))),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(strings.outsideLabel),
                  Text(strings.insideLabel),
                ],
              ),
              const SizedBox(height: 8),
              Semantics(
                label: strings.temperatureChartAccessibility,
                child: SizedBox(
                  key: const ValueKey('temperature-chart'),
                  height: 180,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _TemperaturePainter(
                      profile: actualProfile,
                      wall: actualWall,
                      outdoor: outdoor.value!,
                      indoor: indoor.value!,
                      scheme: Theme.of(context).colorScheme,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(strings.temperatureScaleNote),
              const SizedBox(height: 12),
              Text(
                strings.outdoorAirTemperature(format.format(outdoor.value!)),
              ),
              Text(
                strings.outsideSurfaceTemperature(
                  format.format(actualProfile.interfaces.first.temperature),
                ),
              ),
              for (final (index, layer) in actualWall.layers.indexed)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    strings.temperatureLayerEnd(
                      strings.layerNumber(index + 1),
                      _localizedMaterialName(strings, layer.material),
                      format.format(layer.layer.thicknessCm),
                      format.format(
                        actualProfile.interfaces[index + 1].temperature,
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              Text(
                strings.insideSurfaceTemperature(
                  format.format(actualProfile.interfaces.last.temperature),
                ),
              ),
              Text(strings.indoorAirTemperature(format.format(indoor.value!))),
            ],
            const SizedBox(height: 12),
            Text(
              strings.temperatureAssumptions,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TemperaturePainter extends CustomPainter {
  const _TemperaturePainter({
    required this.profile,
    required this.wall,
    required this.outdoor,
    required this.indoor,
    required this.scheme,
  });

  final TemperatureProfile profile;
  final ThermalResult wall;
  final double outdoor;
  final double indoor;
  final ColorScheme scheme;

  @override
  void paint(Canvas canvas, Size size) {
    final plot = Rect.fromLTWH(8, 8, size.width - 16, size.height - 16);
    final totalThickness = profile.interfaces.last.distanceMeters;
    final fill = Paint();
    for (var index = 0; index < wall.layers.length; index++) {
      final left =
          plot.left +
          plot.width *
              (profile.interfaces[index].distanceMeters / totalThickness);
      final right =
          plot.left +
          plot.width *
              (profile.interfaces[index + 1].distanceMeters / totalThickness);
      fill.color = schematicLayerColor(scheme, index).withValues(alpha: 0.25);
      canvas.drawRect(Rect.fromLTRB(left, plot.top, right, plot.bottom), fill);
      canvas.drawLine(
        Offset(left, plot.top),
        Offset(left, plot.bottom),
        Paint()..color = scheme.outlineVariant,
      );
    }
    canvas.drawRect(
      plot,
      Paint()
        ..color = scheme.outline
        ..style = PaintingStyle.stroke,
    );
    final delta = indoor - outdoor;
    Offset position(double distance, double temperature) {
      final relative = delta == 0 ? 0.5 : (temperature - outdoor) / delta;
      final fraction = delta < 0 ? 1 - relative : relative;
      return Offset(
        plot.left + plot.width * (distance / totalThickness),
        plot.bottom - plot.height * (0.1 + 0.8 * fraction),
      );
    }

    final path = Path()
      ..moveTo(position(0, outdoor).dx, position(0, outdoor).dy);
    for (final point in profile.interfaces) {
      final offset = position(point.distanceMeters, point.temperature);
      path.lineTo(offset.dx, offset.dy);
    }
    final end = position(totalThickness, indoor);
    path.lineTo(end.dx, end.dy);
    canvas.drawPath(
      path,
      Paint()
        ..color = scheme.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
    for (final point in profile.interfaces) {
      canvas.drawCircle(
        position(point.distanceMeters, point.temperature),
        4,
        Paint()..color = scheme.primary,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TemperaturePainter oldDelegate) =>
      oldDelegate.profile != profile ||
      oldDelegate.wall != wall ||
      oldDelegate.outdoor != outdoor ||
      oldDelegate.indoor != indoor ||
      oldDelegate.scheme != scheme;
}

class _AssumptionsCard extends StatelessWidget {
  const _AssumptionsCard({required this.catalogVersion});

  final String catalogVersion;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context)!;
    final width = MediaQuery.sizeOf(context).width;
    final assumptions = [
      _Assumption(
        label: strings.surfaceResistanceLabel,
        value: strings.surfaceResistanceValue(
          NumberFormat(
            '0.00',
            _numberLocaleName(),
          ).format(interiorSurfaceResistance),
          NumberFormat(
            '0.00',
            _numberLocaleName(),
          ).format(exteriorSurfaceResistance),
        ),
      ),
      _Assumption(label: strings.modelLabel, value: strings.modelValue),
      _Assumption(label: strings.catalogVersionLabel, value: catalogVersion),
      _Assumption(
        label: strings.sessionDataLabel,
        value: strings.sessionDataValue,
      ),
    ];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              strings.assumptionsTitle,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontFamily: 'serif', fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            if (width >= 700)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final item in assumptions)
                    Expanded(child: _AssumptionItem(item: item)),
                ],
              )
            else
              for (final item in assumptions)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _AssumptionItem(item: item),
                ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                borderRadius: BorderRadius.circular(5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    strings.preliminaryDataTitle,
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(strings.preliminaryDataDescription),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Assumption {
  const _Assumption({required this.label, required this.value});

  final String label;
  final String value;
}

class _AssumptionItem extends StatelessWidget {
  const _AssumptionItem({required this.item});

  final _Assumption item;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 16, bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          item.label,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 4),
        Text(item.value, style: Theme.of(context).textTheme.bodyMedium),
      ],
    ),
  );
}

String _localizedMaterialName(
  AppLocalizations strings,
  CatalogMaterial material,
) {
  return switch (material.id) {
    'lbnl-brick' => strings.materialBrick,
    'lbnl-concrete' => strings.materialConcrete,
    'lbnl-insulation-board' => strings.materialInsulationBoard,
    'vidales-2024-gypsum-plaster-reference' =>
      strings.materialGypsumPlasterReference,
    'lbnl-glass' => strings.materialGlass,
    'lbnl-plywood' => strings.materialPlywood,
    'lbnl-steel' => strings.materialSteel,
    'polidori-2024-champagne-adobe' => strings.materialChampagneAdobe,
    'chen-2023-japanese-cedar' => strings.materialJapaneseCedar,
    'luo-2017-granite-sample-1' => strings.materialQinghaiGranite1,
    'luo-2017-granite-set-2' => strings.materialQinghaiGranite2,
    _ => material.name,
  };
}

String _localizedCategory(AppLocalizations strings, String category) =>
    switch (category) {
      'masonry' => strings.categoryMasonry,
      'insulation' => strings.categoryInsulation,
      'plaster' => strings.categoryPlaster,
      'wood' => strings.categoryWood,
      'earth' => strings.categoryEarth,
      'stone' => strings.categoryStone,
      'other' => strings.categoryOther,
      _ => category,
    };

String _localizedReferenceStatus(AppLocalizations strings, String status) {
  return switch (status) {
    'generic simulation reference' => strings.genericSimulationReference,
    'experimental reference specimen mean' =>
      strings.experimentalReferenceSpecimenMean,
    'experimental reference specimen' => strings.experimentalReferenceSpecimen,
    'manufacturer product data' => strings.manufacturerProductData,
    _ => status,
  };
}

String _numberLocaleName() =>
    WidgetsBinding.instance.platformDispatcher.locale.toString();

double _parseLocalizedNumber(String input, NumberFormat format) {
  final symbols = format.symbols;
  final decimalSeparator = RegExp.escape(symbols.DECIMAL_SEP);
  final groupingSeparator = RegExp.escape(symbols.GROUP_SEP);
  final groupedInteger = symbols.GROUP_SEP.isEmpty
      ? r'\d+'
      : '(?:\\d{1,3}(?:$groupingSeparator\\d{3})+|\\d+)';
  final pattern = RegExp(
    '^[+-]?(?:$groupedInteger(?:$decimalSeparator\\d+)?|'
    '$decimalSeparator\\d+)\$',
  );
  if (!pattern.hasMatch(input)) throw const FormatException();
  return format.parse(input).toDouble();
}
