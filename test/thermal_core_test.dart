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
    expect(actual.version, '1.2.0');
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

  test(
    'experimental material references retain measurements and provenance',
    () async {
      final actual = await loadBundledCatalog();
      for (final (id, value, sourceId) in [
        ('polidori-2024-champagne-adobe', 0.669, 'polidori-2024'),
        ('chen-2023-japanese-cedar', 0.1037, 'chen-2023'),
        ('luo-2017-granite-sample-1', 2.2, 'luo-2017'),
        ('luo-2017-granite-set-2', 2.28, 'luo-2017'),
      ]) {
        final material = actual.materialById(id)!;
        expect(material.conductivity, value);
        expect(material.status, startsWith('experimental'));
        expect(material.conditions, isNotEmpty);
        expect(material.limitations, contains('not'));
        expect(material.source.id, sourceId);
        expect(material.source.license, 'CC BY 4.0');
        expect(material.sourceRecord, isNotEmpty);
        final wall = calculateWall(actual, [
          WallLayer(materialId: id, thicknessCm: 20),
        ]);
        expect(wall.layers.single.resistance, closeTo(0.2 / value, 1e-14));
      }
    },
  );

  test(
    'manufacturer examples cover masonry and distinct insulation types',
    () async {
      final actual = await loadBundledCatalog();
      expect(actual.materials, hasLength(29));
      final manufacturerMaterials = actual.materials
          .where((material) => material.status == 'manufacturer product data')
          .toList();
      expect(manufacturerMaterials, hasLength(18));
      expect(
        manufacturerMaterials.where(
          (material) => material.category == 'masonry',
        ),
        hasLength(5),
      );
      expect(
        manufacturerMaterials.where(
          (material) => material.category == 'insulation',
        ),
        hasLength(13),
      );
      final examples = {
        'wienerberger-olde-cheshire-red-multi': 0.69,
        'wienerberger-warnham-terracotta-stock': 0.6,
        'wienerberger-porotherm-pls190': 0.2,
        'wienerberger-porotherm-plb500': 0.23,
        'xella-ytong-thermultra-pp2-030': 0.07,
        'jub-eps-100': 0.035,
        'knauf-eps-100-t-grigio': 0.031,
        'styrodur-3000-cs': 0.033,
        'rockwool-rwa45': 0.035,
        'steico-flex-036': 0.036,
        'iq3-cellulose-cavity': 0.038,
        'iq3-cellulose-open-blow': 0.039,
        'kingspan-thermawall-tw55': 0.022,
        'foamglas-t4-plus': 0.041,
      };
      for (final entry in examples.entries) {
        final material = actual.materialById(entry.key)!;
        expect(material.conductivity, entry.value, reason: entry.key);
        expect(material.manufacturer, isNotEmpty, reason: entry.key);
        expect(material.productType, isNotEmpty, reason: entry.key);
        expect(material.source.url, startsWith('https://'), reason: entry.key);
        expect(material.conditions, isNotEmpty, reason: entry.key);
        expect(material.limitations, isNotEmpty, reason: entry.key);
      }
      expect(
        actual.materialById('xella-ytong-thermultra-pp2-030')!.limitations,
        contains('design value'),
      );
      expect(
        actual.materialById('foamglas-t4-plus')!.limitations,
        contains('upper bound'),
      );
      expect(
        actual.materialById('iq3-cellulose-cavity')!.conductivity,
        isNot(
          equals(actual.materialById('iq3-cellulose-open-blow')!.conductivity),
        ),
      );
    },
  );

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

  test(
    'temperature profile includes both surface drops for worked example',
    () {
      final wall = calculateWall(catalog(), [
        const WallLayer(materialId: 'first', thicknessCm: 20),
      ]);
      final profile = calculateTemperatureProfile(
        wall,
        indoorTemperature: 20,
        outdoorTemperature: -5,
      );
      final q = 25 / 0.42;
      expect(profile.heatFlux, closeTo(q, 1e-12));
      expect(profile.interfaces.map((p) => p.distanceMeters), [0, 0.2]);
      expect(
        profile.interfaces.first.temperature,
        closeTo(-5 + q * 0.04, 1e-12),
      );
      expect(
        profile.interfaces.last.temperature,
        closeTo(20 - q * 0.13, 1e-12),
      );
    },
  );

  test('multilayer interfaces follow order and permit equal or reversed temperatures', () {
    const a = WallLayer(materialId: 'first', thicknessCm: 12);
    const b = WallLayer(materialId: 'second', thicknessCm: 8);
    final forward = calculateWall(catalog(), [a, b]);
    final reverse = calculateWall(catalog(), [b, a]);
    final p = calculateTemperatureProfile(
      forward,
      indoorTemperature: 20,
      outdoorTemperature: -5,
    );
    final reversedLayers = calculateTemperatureProfile(
      reverse,
      indoorTemperature: 20,
      outdoorTemperature: -5,
    );
    final q = 25 / 2.32;
    expect(forward.uValue, reverse.uValue);
    expect(p.interfaces[1].distanceMeters, closeTo(0.12, 1e-15));
    expect(p.interfaces[1].temperature, closeTo(-5 + q * (0.04 + 0.15), 1e-12));
    expect(
      reversedLayers.interfaces[1].temperature,
      closeTo(-5 + q * 2.04, 1e-12),
    );
    expect(p.interfaces.last.temperature, closeTo(20 - q * 0.13, 1e-12));
    final equal = calculateTemperatureProfile(
      forward,
      indoorTemperature: 10,
      outdoorTemperature: 10,
    );
    expect(equal.heatFlux, 0);
    expect(equal.interfaces.map((p) => p.temperature), everyElement(10));
    final reversed = calculateTemperatureProfile(
      forward,
      indoorTemperature: -5,
      outdoorTemperature: 20,
    );
    expect(reversed.heatFlux, closeTo(-q, 1e-12));
    expect(reversed.interfaces[1].temperature, closeTo(20 - q * 0.19, 1e-12));
  });

  test('invalid or unrepresentable temperatures fail explicitly', () {
    final wall = calculateWall(catalog(), [
      const WallLayer(materialId: 'first', thicknessCm: 20),
    ]);
    for (final value in [
      double.nan,
      double.infinity,
      double.negativeInfinity,
    ]) {
      expect(
        () => calculateTemperatureProfile(
          wall,
          indoorTemperature: value,
          outdoorTemperature: 0,
        ),
        throwsA(calculationError(CalculationError.invalidTemperature)),
      );
    }
    expect(
      () => calculateTemperatureProfile(
        wall,
        indoorTemperature: 1e308,
        outdoorTemperature: -1e308,
      ),
      throwsA(calculationError(CalculationError.unrepresentableResult)),
    );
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
