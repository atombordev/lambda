import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

const _pageLight = Color(0xFFDDD9D1);
const _headerLight = Color(0xFFF0EDE7);
const _surfaceLight = Color(0xFFF7F4EE);
const _mutedSurfaceLight = Color(0xFFEDE9E2);
const _inkLight = Color(0xFF203039);
const _mutedLight = Color(0xFF59646A);
const _lineLight = Color(0xFFD6D1C8);
const _accentLight = Color(0xFFAA451E);

const _pageDark = Color(0xFF181614);
const _headerDark = Color(0xFF201D1A);
const _surfaceDark = Color(0xFF282421);
const _mutedSurfaceDark = Color(0xFF201D1A);
const _inkDark = Color(0xFFF2EDE5);
const _mutedDark = Color(0xFFC6BDB2);
const _lineDark = Color(0xFF514A43);
const _accentDark = Color(0xFFFF9A68);

final ThemeData lightAppTheme = _createTheme(
  brightness: Brightness.light,
  page: _pageLight,
  header: _headerLight,
  surface: _surfaceLight,
  mutedSurface: _mutedSurfaceLight,
  ink: _inkLight,
  muted: _mutedLight,
  line: _lineLight,
  accent: _accentLight,
  result: const Color(0xFF343A30),
);

final ThemeData darkAppTheme = _createTheme(
  brightness: Brightness.dark,
  page: _pageDark,
  header: _headerDark,
  surface: _surfaceDark,
  mutedSurface: _mutedSurfaceDark,
  ink: _inkDark,
  muted: _mutedDark,
  line: _lineDark,
  accent: _accentDark,
  result: const Color(0xFF292C23),
);

ThemeData _createTheme({
  required Brightness brightness,
  required Color page,
  required Color header,
  required Color surface,
  required Color mutedSurface,
  required Color ink,
  required Color muted,
  required Color line,
  required Color accent,
  required Color result,
}) {
  final scheme = ColorScheme.fromSeed(seedColor: accent, brightness: brightness)
      .copyWith(
        primary: accent,
        onPrimary: brightness == Brightness.light
            ? Colors.white
            : const Color(0xFF201D1A),
        secondary: muted,
        surface: surface,
        onSurface: ink,
        outline: muted,
        outlineVariant: line,
        surfaceContainerLow: mutedSurface,
        surfaceContainer: surface,
      );
  return ThemeData(
    colorScheme: scheme,
    brightness: brightness,
    useMaterial3: true,
    scaffoldBackgroundColor: page,
    appBarTheme: AppBarTheme(
      backgroundColor: header,
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: ink,
        fontFamily: 'Lambda Header Serif',
        fontFamilyFallback: ['Georgia', 'Times New Roman', 'serif'],
        height: 1,
        letterSpacing: -1.5,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: surface,
      surfaceTintColor: Colors.transparent,
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(7),
        side: BorderSide(color: line),
      ),
    ),
    dividerTheme: DividerThemeData(color: line),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      constraints: const BoxConstraints(minHeight: 52),
      errorMaxLines: 3,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(5),
        borderSide: BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(5),
        borderSide: BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(5),
        borderSide: BorderSide(color: accent, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(5),
        borderSide: BorderSide(color: scheme.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(5),
        borderSide: BorderSide(color: scheme.error, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      ),
    ),
    textTheme: Typography.material2021(
      platform: defaultTargetPlatform,
      colorScheme: scheme,
    ).black.apply(bodyColor: ink, displayColor: ink, fontFamily: 'sans-serif'),
    extensions: [CalculatorColors(result: result)],
  );
}

class CalculatorColors extends ThemeExtension<CalculatorColors> {
  const CalculatorColors({required this.result});

  final Color result;

  @override
  CalculatorColors copyWith({Color? result}) =>
      CalculatorColors(result: result ?? this.result);

  @override
  CalculatorColors lerp(
    covariant ThemeExtension<CalculatorColors>? other,
    double t,
  ) {
    if (other is! CalculatorColors) return this;
    return CalculatorColors(result: Color.lerp(result, other.result, t)!);
  }
}
