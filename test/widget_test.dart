import 'package:flutter_test/flutter_test.dart';
import 'package:lambda/main.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final size in [const Size(320, 480), const Size(1280, 720)]) {
    testWidgets('shows the provisional screen at $size', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const LambdaApp());
      await tester.pumpAndSettle();

      expect(find.text('Thermal transmittance'), findsOneWidget);
      expect(find.text('Application foundation'), findsOneWidget);
      expect(
        find.text(
          'The calculator is not available yet. The interface and visual style are provisional.',
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
