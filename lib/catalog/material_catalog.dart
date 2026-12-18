import 'dart:convert';

enum CatalogError {
  invalidJson,
  invalidField,
  unsupportedSchema,
  duplicateId,
  unknownSource,
}

class CatalogException implements Exception {
  const CatalogException(this.code, this.path);

  final CatalogError code;
  final String path;

  @override
  String toString() => 'CatalogException: ${code.name} at $path';
}

class MaterialSource {
  const MaterialSource._({
    required this.id,
    required this.citation,
    required this.url,
    required this.revision,
    required this.accessed,
    required this.license,
    required this.licenseUrl,
  });

  final String id;
  final String citation;
  final String url;
  final String revision;
  final String accessed;
  final String license;
  final String licenseUrl;
}

class CatalogMaterial {
  const CatalogMaterial._({
    required this.id,
    required this.name,
    required this.category,
    required this.conductivity,
    required this.status,
    required this.conditions,
    required this.limitations,
    required this.manufacturer,
    required this.productType,
    required this.source,
    required this.sourceRecord,
  });

  final String id;
  final String name;
  final String category;
  final double conductivity;
  final String status;
  final String conditions;
  final String limitations;
  final String? manufacturer;
  final String? productType;
  final MaterialSource source;
  final String sourceRecord;
}

class MaterialCatalog {
  MaterialCatalog._(
    this.version,
    List<MaterialSource> sources,
    List<CatalogMaterial> materials,
  ) : sources = List.unmodifiable(sources),
      materials = List.unmodifiable(materials),
      _byId = Map.unmodifiable({
        for (final material in materials) material.id: material,
      });

  final String version;
  final List<MaterialSource> sources;
  final List<CatalogMaterial> materials;
  final Map<String, CatalogMaterial> _byId;

  CatalogMaterial? materialById(String id) => _byId[id];

  factory MaterialCatalog.parse(String json) {
    final Object? decoded;
    try {
      decoded = jsonDecode(json);
    } on FormatException {
      throw const CatalogException(CatalogError.invalidJson, r'$');
    }
    final root = _object(decoded, r'$');
    if (root['schema_version'] is! int || root['schema_version'] != 1) {
      throw const CatalogException(
        CatalogError.unsupportedSchema,
        'schema_version',
      );
    }
    final version = _text(root, 'catalog_version', r'$');
    if (!RegExp(r'^[0-9]+\.[0-9]+\.[0-9]+$').hasMatch(version)) {
      throw const CatalogException(
        CatalogError.invalidField,
        'catalog_version',
      );
    }
    if (root['conductivity_unit'] != 'W/(m K)') {
      throw const CatalogException(
        CatalogError.invalidField,
        'conductivity_unit',
      );
    }

    final sources = <MaterialSource>[];
    final sourceIds = <String, MaterialSource>{};
    for (final (index, item) in _array(root, 'sources').indexed) {
      final path = 'sources[$index]';
      final obj = _object(item, path);
      final id = _id(obj, path);
      if (sourceIds.containsKey(id)) {
        throw CatalogException(CatalogError.duplicateId, '$path.id');
      }
      final source = MaterialSource._(
        id: id,
        citation: _text(obj, 'citation', path),
        url: _https(obj, 'url', path),
        revision: _text(obj, 'revision', path),
        accessed: _date(obj, 'accessed', path),
        license: _text(obj, 'license', path),
        licenseUrl: _https(obj, 'license_url', path),
      );
      sources.add(source);
      sourceIds[id] = source;
    }

    final materials = <CatalogMaterial>[];
    final materialIds = <String>{};
    for (final (index, item) in _array(root, 'materials').indexed) {
      final path = 'materials[$index]';
      final obj = _object(item, path);
      final id = _id(obj, path);
      if (!materialIds.add(id)) {
        throw CatalogException(CatalogError.duplicateId, '$path.id');
      }
      final source = sourceIds[_text(obj, 'source_id', path)];
      if (source == null) {
        throw CatalogException(CatalogError.unknownSource, '$path.source_id');
      }
      final value = obj['conductivity'];
      if (value is! num || !value.toDouble().isFinite || value <= 0) {
        throw CatalogException(CatalogError.invalidField, '$path.conductivity');
      }
      materials.add(
        CatalogMaterial._(
          id: id,
          name: _text(obj, 'name', path),
          category: _text(obj, 'category', path),
          conductivity: value.toDouble(),
          status: _text(obj, 'status', path),
          conditions: _text(obj, 'conditions', path),
          limitations: _text(obj, 'limitations', path),
          manufacturer: _optionalText(obj, 'manufacturer', path),
          productType: _optionalText(obj, 'product_type', path),
          source: source,
          sourceRecord: _text(obj, 'source_record', path),
        ),
      );
    }
    return MaterialCatalog._(version, sources, materials);
  }
}

Map<String, dynamic> _object(Object? value, String path) {
  if (value is! Map<String, dynamic>) {
    throw CatalogException(CatalogError.invalidField, path);
  }
  return value;
}

List<dynamic> _array(Map<String, dynamic> obj, String key) {
  final value = obj[key];
  if (value is! List || value.isEmpty) {
    throw CatalogException(CatalogError.invalidField, key);
  }
  return value;
}

String _text(Map<String, dynamic> obj, String key, String path) {
  final value = obj[key];
  if (value is! String || value.trim().isEmpty) {
    throw CatalogException(CatalogError.invalidField, '$path.$key');
  }
  return value;
}

String? _optionalText(Map<String, dynamic> obj, String key, String path) {
  if (!obj.containsKey(key)) return null;
  return _text(obj, key, path);
}

String _id(Map<String, dynamic> obj, String path) {
  final id = _text(obj, 'id', path);
  if (!RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$').hasMatch(id)) {
    throw CatalogException(CatalogError.invalidField, '$path.id');
  }
  return id;
}

String _https(Map<String, dynamic> obj, String key, String path) {
  final value = _text(obj, key, path);
  final uri = Uri.tryParse(value);
  if (uri == null || uri.scheme != 'https' || uri.host.isEmpty) {
    throw CatalogException(CatalogError.invalidField, '$path.$key');
  }
  return value;
}

String _date(Map<String, dynamic> obj, String key, String path) {
  final value = _text(obj, key, path);
  final parsed = DateTime.tryParse(value);
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value) ||
      parsed == null ||
      parsed.toIso8601String().substring(0, 10) != value ||
      parsed.year < 1) {
    throw CatalogException(CatalogError.invalidField, '$path.$key');
  }
  return value;
}
