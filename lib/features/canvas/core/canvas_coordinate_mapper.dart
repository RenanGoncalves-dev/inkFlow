import 'dart:ui';

import 'page_constants.dart';

class CanvasCoordinateMapper {
  const CanvasCoordinateMapper({
    required this.pageSize,
    required this.viewportSize,
  });

  final Size pageSize;
  final Size viewportSize;

  bool get isValid =>
      pageSize.width > 0 &&
      pageSize.height > 0 &&
      viewportSize.width > 0 &&
      viewportSize.height > 0;

  double get scaleX => isValid ? viewportSize.width / pageSize.width : 1.0;
  double get scaleY => isValid ? viewportSize.height / pageSize.height : 1.0;

  Offset screenToPage(Offset point) {
    if (!isValid) return Offset.zero;
    return Offset(point.dx / scaleX, point.dy / scaleY);
  }

  Offset pageToScreen(Offset point) {
    if (!isValid) return Offset.zero;
    return Offset(point.dx * scaleX, point.dy * scaleY);
  }

  Offset screenDeltaToPageDelta(Offset delta) {
    if (!isValid) return Offset.zero;
    return Offset(delta.dx / scaleX, delta.dy / scaleY);
  }

  Rect pageRectToScreenRect(Rect rect) {
    return Rect.fromPoints(
      pageToScreen(rect.topLeft),
      pageToScreen(rect.bottomRight),
    );
  }

  Rect screenRectToPageRect(Rect rect) {
    return Rect.fromPoints(
      screenToPage(rect.topLeft),
      screenToPage(rect.bottomRight),
    );
  }

  ({int x, int y}) screenToPagePixel(Offset point) {
    final maxX = pageSize.width.round() - 1;
    final maxY = pageSize.height.round() - 1;
    if (!isValid || maxX < 0 || maxY < 0) return (x: 0, y: 0);
    final pagePoint = screenToPage(point);
    return (
      x: pagePoint.dx.round().clamp(0, maxX),
      y: pagePoint.dy.round().clamp(0, maxY),
    );
  }

  void applyPageToScreenTransform(Canvas canvas) {
    if (isValid) {
      canvas.scale(scaleX, scaleY);
    }
  }

  static Offset legacyPointToPage(Offset point, Size pageSize) {
    final ref = PageConstants.legacyReferenceSize;
    final sx = ref.width == 0 ? 1.0 : pageSize.width / ref.width;
    final sy = ref.height == 0 ? 1.0 : pageSize.height / ref.height;
    return Offset(point.dx * sx, point.dy * sy);
  }

  static double legacyScaleFactor(Size pageSize) {
    final ref = PageConstants.legacyReferenceSize;
    final sx = ref.width == 0 ? 1.0 : pageSize.width / ref.width;
    final sy = ref.height == 0 ? 1.0 : pageSize.height / ref.height;
    return (sx + sy) / 2;
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CanvasCoordinateMapper &&
          other.pageSize == pageSize &&
          other.viewportSize == viewportSize;

  @override
  int get hashCode => Object.hash(pageSize, viewportSize);
}
