import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

abstract final class AppTheme {
  static const _fontFamily = 'Baloo2';

  static final dark = ThemeData(
    brightness: Brightness.dark,
    fontFamily: _fontFamily,
    scaffoldBackgroundColor: AppColors.navy,
    colorScheme: ColorScheme.fromSeed(
      seedColor: AppColors.purple,
      brightness: Brightness.dark,
      surface: AppColors.navy,
    ),
    textTheme: TextTheme(
      displaySmall: _style(36, 700, 1.15),
      headlineMedium: _style(30, 700, 1.2),
      titleLarge: _style(20, 700, 1.2),
      titleMedium: _style(17, 700, 1.2),
      titleSmall: _style(15, 700, 1.2),
      bodyLarge: _style(17, 500, 1.4, AppColors.textSecondary),
      bodyMedium: _style(14, 500, 1.3, AppColors.textSecondary),
      bodySmall: _style(12, 500, 1.2, AppColors.textSecondary),
      labelLarge: _style(18, 600, 1.2),
    ),
  );

  // Baloo 2 is a variable font, so the weight axis is set explicitly.
  static TextStyle _style(
    double size,
    int weight,
    double height, [
    Color color = AppColors.textPrimary,
  ]) => TextStyle(
    fontFamily: _fontFamily,
    fontSize: size,
    height: height,
    color: color,
    fontWeight: FontWeight(weight),
    fontVariations: [FontVariation.weight(weight.toDouble())],
  );
}
