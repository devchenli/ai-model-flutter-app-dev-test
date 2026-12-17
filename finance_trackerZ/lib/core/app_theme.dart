import 'package:material_ui/material_ui.dart';

/// 统一的设计规范：颜色、间距、圆角、字体层级。
class AppTheme {
  AppTheme._();

  // 收入/支出使用高对比度且易区分的颜色。
  static const Color income = Color(0xFF1B7F3B); // 深绿，白字对比度充足
  static const Color expense = Color(0xFFC62828); // 深红
  static const Color surfaceTint = Color(0xFF00696F);

  static const double spacingXS = 4;
  static const double spacingS = 8;
  static const double spacingM = 16;
  static const double spacingL = 24;
  static const double radiusCard = 16;
  static const double radiusButton = 12;

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: surfaceTint,
      brightness: Brightness.light,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFFF7F9FA),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusButton),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusButton),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusButton),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(
            horizontal: spacingM, vertical: spacingM),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusCard),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        margin: EdgeInsets.zero,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: false,
        backgroundColor: Color(0xFFF7F9FA),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
    return base;
  }

  /// 收入/支出金额的统一颜色。
  static Color colorFor(bool isIncome) => isIncome ? income : expense;
}
