import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:lambda/catalog/bundled_catalog.dart';
import 'package:lambda/catalog/material_catalog.dart';
import 'package:lambda/main.dart';
import 'package:lambda/ui/wall_schematic.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('loads catalog and calculates locale-formatted U-value', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);

    await _pumpLoadedCalculator(tester, useBundledCatalog: true);

    expect(find.text('Wall layers'), findsOneWidget);
    expect(
      find.text('Add a complete layer to calculate a result.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('u-value')), findsNothing);

    await tester.tap(find.text('Add layer'));
    await _settle(tester);
    expect(find.text('Choose a catalog material.'), findsOneWidget);
    expect(find.text('Enter a thickness.'), findsOneWidget);
    expect(find.byKey(const ValueKey('u-value')), findsNothing);
    await tester.tap(find.byTooltip('Remove layer 1'));
    await _settle(tester);

    final layerId = await _addLayer(
      tester,
      materialPrefix: 'Brick',
      thickness: '20,0',
    );
    expect(find.byKey(const ValueKey('u-value')), findsOneWidget);
    expect(find.text('2,53'), findsOneWidget);
    expect(find.textContaining('Total resistance: 0,395'), findsOneWidget);
    expect(find.byType(LayerSchematic), findsOneWidget);
    expect(find.text('Rsi 0,13 / Rse 0,04 m²·K/W'), findsOneWidget);
    expect(
      find.textContaining('not a claim of full EN ISO 6946'),
      findsOneWidget,
    );

    final provenance = find.byType(ExpansionTile);
    expect(provenance, findsOneWidget);
    await tester.ensureVisible(provenance);
    await tester.tap(provenance);
    await _settle(tester);
    expect(find.textContaining('Modelica Buildings Library'), findsOneWidget);
    expect(
      find.textContaining('temperature and moisture not specified'),
      findsOneWidget,
    );

    final thicknessField = find.byKey(ValueKey('thickness-$layerId'));
    await tester.ensureVisible(thicknessField);
    await tester.enterText(thicknessField, '0');
    await _settle(tester);
    expect(find.text('Thickness must be greater than zero.'), findsOneWidget);
    expect(find.byKey(const ValueKey('u-value')), findsNothing);
    expect(find.byType(LayerSchematic), findsNothing);
    expect(
      find.text(
        'The section is shown only when every layer has a material and a positive thickness.',
      ),
      findsOneWidget,
    );

    await tester.enterText(thicknessField, 'not a number');
    await _settle(tester);
    expect(
      find.text('Enter a number using your decimal separator.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('u-value')), findsNothing);

    await tester.enterText(thicknessField, '20,');
    await _settle(tester);
    expect(
      find.text('Enter a number using your decimal separator.'),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('u-value')), findsNothing);
  });

  testWidgets('loading and catalog failure are explicit and retryable', (
    tester,
  ) async {
    final catalog = _fixtureCatalog();
    final pending = Completer<MaterialCatalog>();
    await tester.pumpWidget(LambdaApp(catalogLoader: () => pending.future));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    pending.complete(catalog);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Wall layers'), findsOneWidget);

    var shouldFail = true;
    Future<MaterialCatalog> loader() async {
      if (shouldFail) throw StateError('catalog is unavailable');
      return catalog;
    }

    await tester.pumpWidget(
      LambdaApp(key: const ValueKey('catalog-error'), catalogLoader: loader),
    );
    await _settle(tester);
    expect(
      find.text(
        'The material catalog could not be loaded. No calculation is available.',
      ),
      findsOneWidget,
    );
    expect(find.text('Retry'), findsOneWidget);

    shouldFail = false;
    await tester.tap(find.text('Retry'));
    await _settle(tester);
    expect(find.text('Wall layers'), findsOneWidget);
  });

  testWidgets('layers can be reordered and removed without stale results', (
    tester,
  ) async {
    await _pumpLoadedCalculator(tester);

    await _addLayer(tester, materialPrefix: 'Brick', thickness: '20');
    final firstValue = tester
        .widget<Text>(find.byKey(const ValueKey('u-value')))
        .data;
    await _addLayer(tester, materialPrefix: 'Insulation board', thickness: '5');
    final twoLayerValue = tester
        .widget<Text>(find.byKey(const ValueKey('u-value')))
        .data;
    expect(twoLayerValue, isNot(firstValue));

    final reorderButton = find.byTooltip('Move layer 1 down');
    await tester.ensureVisible(reorderButton);
    await tester.tap(reorderButton);
    await _settle(tester);
    expect(find.text('Layer 1 · Insulation board'), findsOneWidget);
    expect(find.text('Layer 2 · Brick'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('u-value'))).data,
      twoLayerValue,
    );

    final removeButton = find.byTooltip('Remove layer 1');
    await tester.ensureVisible(removeButton);
    await tester.tap(removeButton);
    await _settle(tester);
    expect(find.text('Layer 1 · Brick'), findsOneWidget);
    expect(find.byKey(const ValueKey('u-value')), findsOneWidget);

    final removeLastButton = find.byTooltip('Remove layer 1');
    await tester.ensureVisible(removeLastButton);
    await tester.tap(removeLastButton);
    await _settle(tester);
    expect(find.byKey(const ValueKey('u-value')), findsNothing);
    expect(
      find.text('Add a complete layer to calculate a result.'),
      findsOneWidget,
    );
  });

  for (final size in [const Size(320, 480), const Size(1280, 720)]) {
    testWidgets('theme switching and layout work at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpLoadedCalculator(tester);
      expect(find.text('Wall layers'), findsOneWidget);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.light,
      );

      await tester.tap(find.byTooltip('Switch to dark theme'));
      await _settle(tester);
      expect(
        Theme.of(tester.element(find.byType(Scaffold))).brightness,
        Brightness.dark,
      );
      expect(find.byTooltip('Switch to light theme'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}

MaterialCatalog _fixtureCatalog() => MaterialCatalog.parse(
  jsonEncode({
    'schema_version': 1,
    'catalog_version': '1.0.0',
    'conductivity_unit': 'W/(m K)',
    'sources': [
      {
        'id': 'test-source',
        'citation': 'Widget test fixture',
        'url': 'https://example.org/source',
        'revision': '1',
        'accessed': '2026-01-01',
        'license': 'CC0',
        'license_url': 'https://example.org/license',
      },
    ],
    'materials': [
      {
        'id': 'lbnl-brick',
        'name': 'Brick',
        'category': 'masonry',
        'conductivity': 0.89,
        'status': 'generic simulation reference',
        'conditions': 'Widget test reference conditions',
        'limitations': 'Widget test reference limitations',
        'source_id': 'test-source',
        'source_record': 'Brick',
      },
      {
        'id': 'lbnl-insulation-board',
        'name': 'Insulation board',
        'category': 'insulation',
        'conductivity': 0.03,
        'status': 'generic simulation reference',
        'conditions': 'Widget test reference conditions',
        'limitations': 'Widget test reference limitations',
        'source_id': 'test-source',
        'source_record': 'InsulationBoard',
      },
    ],
  }),
);

Future<void> _pumpLoadedCalculator(
  WidgetTester tester, {
  bool useBundledCatalog = false,
}) async {
  final catalog = useBundledCatalog
      ? await loadBundledCatalog()
      : _fixtureCatalog();
  await tester.pumpWidget(LambdaApp(catalogLoader: () async => catalog));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<int> _addLayer(
  WidgetTester tester, {
  required String materialPrefix,
  required String thickness,
}) async {
  final addButton = find.text('Add layer');
  await tester.ensureVisible(addButton);
  await tester.tap(addButton);
  await _settle(tester);

  final dropdowns = find.byType(DropdownButtonFormField<String>);
  final dropdown = dropdowns.last;
  final materialKey =
      tester.widget<DropdownButtonFormField<String>>(dropdown).key!
          as ValueKey<String>;
  final layerId = int.parse(materialKey.value.substring('material-'.length));
  await tester.ensureVisible(dropdown);
  await tester.tap(dropdown);
  await _settle(tester);
  final choice = find.textContaining('$materialPrefix ·');
  await tester.tap(choice.last);
  await _settle(tester);

  final thicknessField = find.byKey(ValueKey('thickness-$layerId'));
  await tester.ensureVisible(thicknessField);
  await tester.enterText(thicknessField, thickness);
  await _settle(tester);
  return layerId;
}

Future<void> _settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 2),
);
