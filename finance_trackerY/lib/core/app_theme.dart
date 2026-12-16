import 'package:material_ui/material_ui.dart';

/// Central design tokens: colors, spacing, radii. Material 3 color
/// schemes are derived from two seed colors so income/expense are
/// consistently color-coded across the app.
class AppTheme {
  const AppTheme._();

  static const incomeColor = Color(0xFF2E7D32); // green 800
  static const expenseColor = Color(0xFFC62828); // red 800

  static const double spacing = 16;
  static const double spacingSmall = 8;
  static const BorderRadius cardRadius = BorderRadius.all(Radius.circular(16));

  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF3F51B5),
      brightness: Brightness.light,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surfaceContainerLowest,
      appBarTheme: const AppBarTheme(centerTitle: false),
      cardTheme: const CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: cardRadius),
        elevation: 0,
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        isDense: true,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    );
  }

  static ThemeData dark() {
    final scheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF3F51B5),
      brightness: Brightness.dark,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      cardTheme: const CardThemeData(
        shape: RoundedRectangleBorder(borderRadius: cardRadius),
        elevation: 0,
        clipBehavior: Clip.antiAlias,
      ),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}