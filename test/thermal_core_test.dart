import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lambda/catalog/bundled_catalog.dart';
import 'package:lambda/catalog/material_catalog.dart';
import 'package:lambda/domain/thermal_calculation.dart';

Map<String, dynamic> fixture() => {
  'schema_version': 1,
  'catalog_version': '1.0.0',
  'conductivity_unit': 'W/(m K)',
  'sources': [
    {
      'id': 'source',
      'citation': 'Example citation',
      'revision': '1',
      'url': 'https://example.org/source',
      'accessed': '2026-01-01',
      'license': 'Example license',
      'license_url': 'https://example.org/license',
    },
  ],
  'materials': [
    <String, dynamic>{
      'id': 'first',
      'name': 'First',
      'category': 'example',
      'conductivity': 0.8,
      'status': 'reference',
      'conditions': 'Example conditions',
      'limitations': 'Example limitations',
      'source_id': 'source',
      'source_record': 'record',
    },
    {
      'id': 'second',
      'name': 'Second',
      'category': 'example',
      'conductivity': 0.04,
      'status': 'reference',
      'conditions': 'Example conditions',
      'limitations': 'Example limitations',
      'source_id': 'source',
      'source_record': 'record',
    },
  ],
};

MaterialCatalog catalog([Map<String, dynamic>? data]) =>
    MaterialCatalog.parse(jsonEncode(data ?? fixture()));

Matcher calculationError(CalculationError code, {int? index}) =>
    isA<CalculationException>()
        .having((error) => error.code, 'code', code)
        .having((error) => error.layerIndex, 'layer index', index);

