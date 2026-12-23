import 'dart:ui';

abstract final class PageConstants {
  static const double defaultWidth = 1200.0;
  static const double defaultHeight = 1800.0;
  static const Size defaultSize = Size(defaultWidth, defaultHeight);

  static const Size legacyReferenceSize = Size(400.0, 600.0);

  static const double minStrokeWidth = 2.0;
  static const double maxStrokeWidth = 120.0;
  static const double defaultStrokeWidth = 12.0;

  static const int currentProjectVersion = 2;
  static const int maxUndoSteps = 30;
}
