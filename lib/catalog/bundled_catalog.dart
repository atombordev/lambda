import 'package:flutter/services.dart';

import 'material_catalog.dart';

Future<MaterialCatalog> loadBundledCatalog({AssetBundle? bundle}) async {
  final json = await (bundle ?? rootBundle).loadString('assets/materials.json');
  return MaterialCatalog.parse(json);
}
