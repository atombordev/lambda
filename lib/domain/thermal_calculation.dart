import '../catalog/material_catalog.dart';

const double interiorSurfaceResistance = 0.13;
const double exteriorSurfaceResistance = 0.04;

enum CalculationError {
  emptyAssembly,
  unknownMaterial,
  invalidThickness,
  invalidConductivity,
  invalidTemperature,
  unrepresentableResult,
}

class CalculationException implements Exception {
  const CalculationException(this.code, {this.layerIndex, this.materialId});

  final CalculationError code;
  final int? layerIndex;
  final String? materialId;

  @override
  String toString() =>
      'CalculationException: ${code.name} at layer $layerIndex';
}

class WallLayer {
  const WallLayer({required this.materialId, required this.thicknessCm});

  final String materialId;
  final double thicknessCm;
}

class LayerResistance {
  const LayerResistance._(
    this.layer,
    this.material,
    this.thicknessMeters,
    this.resistance,
  );

  final WallLayer layer;
  final CatalogMaterial material;
  final double thicknessMeters;
  final double resistance;
}

class ThermalResult {
  ThermalResult._(
    List<LayerResistance> layers,
    this.totalResistance,
    this.uValue,
  ) : layers = List.unmodifiable(layers);

  final List<LayerResistance> layers;
  final double totalResistance;
  final double uValue;
}

ThermalResult calculateWall(MaterialCatalog catalog, List<WallLayer> layers) {
  if (layers.isEmpty) {
    throw const CalculationException(CalculationError.emptyAssembly);
  }
  final results = <LayerResistance>[];
  for (final (index, layer) in layers.indexed) {
    final material = catalog.materialById(layer.materialId);
    if (material == null) {
      throw CalculationException(
        CalculationError.unknownMaterial,
        layerIndex: index,
        materialId: layer.materialId,
      );
    }
    if (!layer.thicknessCm.isFinite || layer.thicknessCm <= 0) {
      throw CalculationException(
        CalculationError.invalidThickness,
        layerIndex: index,
      );
    }
    final conductivity = material.conductivity;
    if (!conductivity.isFinite || conductivity <= 0) {
      throw CalculationException(
        CalculationError.invalidConductivity,
        layerIndex: index,
      );
    }
    final meters = layer.thicknessCm / 100;
    final resistance = meters / conductivity;
    if (!meters.isFinite ||
        meters <= 0 ||
        !resistance.isFinite ||
        resistance <= 0) {
      throw CalculationException(
        CalculationError.unrepresentableResult,
        layerIndex: index,
      );
    }
    results.add(LayerResistance._(layer, material, meters, resistance));
  }
  // Sum in a consistent order so presentation order cannot change the result.
  final resistances = results.map((result) => result.resistance).toList()
    ..sort();
  var total = interiorSurfaceResistance + exteriorSurfaceResistance;
  for (final resistance in resistances) {
    total += resistance;
    if (!total.isFinite) {
      throw const CalculationException(CalculationError.unrepresentableResult);
    }
  }
  final uValue = 1 / total;
  if (!uValue.isFinite || uValue <= 0) {
    throw const CalculationException(CalculationError.unrepresentableResult);
  }
  return ThermalResult._(results, total, uValue);
}

class TemperaturePoint {
  const TemperaturePoint(this.distanceMeters, this.temperature);

  final double distanceMeters;
  final double temperature;
}

class TemperatureProfile {
  TemperatureProfile._(this.heatFlux, List<TemperaturePoint> interfaces)
    : interfaces = List.unmodifiable(interfaces);

  /// Positive heat flux flows from inside to outside.
  final double heatFlux;

  /// Outside surface, successive interfaces, and inside surface.
  final List<TemperaturePoint> interfaces;
}

TemperatureProfile calculateTemperatureProfile(
  ThermalResult wall, {
  required double indoorTemperature,
  required double outdoorTemperature,
}) {
  if (!indoorTemperature.isFinite || !outdoorTemperature.isFinite) {
    throw const CalculationException(CalculationError.invalidTemperature);
  }
  final delta = indoorTemperature - outdoorTemperature;
  final heatFlux = delta / wall.totalResistance;
  if (!delta.isFinite || !heatFlux.isFinite) {
    throw const CalculationException(CalculationError.unrepresentableResult);
  }
  var distance = 0.0;
  var resistance = exteriorSurfaceResistance;
  final points = <TemperaturePoint>[
    TemperaturePoint(0, outdoorTemperature + heatFlux * resistance),
  ];
  for (final (index, layer) in wall.layers.indexed) {
    distance += layer.thicknessMeters;
    resistance += layer.resistance;
    final temperature = index == wall.layers.length - 1
        ? indoorTemperature - heatFlux * interiorSurfaceResistance
        : outdoorTemperature + heatFlux * resistance;
    if (!distance.isFinite || !temperature.isFinite) {
      throw const CalculationException(CalculationError.unrepresentableResult);
    }
    points.add(TemperaturePoint(distance, temperature));
  }
  if (!points.first.temperature.isFinite) {
    throw const CalculationException(CalculationError.unrepresentableResult);
  }
  return TemperatureProfile._(heatFlux, points);
}
