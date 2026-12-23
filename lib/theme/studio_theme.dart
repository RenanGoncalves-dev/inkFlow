import 'package:flutter/material.dart';

class StudioTheme {
  StudioTheme._();

  static const Color background = Color(0xFF0B0C0A);
  static const Color panel = Color(0xFF121411);
  static const Color surfaceElevated = Color(0xFF1A1D18);
  static const Color border = Color(0xFF262A24);
  static const Color borderStrong = Color(0xFF3A4037);
  static const Color textPrimary = Color(0xFFF2F4EE);
  static const Color textSecondary = Color(0xFF9DA597);
  static const Color accent = Color(0xFFFFB800);
  static const Color onAccent = Color(0xFF0B0C0A);
  static const Color danger = Color(0xFFFF3B30);

  static const String monoFamily = 'monospace';
  static const List<FontFeature> tabularFigures = [FontFeature.tabularFigures()];

  static ThemeData get darkTheme {
    const zeroShape = RoundedRectangleBorder(borderRadius: BorderRadius.zero);

    return ThemeData(
      brightness: Brightness.dark,
      useMaterial3: true,
      fontFamily: monoFamily,
      scaffoldBackgroundColor: background,
      canvasColor: panel,
      colorScheme: const ColorScheme.dark(
        surface: panel,
        primary: accent,
        onPrimary: onAccent,
        onSurface: textPrimary,
        error: danger,
        onError: textPrimary,
        outline: border,
      ),
      dividerColor: border,
      dividerTheme: const DividerThemeData(
        color: border,
        thickness: 1,
        space: 1,
      ),
      iconTheme: const IconThemeData(color: textSecondary, size: 18),
      textTheme: const TextTheme(
        titleMedium: TextStyle(
          color: textPrimary,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
        bodyMedium: TextStyle(color: textPrimary, fontSize: 13),
        bodySmall: TextStyle(color: textSecondary, fontSize: 11),
        labelSmall: TextStyle(
          color: textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: panel,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: borderStrong),
        ),
      ),
      popupMenuTheme: const PopupMenuThemeData(
        color: panel,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: borderStrong),
        ),
        textStyle: TextStyle(
          color: textPrimary,
          fontFamily: monoFamily,
          fontSize: 12,
        ),
      ),
      tooltipTheme: const TooltipThemeData(
        decoration: BoxDecoration(
          color: surfaceElevated,
          border: Border.fromBorderSide(BorderSide(color: borderStrong)),
        ),
        textStyle: TextStyle(
          color: textPrimary,
          fontFamily: monoFamily,
          fontSize: 11,
        ),
        waitDuration: Duration(milliseconds: 350),
      ),
      snackBarTheme: const SnackBarThemeData(
        backgroundColor: surfaceElevated,
        contentTextStyle: TextStyle(
          color: textPrimary,
          fontFamily: monoFamily,
          fontSize: 12,
        ),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.zero,
          side: BorderSide(color: borderStrong),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          elevation: 0,
          shape: zeroShape,
          textStyle: const TextStyle(
            fontFamily: monoFamily,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textPrimary,
          elevation: 0,
          side: const BorderSide(color: borderStrong),
          shape: zeroShape,
          textStyle: const TextStyle(
            fontFamily: monoFamily,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: textPrimary,
          shape: zeroShape,
          textStyle: const TextStyle(
            fontFamily: monoFamily,
            fontSize: 12,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: ButtonStyle(
          shape: const WidgetStatePropertyAll(zeroShape),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.disabled)) {
              return borderStrong;
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.focused)) {
              return textPrimary;
            }
            return textSecondary;
          }),
          overlayColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.focused)) {
              return accent.withValues(alpha: 0.16);
            }
            if (states.contains(WidgetState.hovered) ||
                states.contains(WidgetState.pressed)) {
              return surfaceElevated;
            }
            return Colors.transparent;
          }),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        isDense: true,
        filled: true,
        fillColor: background,
        labelStyle: TextStyle(color: textSecondary, fontSize: 12),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: borderStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.zero,
          borderSide: BorderSide(color: accent),
        ),
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 2,
        thumbShape: _SquareSliderThumbShape(),
        overlayShape: RoundSliderOverlayShape(overlayRadius: 10),
        activeTrackColor: accent,
        inactiveTrackColor: borderStrong,
        thumbColor: textPrimary,
        overlayColor: Color(0x28FFB800),
        trackShape: RectangularSliderTrackShape(),
      ),
    );
  }
}

class _SquareSliderThumbShape extends SliderComponentShape {
  const _SquareSliderThumbShape();

  static const double _width = 6;
  static const double _height = 12;

  @override
  Size getPreferredSize(bool isEnabled, bool isDiscrete) =>
      const Size(_width, _height);

  @override
  void paint(
    PaintingContext context,
    Offset center, {
    required Animation<double> activationAnimation,
    required Animation<double> enableAnimation,
    required bool isDiscrete,
    required TextPainter labelPainter,
    required RenderBox parentBox,
    required SliderThemeData sliderTheme,
    required TextDirection textDirection,
    required double value,
    required double textScaleFactor,
    required Size sizeWithOverflow,
  }) {
    final canvas = context.canvas;
    final rect = Rect.fromCenter(center: center, width: _width, height: _height);
    canvas.drawRect(
      rect,
      Paint()..color = sliderTheme.thumbColor ?? StudioTheme.textPrimary,
    );
    canvas.drawRect(
      rect,
      Paint()
        ..color = StudioTheme.background
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }
}
