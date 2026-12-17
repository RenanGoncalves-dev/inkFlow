import 'package:flutter/material.dart';

class StudioTheme {
  StudioTheme._();

  static const Color background = Color(0xFF121214);
  static const Color panel = Color(0xFF1C1C1F);
  static const Color border = Color(0xFF2C2C32);
  static const Color textPrimary = Color(0xFFE8E8ED);
  static const Color textSecondary = Color(0xFF8E8E98);
  static const Color accent = Color(0xFF4F8EF7);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      scaffoldBackgroundColor: background,
      canvasColor: panel,
      colorScheme: const ColorScheme.dark(
        surface: panel,
        primary: accent,
        onSurface: textPrimary,
      ),
      dividerColor: border,
      iconTheme: const IconThemeData(color: textSecondary, size: 18),
      textTheme: const TextTheme(
        bodyMedium: TextStyle(color: textPrimary, fontSize: 13),
        bodySmall: TextStyle(color: textSecondary, fontSize: 11),
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 2,
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 6),
        overlayShape: RoundSliderOverlayShape(overlayRadius: 12),
        activeTrackColor: accent,
        inactiveTrackColor: border,
        thumbColor: textPrimary,
      ),
    );
  }
}
