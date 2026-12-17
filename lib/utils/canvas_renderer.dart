import 'package:flutter/material.dart';

import '../models/comic_models.dart';

void paintComicLayers(
  Canvas canvas,
  Size size,
  List<DrawingLayer> layers, {
  String? activeLayerId,
  DrawingStroke? currentStroke,
  Set<int>? hiddenStrokeIndices,
}) {
  final bounds = Offset.zero & size;
  canvas.drawRect(bounds, Paint()..color = Colors.white);

  for (final layer in layers) {
    if (!layer.isVisible) continue;
    final layerPaint = Paint()..color = Colors.white.withValues(alpha: layer.opacity);
    canvas.saveLayer(bounds, layerPaint);

    final raster = layer.rasterImage;
    if (raster != null) {
      final src = Rect.fromLTWH(0, 0, raster.width.toDouble(), raster.height.toDouble());
      canvas.drawImageRect(raster, src, bounds, Paint()..filterQuality = FilterQuality.medium);
    }

    final isActive = layer.id == activeLayerId;
    for (int i = 0; i < layer.strokes.length; i++) {
      if (isActive && hiddenStrokeIndices != null && hiddenStrokeIndices.contains(i)) {
        continue;
      }
      paintStroke(canvas, layer.strokes[i]);
    }
    if (isActive && currentStroke != null) {
      paintStroke(canvas, currentStroke);
    }
    canvas.restore();
  }
}

void paintStroke(Canvas canvas, DrawingStroke stroke) {
  if (stroke.points.isEmpty) return;
  final paint = _buildBrushPaint(stroke);

  switch (stroke.brushType) {
    case BrushType.line:
      if (stroke.points.length >= 2) {
        canvas.drawLine(stroke.points.first.offset, stroke.points.last.offset, paint);
      }
      return;
    case BrushType.rect:
      if (stroke.points.length >= 2) {
        final rect = Rect.fromPoints(stroke.points.first.offset, stroke.points.last.offset);
        canvas.drawRect(rect, paint);
      }
      return;
    case BrushType.ellipse:
      if (stroke.points.length >= 2) {
        final rect = Rect.fromPoints(stroke.points.first.offset, stroke.points.last.offset);
        canvas.drawOval(rect, paint);
      }
      return;
    case BrushType.triangle:
      if (stroke.points.length >= 2) {
        final a = stroke.points.first.offset;
        final b = stroke.points.last.offset;
        final path = Path()
          ..moveTo((a.dx + b.dx) / 2, a.dy)
          ..lineTo(b.dx, b.dy)
          ..lineTo(a.dx, b.dy)
          ..close();
        canvas.drawPath(path, paint);
      }
      return;
    case BrushType.polyline:
      final path = Path()..moveTo(stroke.points.first.offset.dx, stroke.points.first.offset.dy);
      for (int i = 1; i < stroke.points.length; i++) {
        path.lineTo(stroke.points[i].offset.dx, stroke.points[i].offset.dy);
      }
      if (stroke.isFilled && stroke.points.length >= 3) {
        path.close();
      }
      canvas.drawPath(path, paint);
      return;
    case BrushType.pencil:
    case BrushType.pen:
    case BrushType.marker:
    case BrushType.eraser:
      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first.offset, paint.strokeWidth / 2, paint..style = PaintingStyle.fill);
        return;
      }
      canvas.drawPath(_buildSmoothPath(stroke.points), paint);
      return;
    case BrushType.fill:
    case BrushType.eyedropper:
    case BrushType.lasso:
      return;
  }
}

Path _buildSmoothPath(List<StrokePoint> points) {
  final path = Path()..moveTo(points.first.offset.dx, points.first.offset.dy);
  for (int i = 0; i < points.length - 1; i++) {
    final current = points[i].offset;
    final next = points[i + 1].offset;
    final mid = Offset((current.dx + next.dx) / 2, (current.dy + next.dy) / 2);
    path.quadraticBezierTo(current.dx, current.dy, mid.dx, mid.dy);
  }
  path.lineTo(points.last.offset.dx, points.last.offset.dy);
  return path;
}

Paint _buildBrushPaint(DrawingStroke stroke) {
  final isFillable = stroke.brushType == BrushType.rect ||
      stroke.brushType == BrushType.ellipse ||
      stroke.brushType == BrushType.triangle ||
      stroke.brushType == BrushType.polyline;
  final paint = Paint()
    ..style = (isFillable && stroke.isFilled) ? PaintingStyle.fill : PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  switch (stroke.brushType) {
    case BrushType.pencil:
      return paint
        ..color = stroke.color.withValues(alpha: 0.65)
        ..strokeWidth = stroke.width * 0.8;
    case BrushType.marker:
      return paint
        ..color = stroke.color.withValues(alpha: 0.4)
        ..strokeWidth = stroke.width * 2.2
        ..strokeCap = StrokeCap.square;
    case BrushType.eraser:
      return paint
        ..blendMode = BlendMode.clear
        ..strokeWidth = stroke.width * 1.8;
    case BrushType.pen:
    case BrushType.polyline:
    case BrushType.line:
    case BrushType.rect:
    case BrushType.ellipse:
    case BrushType.triangle:
    case BrushType.fill:
    case BrushType.eyedropper:
    case BrushType.lasso:
      return paint
        ..color = stroke.color
        ..strokeWidth = stroke.width;
  }
}
