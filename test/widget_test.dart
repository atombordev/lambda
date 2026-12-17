import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lambda/catalog/bundled_catalog.dart';
import 'package:lambda/catalog/material_catalog.dart';
import 'package:lambda/main.dart';
import 'package:lambda/ui/wall_schematic.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'temperature profile follows edits and suppresses invalid inputs',
    (tester) async {
      await _pumpLoadedCalculator(tester);
      final indoor = find.byKey(const ValueKey('indoor-temperature'));
      final outdoor = find.byKey(const ValueKey('outdoor-temperature'));
      expect(tester.widget<TextField>(indoor).controller!.text, '20');
      expect(tester.widget<TextField>(outdoor).controller!.text, '-5');
      expect(find.byKey(const ValueKey('temperature-chart')), findsNothing);
      final id = await _addLayer(
        tester,
        materialPrefix: 'Brick',
        thickness: '20',
      );
      expect(find.byKey(const ValueKey('temperature-chart')), findsOneWidget);
      expect(find.text('Outdoor air: -5 °C'), findsOneWidget);
      expect(find.text('Indoor air: 20 °C'), findsOneWidget);
      expect(
        find.textContaining('Layer 1 · Brick · 20 cm → inner face:'),
        findsOneWidget,
      );
      await tester.ensureVisible(indoor);
      await tester.enterText(indoor, '-5');
      await _settle(tester);
      expect(
        find.text('Heat flux (inside to outside): 0 W/m²'),
        findsOneWidget,
      );
      await tester.enterText(indoor, '-10');
      await _settle(tester);
      expect(
        find.textContaining('Heat flux (inside to outside): -'),
        findsOneWidget,
      );
      await tester.enterText(indoor, '');
      await _settle(tester);
      expect(find.text('Enter a temperature.'), findsOneWidget);
      expect(find.byKey(const ValueKey('temperature-chart')), findsNothing);
      await tester.enterText(indoor, 'bad');
      await _settle(tester);
      expect(
        find.text('Enter a finite number using your decimal separator.'),
        findsOneWidget,
      );
      expect(find.byKey(const ValueKey('temperature-chart')), findsNothing);
      await tester.enterText(indoor, '20');
      await _settle(tester);
      expect(find.byKey(const ValueKey('temperature-chart')), findsOneWidget);
      final thickness = find.byKey(ValueKey('thickness-$id'));
      await tester.ensureVisible(thickness);
      await tester.enterText(thickness, '');
      await _settle(tester);
      expect(find.byKey(const ValueKey('temperature-chart')), findsNothing);
    },
  );

  testWidgets('temperature inputs and results use the number locale', (
    tester,
  ) async {
    tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    await _pumpLoadedCalculator(tester);
    await _addLayer(tester, materialPrefix: 'Brick', thickness: '20,0');
    final outdoor = find.byKey(const ValueKey('outdoor-temperature'));
    await tester.ensureVisible(outdoor);
    await tester.enterText(outdoor, '-5,5');
    await _settle(tester);
    expect(find.text('Outdoor air: -5,5 °C'), findsOneWidget);
    expect(find.byKey(const ValueKey('temperature-chart')), findsOneWidget);
  });

  for (final size in [const Size(320, 640), const Size(1280, 720)]) {
    testWidgets('temperature chart renders in both themes at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pumpLoadedCalculator(tester);
      await _addLayer(tester, materialPrefix: 'Brick', thickness: '20');
      await tester.ensureVisible(
        find.byKey(const ValueKey('temperature-chart')),
      );
      expect(find.byKey(const ValueKey('temperature-chart')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.byTooltip('Switch to dark theme'));
      await tester.tap(find.byTooltip('Switch to dark theme'));
      await _settle(tester);
      await tester.ensureVisible(
        find.byKey(const ValueKey('temperature-chart')),
      );
      expect(find.byKey(const ValueKey('temperature-chart')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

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

    await tester.tap(find.text('Add inner layer'));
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
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(ValueKey('conductivity-$layerId-lbnl-brick')),
          )
          .initialValue,
      '0,89',
    );
    expect(find.textContaining('Total resistance: 0,395'), findsOneWidget);
    expect(find.byType(LayerSchematic), findsOneWidget);
    expect(find.text('Rsi 0,13 / Rse 0,04 m²·K/W'), findsOneWidget);
    expect(
      find.textContaining('not a claim of full EN ISO 6946'),
      findsOneWidget,
    );

    final provenance = find.byTooltip('Source and limitations');
    await tester.ensureVisible(provenance);
    await tester.tap(provenance);
    await _settle(tester);
    expect(find.textContaining('Modelica Buildings Library'), findsOneWidget);
    expect(
      find.textContaining('temperature and moisture not specified'),
      findsOneWidget,
    );
    await tester.tap(find.text('Close'));
    await _settle(tester);

    final materialSelector = find.byKey(ValueKey('material-$layerId'));
    await tester.ensureVisible(materialSelector);
    await tester.tap(materialSelector);
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('material-search')),
      'champagne',
    );
    await _settle(tester);
    await tester.tap(find.text('Chalk-rich adobe, Champagne specimens'));
    await _settle(tester);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(
              ValueKey('conductivity-$layerId-polidori-2024-champagne-adobe'),
            ),
          )
          .initialValue,
      '0,669',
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

  testWidgets('outer and inner insertion preserve physical order and colors', (
    tester,
  ) async {
    await _pumpLoadedCalculator(tester);
    final first = await _addLayer(
      tester,
      materialPrefix: 'Brick',
      thickness: '20',
      outer: true,
    );
    final second = await _addLayer(
      tester,
      materialPrefix: 'Insulation board',
      thickness: '5',
    );
    final third = await _addLayer(
      tester,
      materialPrefix: 'Brick',
      thickness: '3',
      outer: true,
    );
    expect(find.text('Layer 1 · Brick'), findsOneWidget);
    expect(find.text('Layer 2 · Brick'), findsOneWidget);
    expect(find.text('Layer 3 · Insulation board'), findsOneWidget);
    _expectColors(tester, [third, first, second]);
    final value = tester
        .widget<Text>(find.byKey(const ValueKey('u-value')))
        .data;
    await tester.ensureVisible(find.byTooltip('Move layer 1 down'));
    await tester.tap(find.byTooltip('Move layer 1 down'));
    await _settle(tester);
    _expectColors(tester, [first, third, second]);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('u-value'))).data,
      value,
    );
    await tester.tap(find.byTooltip('Remove layer 2'));
    await _settle(tester);
    _expectColors(tester, [first, second]);
    final fourth = await _addLayer(
      tester,
      materialPrefix: 'Insulation board',
      thickness: '2',
      outer: true,
    );
    final fifth = await _addLayer(
      tester,
      materialPrefix: 'Brick',
      thickness: '4',
    );
    _expectColors(tester, [fourth, first, second, fifth]);
    expect(find.text('Layer 1 · Insulation board'), findsOneWidget);
    expect(find.text('Layer 4 · Brick'), findsOneWidget);
  });

  testWidgets(
    'material changes update conductivity and expose complete provenance by keyboard',
    (tester) async {
      await _pumpLoadedCalculator(tester);
      final semantics = tester.ensureSemantics();
      await tester.tap(find.text('Add inner layer'));
      await _settle(tester);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('conductivity-0-null')),
            )
            .initialValue,
        'Not selected',
      );
      final dropdown = find.byKey(const ValueKey('material-0'));
      await tester.tap(dropdown);
      await _settle(tester);
      expect(find.text('Masonry'), findsOneWidget);
      expect(find.textContaining('0.89 W/(m·K)'), findsOneWidget);
      await tester.tap(find.text('Brick').last);
      await _settle(tester);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(const ValueKey('conductivity-0-lbnl-brick')),
            )
            .initialValue,
        '0.89',
      );
      await tester.tap(dropdown);
      await _settle(tester);
      await tester.tap(find.text('Insulation board').last);
      await _settle(tester);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(
                const ValueKey('conductivity-0-lbnl-insulation-board'),
              ),
            )
            .initialValue,
        '0.03',
      );
      final info = find.byTooltip('Source and limitations');
      await tester.ensureVisible(info);
      Focus.of(tester.element(find.byIcon(Icons.info_outline))).requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('Widget test reference limitations'), findsOneWidget);
      expect(find.text('Widget test fixture'), findsOneWidget);
      expect(find.text('https://example.org/license'), findsOneWidget);
      semantics.dispose();
    },
  );

  for (final size in [const Size(320, 640), const Size(1280, 720)]) {
    testWidgets('material search and keyboard selection at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.platformDispatcher.localeTestValue = const Locale('de', 'DE');
      addTearDown(tester.platformDispatcher.clearLocaleTestValue);
      await _pumpLoadedCalculator(tester, includeAdobe: true);
      await tester.tap(find.text('Add inner layer'));
      await _settle(tester);
      final selector = find.byKey(const ValueKey('material-0'));
      await tester.tap(selector);
      await _settle(tester);
      final search = find.byKey(const ValueKey('material-search'));
      await tester.enterText(search, 'EaRtH');
      await _settle(tester);
      expect(find.text('Earth'), findsOneWidget);
      expect(
        find.text('Chalk-rich adobe, Champagne specimens'),
        findsOneWidget,
      );
      expect(find.textContaining('0,669 W/(m·K)'), findsOneWidget);
      await tester.enterText(search, 'not a material');
      await _settle(tester);
      expect(find.text('No materials found.'), findsOneWidget);
      await tester.tap(find.byTooltip('Clear material search'));
      await _settle(tester);
      expect(tester.widget<TextField>(search).controller!.text, isEmpty);
      await tester.enterText(search, 'champagne');
      await _settle(tester);
      await tester.tap(search);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        tester
            .widget<TextFormField>(
              find.byKey(
                const ValueKey('conductivity-0-polidori-2024-champagne-adobe'),
              ),
            )
            .initialValue,
        '0,669',
      );
      await tester.tap(selector);
      await _settle(tester);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await _settle(tester);
      expect(
        find.byKey(
          const ValueKey('conductivity-0-polidori-2024-champagne-adobe'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('distinct materials with equal conductivity remain selectable', (
    tester,
  ) async {
    await _pumpLoadedCalculator(tester, equalConductivity: true);
    await tester.tap(find.text('Add inner layer'));
    await _settle(tester);
    await tester.tap(find.byKey(const ValueKey('material-0')));
    await _settle(tester);
    await tester.enterText(
      find.byKey(const ValueKey('material-search')),
      'example',
    );
    await _settle(tester);
    expect(find.text('First example'), findsOneWidget);
    expect(find.text('Second example'), findsOneWidget);
    await tester.tap(find.text('Second example'));
    await _settle(tester);
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('conductivity-0-example-second')),
          )
          .initialValue,
      '0.89',
    );
    expect(find.text('Second example'), findsWidgets);
  });

  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(1280, 720),
  ]) {
    testWidgets('theme switching and layout work at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpLoadedCalculator(tester);
      expect(find.text('Wall layers'), findsOneWidget);
      expect(find.text('Lambda'), findsOneWidget);
      final compact = size.width <= 700;
      final inset = size.width * (compact ? .05 : .04);
      expect(tester.getSize(find.byType(AppBar)).height, compact ? 70 : 82);
      expect(
        find.text('THERMAL TRANSMITTANCE CALCULATOR'),
        compact ? findsNothing : findsOneWidget,
      );
      final themeToggle = find.byTooltip('Switch to dark theme');
      expect(tester.getSize(themeToggle), const Size.square(42));
      expect(
        tester.getTopRight(themeToggle).dx,
        closeTo(size.width - inset, .01),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await _settle(tester);
      expect(find.byTooltip('Switch to light theme'), findsOneWidget);

      await tester.tap(find.text('Add inner layer'));
      await _settle(tester);
      final dropdown = find.byKey(const ValueKey('material-0'));
      final thickness = find.byKey(const ValueKey('thickness-0'));
      final conductivity = find.byKey(const ValueKey('conductivity-0-null'));
      final fields = tester.getRect(dropdown);
      final badge = tester.getRect(find.byKey(const ValueKey('layer-color-0')));
      expect(badge.left, fields.left);
      final actions = [
        'Source and limitations',
        'Move layer 1 up',
        'Move layer 1 down',
        'Remove layer 1',
      ].map((label) => tester.getRect(find.byTooltip(label))).toList();
      expect(actions.last.right, fields.right);
      for (var index = 0; index < actions.length; index++) {
        expect(actions[index].shortestSide, greaterThanOrEqualTo(48));
        if (index > 0) expect(actions[index].left, actions[index - 1].right);
      }
      expect(fields.top - actions.last.bottom, greaterThanOrEqualTo(8));
      expect(find.text('Enter a thickness.'), findsOneWidget);
      expect(tester.getSize(dropdown).height, greaterThanOrEqualTo(52));
      if (compact) {
        expect(
          tester.getTopLeft(conductivity).dy,
          tester.getBottomLeft(thickness).dy + 12,
        );
      } else {
        expect(
          tester.getTopLeft(conductivity).dy,
          tester.getTopLeft(thickness).dy,
        );
      }
      await tester.tap(find.byTooltip('Remove layer 1'));
      await tester.tap(find.byTooltip('Switch to light theme'));
      await _settle(tester);
      await _addLayer(tester, materialPrefix: 'Brick', thickness: '20');
      _expectColors(tester, [1]);
      final info = find.byTooltip('Source and limitations');
      await tester.ensureVisible(info);
      expect(tester.getSize(info).shortestSide, greaterThanOrEqualTo(48));
      await tester.tap(info);
      await _settle(tester);
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.text('Close'));
      await _settle(tester);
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
      expect(find.text('Lambda'), findsOneWidget);
      _expectColors(tester, [1]);
      expect(tester.takeException(), isNull);
    });
  }
}