Matcher catalogError(CatalogError code, String path) => isA<CatalogException>()
    .having((error) => error.code, 'code', code)
    .having((error) => error.path, 'path', path);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled catalog exposes provenance and fixed conductivity', () async {
    final actual = await loadBundledCatalog();
    final plaster = actual.materialById(
      'vidales-2024-gypsum-plaster-reference',
    )!;
    expect(actual.version, '1.0.0');
    expect(plaster.conductivity, 0.2444);
    expect(plaster.source.id, 'vidales-2024');
    expect(plaster.source.citation, contains('Vidales'));
    expect(plaster.conditions, contains('Three'));
    expect(plaster.limitations, contains('not a population-wide'));
    expect(() => actual.materials.clear(), throwsUnsupportedError);
    final result = calculateWall(actual, [
      const WallLayer(materialId: 'lbnl-brick', thicknessCm: 20),
    ]);
    expect(result.uValue, closeTo(1 / (0.17 + 0.2 / 0.89), 1e-14));
  });

  test('bundle failures are propagated', () {
    expect(
      loadBundledCatalog(bundle: _FailingBundle()),
      throwsA(isA<FlutterError>()),
    );
  });

  test('worked example converts centimeters and retains unrounded result', () {
    final result = calculateWall(catalog(), [
      const WallLayer(materialId: 'first', thicknessCm: 20),
    ]);
    expect(result.layers.single.thicknessMeters, 0.2);
    expect(result.layers.single.resistance, 0.25);
    expect(result.totalResistance, closeTo(0.42, 1e-15));
    expect(result.uValue, closeTo(1 / 0.42, 1e-14));
    expect(result.uValue, isNot(2.38));
  });

  test('independent multilayer case and deterministic order', () {
    final a = const WallLayer(materialId: 'first', thicknessCm: 12);
    final b = const WallLayer(materialId: 'second', thicknessCm: 8);
    final forward = calculateWall(catalog(), [a, b]);
    final reverse = calculateWall(catalog(), [b, a]);
    expect(forward.layers.map((item) => item.layer), [a, b]);
    expect(reverse.layers.map((item) => item.layer), [b, a]);
    expect(forward.layers.first.resistance, closeTo(0.15, 1e-15));
    expect(forward.layers.last.resistance, closeTo(2, 1e-15));
    expect(forward.totalResistance, closeTo(2.32, 1e-14));
    expect(forward.uValue, closeTo(1 / 2.32, 1e-14));
    expect(reverse.uValue, forward.uValue);
  });

  test('order remains invariant for widely differing resistances', () {
    final data = fixture();
    (data['materials'] as List)[1]['conductivity'] = 1e-12;
    final layers = [
      const WallLayer(materialId: 'first', thicknessCm: 0.000001),
      const WallLayer(materialId: 'second', thicknessCm: 100),
      const WallLayer(materialId: 'first', thicknessCm: 20),
    ];
    final actual = catalog(data);
    expect(
      calculateWall(actual, layers).totalResistance,
      calculateWall(actual, layers.reversed.toList()).totalResistance,
    );
  });

  test('empty and unknown selections fail with actionable context', () {
    expect(
      () => calculateWall(catalog(), []),
      throwsA(calculationError(CalculationError.emptyAssembly)),
    );
    expect(
      () => calculateWall(catalog(), [
        const WallLayer(materialId: '', thicknessCm: 1),
      ]),
      throwsA(calculationError(CalculationError.unknownMaterial, index: 0)),
    );
    expect(
      () => calculateWall(catalog(), [
        const WallLayer(materialId: 'missing', thicknessCm: 1),
      ]),
      throwsA(
        isA<CalculationException>().having(
          (e) => e.materialId,
          'material id',
          'missing',
        ),
      ),
    );
  });

  test('invalid and unrepresentable thickness values fail', () {
    for (final thickness in [
      0.0,
      -1.0,
      double.nan,
      double.infinity,
      double.negativeInfinity,
    ]) {
      expect(
        () => calculateWall(catalog(), [
          WallLayer(materialId: 'first', thicknessCm: thickness),
        ]),
        throwsA(calculationError(CalculationError.invalidThickness, index: 0)),
      );
    }
    expect(
      () => calculateWall(catalog(), [
        const WallLayer(materialId: 'first', thicknessCm: 5e-324),
      ]),
      throwsA(
        calculationError(CalculationError.unrepresentableResult, index: 0),
      ),
    );
    final data = fixture();
    (data['materials'] as List)[0]['conductivity'] = 1e-300;
    expect(
      () => calculateWall(catalog(data), [
        const WallLayer(materialId: 'first', thicknessCm: 1e300),
      ]),
      throwsA(
        calculationError(CalculationError.unrepresentableResult, index: 0),
      ),
    );
    (data['materials'] as List)[0]['conductivity'] = 1e-308;
    expect(
      () => calculateWall(
        catalog(data),
        List.filled(3, const WallLayer(materialId: 'first', thicknessCm: 100)),
      ),
      throwsA(calculationError(CalculationError.unrepresentableResult)),
    );
  });

  test('invalid catalog conductivity is rejected before use', () {
    for (final value in [0, -1, '0.8', true, null]) {
      final data = fixture();
      (data['materials'] as List)[0]['conductivity'] = value;
      expect(
        () => catalog(data),
        throwsA(
          catalogError(CatalogError.invalidField, 'materials[0].conductivity'),
        ),
      );
    }
    final json = jsonEncode(fixture())
        .replaceFirst('"conductivity":0.8', '"conductivity":1e999');
    expect(
      () => MaterialCatalog.parse(json),
      throwsA(
        catalogError(CatalogError.invalidField, 'materials[0].conductivity'),
      ),
    );
    for (final value in ['NaN', 'Infinity', '-Infinity']) {
      final invalid = jsonEncode(fixture())
          .replaceFirst('"conductivity":0.8', '"conductivity":$value');
      expect(
        () => MaterialCatalog.parse(invalid),
        throwsA(catalogError(CatalogError.invalidJson, r'$')),
      );
    }
  });

  test('catalog rejects invalid structure, metadata and references', () {
    expect(
      () => MaterialCatalog.parse('{'),
      throwsA(catalogError(CatalogError.invalidJson, r'$')),
    );
    final wrongVersion = fixture()..['schema_version'] = 2;
    expect(
      () => catalog(wrongVersion),
      throwsA(catalogError(CatalogError.unsupportedSchema, 'schema_version')),
    );
    final wrongUnit = fixture()..['conductivity_unit'] = 'other';
    expect(
      () => catalog(wrongUnit),
      throwsA(catalogError(CatalogError.invalidField, 'conductivity_unit')),
    );
    final emptyMaterials = fixture()..['materials'] = [];
    expect(
      () => catalog(emptyMaterials),
      throwsA(catalogError(CatalogError.invalidField, 'materials')),
    );
    final duplicate = fixture();
    (duplicate['materials'] as List)[1]['id'] = 'first';
    expect(
      () => catalog(duplicate),
      throwsA(catalogError(CatalogError.duplicateId, 'materials[1].id')),
    );
    final unknown = fixture();
    (unknown['materials'] as List)[0]['source_id'] = 'missing';
    expect(
      () => catalog(unknown),
      throwsA(
        catalogError(CatalogError.unknownSource, 'materials[0].source_id'),
      ),
    );
    final invalidDate = fixture();
    (invalidDate['sources'] as List)[0]['accessed'] = '2026-02-30';
    expect(
      () => catalog(invalidDate),
      throwsA(catalogError(CatalogError.invalidField, 'sources[0].accessed')),
    );
    final invalidUrl = fixture();
    (invalidUrl['sources'] as List)[0]['url'] = 'http://example.org';
    expect(
      () => catalog(invalidUrl),
      throwsA(catalogError(CatalogError.invalidField, 'sources[0].url')),
    );
    final missingConditions = fixture();
    (missingConditions['materials'] as List)[0]['conditions'] = ' ';
    expect(
      () => catalog(missingConditions),
      throwsA(
        catalogError(CatalogError.invalidField, 'materials[0].conditions'),
      ),
    );
  });
}

class _FailingBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      throw FlutterError('asset unavailable');
}
