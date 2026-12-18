import 'package:flutter_test/flutter_test.dart';
import 'package:lambda/catalog/bundled_catalog.dart';
import 'package:lambda/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('manufacturer and product type search expose source details', (
    tester,
  ) async {
    final catalog = await loadBundledCatalog();
    await tester.pumpWidget(LambdaApp(catalogLoader: () async => catalog));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    await tester.tap(find.text('Add inner layer'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('material-0')));
    await tester.pumpAndSettle();
    final search = find.byKey(const ValueKey('material-search'));
    await tester.enterText(search, 'glass mineral wool');
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('material-choice-knauf-unifit-035')),
      findsOneWidget,
    );

    await tester.enterText(search, 'ROCKWOOL');
    await tester.pumpAndSettle();
    final choice = find.byKey(const ValueKey('material-choice-rockwool-rwa45'));
    expect(choice, findsOneWidget);
    expect(find.textContaining('Stone wool insulation slab'), findsOneWidget);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<TextFormField>(
            find.byKey(const ValueKey('conductivity-0-rockwool-rwa45')),
          )
          .initialValue,
      '0.035',
    );

    await tester.tap(find.byTooltip('Source and limitations'));
    await tester.pumpAndSettle();
    expect(find.text('Manufacturer'), findsOneWidget);
    expect(find.text('ROCKWOOL'), findsOneWidget);
    expect(find.text('Product type'), findsOneWidget);
    expect(find.text('Stone wool insulation slab'), findsOneWidget);
    expect(
      find.text('https://www.rockwool.com/uk/products/rwa45/'),
      findsWidgets,
    );
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });
}