MaterialCatalog _fixtureCatalog({
  bool equalConductivity = false,
  bool includeAdobe = false,
}) => MaterialCatalog.parse(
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
      if (equalConductivity)
        for (final name in ['first', 'second'])
          {
            'id': 'example-$name',
            'name': '${name == 'first' ? 'First' : 'Second'} example',
            'category': 'earth',
            'conductivity': 0.89,
            'status': 'experimental reference specimen',
            'conditions': 'Test conditions',
            'limitations': 'Test limitations',
            'source_id': 'test-source',
            'source_record': name,
          },
      if (includeAdobe)
        {
          'id': 'polidori-2024-champagne-adobe',
          'name': 'Chalk-rich adobe, Champagne specimens',
          'category': 'earth',
          'conductivity': 0.669,
          'status': 'experimental reference specimen mean',
          'conditions': 'Test conditions',
          'limitations': 'Test limitations',
          'source_id': 'test-source',
          'source_record': 'Adobe',
        },
    ],
  }),
);

Future<void> _pumpLoadedCalculator(
  WidgetTester tester, {
  bool useBundledCatalog = false,
  bool equalConductivity = false,
  bool includeAdobe = false,
}) async {
  final catalog = useBundledCatalog
      ? await loadBundledCatalog()
      : _fixtureCatalog(
          equalConductivity: equalConductivity,
          includeAdobe: includeAdobe,
        );
  await tester.pumpWidget(LambdaApp(catalogLoader: () async => catalog));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<int> _addLayer(
  WidgetTester tester, {
  required String materialPrefix,
  required String thickness,
  bool outer = false,
}) async {
  final addButton = find.text(outer ? 'Add outer layer' : 'Add inner layer');
  await tester.ensureVisible(addButton);
  await tester.tap(addButton);
  await _settle(tester);

  final dropdowns = find.byWidgetPredicate(
    (widget) =>
        widget is InkWell &&
        widget.key is ValueKey<String> &&
        (widget.key! as ValueKey<String>).value.startsWith('material-'),
  );
  final dropdown = outer ? dropdowns.first : dropdowns.last;
  final materialKey = tester.widget<InkWell>(dropdown).key! as ValueKey<String>;
  final layerId = int.parse(materialKey.value.substring('material-'.length));
  await tester.ensureVisible(dropdown);
  await tester.tap(dropdown);
  await _settle(tester);
  await tester.enterText(
    find.byKey(const ValueKey('material-search')),
    materialPrefix,
  );
  await _settle(tester);
  await tester.tap(find.text(materialPrefix).last);
  await _settle(tester);

  final thicknessField = find.byKey(ValueKey('thickness-$layerId'));
  await tester.ensureVisible(thicknessField);
  await tester.enterText(thicknessField, thickness);
  await _settle(tester);
  return layerId;
}

void _expectColors(WidgetTester tester, List<int> ids) {
  final scheme = Theme.of(tester.element(find.byType(Scaffold))).colorScheme;
  final painter = tester
      .widget<CustomPaint>(
        find.descendant(
          of: find.byType(LayerSchematic),
          matching: find.byType(CustomPaint),
        ),
      )
      .painter!;
  var painted = paints;
  for (var index = 0; index < ids.length; index++) {
    final expected = schematicLayerColor(scheme, index);
    final container = tester.widget<Container>(
      find.byKey(ValueKey('layer-color-${ids[index]}')),
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, expected);
    final label = tester.widget<Text>(
      find.descendant(
        of: find.byKey(ValueKey('layer-color-${ids[index]}')),
        matching: find.byType(Text),
      ),
    );
    final foregroundLuminance = label.style!.color!.computeLuminance();
    final backgroundLuminance = expected.computeLuminance();
    final contrast = (foregroundLuminance > backgroundLuminance)
        ? (foregroundLuminance + 0.05) / (backgroundLuminance + 0.05)
        : (backgroundLuminance + 0.05) / (foregroundLuminance + 0.05);
    expect(contrast, greaterThanOrEqualTo(4.5));
    painted = painted
      ..rect(color: expected)
      ..rect();
  }
  expect(
    (Canvas canvas) => painter.paint(canvas, const Size(300, 56)),
    painted..rect(),
  );
}

Future<void> _settle(WidgetTester tester) => tester.pumpAndSettle(
  const Duration(milliseconds: 100),
  EnginePhase.sendSemanticsUpdate,
  const Duration(seconds: 2),
);
