import 'package:lambda/domain/thermal_calculation.dart';
import 'package:material_ui/material_ui.dart';

List<Color> schematicLayerColors(ColorScheme colorScheme) =>
    colorScheme.brightness == Brightness.dark
    ? [
        colorScheme.primaryContainer,
        colorScheme.secondaryContainer,
        colorScheme.tertiaryContainer,
        colorScheme.surfaceContainerHighest,
      ]
    : const [
        Color(0xFFB95832),
        Color(0xFFC8BA7C),
        Color(0xFF8DA8B2),
        Color(0xFFC5BEB2),
      ];

Color schematicLayerColor(ColorScheme colorScheme, int index) {
  final colors = schematicLayerColors(colorScheme);
  return colors[index % colors.length];
}

class LayerSchematic extends StatelessWidget {
  const LayerSchematic({
    required this.layers,
    required this.semanticsLabel,
    super.key,
  });

  final List<LayerResistance> layers;
  final String semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: semanticsLabel,
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: ExcludeSemantics(
          child: CustomPaint(
            painter: _LayerSchematicPainter(
              layers: layers,
              fills: schematicLayerColors(scheme),
              outline: scheme.outline,
            ),
          ),
        ),
      ),
    );
  }
}

class _LayerSchematicPainter extends CustomPainter {
  const _LayerSchematicPainter({
    required this.layers,
    required this.fills,
    required this.outline,
  });

  final List<LayerResistance> layers;
  final List<Color> fills;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    final totalThickness = layers.fold<double>(
      0,
      (total, layer) => total + layer.thicknessMeters,
    );
    if (totalThickness <= 0 || !totalThickness.isFinite) return;

    final border = Paint()
      ..color = outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final fill = Paint()..style = PaintingStyle.fill;
    var left = 0.0;
    for (final (index, layer) in layers.indexed) {
      final width = index == layers.length - 1
          ? size.width - left
          : size.width * layer.thicknessMeters / totalThickness;
      final segment = Rect.fromLTWH(left, 0, width, size.height);
      fill.color = fills[index % fills.length];
      canvas.drawRect(segment, fill);
      canvas.drawRect(segment, border);
      left += width;
    }
    canvas.drawRect(Offset.zero & size, border);
  }

  @override
  bool shouldRepaint(covariant _LayerSchematicPainter oldDelegate) =>
      oldDelegate.layers != layers ||
      oldDelegate.fills != fills ||
      oldDelegate.outline != outline;
}
