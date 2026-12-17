import 'dart:math' as math;

import 'package:lambda/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class CalculatorHeader extends StatelessWidget implements PreferredSizeWidget {
  const CalculatorHeader({
    required this.viewportWidth,
    required this.isDark,
    required this.onToggleTheme,
    super.key,
  });

  final double viewportWidth;
  final bool isDark;
  final VoidCallback onToggleTheme;

  bool get _compact => viewportWidth <= 700;

  @override
  Size get preferredSize => Size.fromHeight(_compact ? 70 : 82);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final strings = AppLocalizations.of(context)!;
    final line = scheme.outlineVariant;
    final gap = _compact ? 12.0 : 21.0;
    final inset = _compact
        ? viewportWidth * .05
        : math.max(viewportWidth * .04, (viewportWidth - 1540) / 2);
    final brand = Flexible(
      child: Semantics(
        header: true,
        child: Text(
          strings.brandName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.appBarTheme.titleTextStyle?.copyWith(
            fontSize: _compact ? 30 : 37,
          ),
        ),
      ),
    );

    return AppBar(
      toolbarHeight: preferredSize.height,
      titleSpacing: 0,
      centerTitle: false,
      excludeHeaderSemantics: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      shape: Border(bottom: BorderSide(color: line)),
      title: Padding(
        padding: EdgeInsets.fromLTRB(inset, 0, inset, 1),
        child: Row(
          children: [
            Expanded(
              child: Row(
                children: [
                  CustomPaint(
                    size: const Size(34, 19),
                    painter: _BrandMark(scheme.primary),
                  ),
                  SizedBox(width: gap),
                  brand,
                  if (!_compact) ...[
                    SizedBox(width: gap),
                    Flexible(
                      flex: 3,
                      child: Container(
                        padding: EdgeInsetsDirectional.only(start: gap),
                        decoration: BoxDecoration(
                          border: BorderDirectional(
                            start: BorderSide(color: line),
                          ),
                        ),
                        child: Text(
                          strings.brandDescription.toUpperCase(),
                          semanticsLabel: strings.brandDescription,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            inherit: false,
                            color: scheme.secondary,
                            fontFamily: 'Lambda Header Sans',
                            fontFamilyFallback: const ['Arial', 'sans-serif'],
                            fontWeight: FontWeight.w700,
                            fontSize: 11,
                            height: 1.5,
                            letterSpacing: 2.09,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 20),
            Tooltip(
              message: isDark
                  ? strings.switchToLightTheme
                  : strings.switchToDarkTheme,
              child: OutlinedButton(
                onPressed: onToggleTheme,
                style:
                    OutlinedButton.styleFrom(
                      foregroundColor: scheme.onSurface,
                      minimumSize: const Size(42, 42),
                      maximumSize: const Size(42, 42),
                      padding: EdgeInsets.zero,
                      visualDensity: VisualDensity.standard,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: const CircleBorder(),
                    ).copyWith(
                      side: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.focused)
                            ? BorderSide(color: scheme.primary, width: 3)
                            : BorderSide(color: line),
                      ),
                    ),
                child: ExcludeSemantics(
                  child: Text(
                    isDark ? '\u263C' : '\u263E',
                    textScaler: TextScaler.noScaling,
                    style: TextStyle(
                      fontFamily: isDark
                          ? 'Lambda Header Sun'
                          : 'Lambda Header Moon',
                      fontWeight: FontWeight.w400,
                      fontSize: 25,
                      height: 1,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandMark extends CustomPainter {
  const _BrandMark(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var index = 0; index < 3; index++) {
      final width = index == 1 ? size.width * .75 : size.width;
      final top = index * 8.0;
      canvas.drawRect(Rect.fromLTWH(0, top, width, 3), paint);
      canvas.drawRect(Rect.fromLTWH(width - 3, top - 2, 3, 7), paint);
    }
  }

  @override
  bool shouldRepaint(_BrandMark oldDelegate) => oldDelegate.color != color;
}
