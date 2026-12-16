import 'package:lambda/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'catalog/bundled_catalog.dart';
import 'ui/app_theme.dart';
import 'ui/wall_calculator_screen.dart';

void main() {
  runApp(const LambdaApp());
}

class LambdaApp extends StatefulWidget {
  const LambdaApp({this.catalogLoader = loadBundledCatalog, super.key});

  final MaterialCatalogLoader catalogLoader;

  @override
  State<LambdaApp> createState() => _LambdaAppState();
}

class _LambdaAppState extends State<LambdaApp> {
  ThemeMode _themeMode = ThemeMode.light;

  void _toggleTheme() {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light
          ? ThemeMode.dark
          : ThemeMode.light;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      theme: lightAppTheme,
      darkTheme: darkAppTheme,
      themeMode: _themeMode,
      home: WallCalculatorScreen(
        isDark: _themeMode == ThemeMode.dark,
        onToggleTheme: _toggleTheme,
        catalogLoader: widget.catalogLoader,
      ),
    );
  }
}
