import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../models/comic_models.dart';

final Expando<Path> _strokePathCache = Expando<Path>('inkflow_stroke_path');

Future<ui.Image> renderPageToImage(ComicPage page) async {
  final targetWidth = page.width.round();
  final targetHeight = page.height.round();
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);

  paintComicLayers(canvas, page.size, page.layers);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(targetWidth, targetHeight);
  } finally {
    picture.dispose();
  }
}

void paintComicLayers(
  Canvas canvas,
  Size pageSize,
  List<DrawingLayer> layers, {
  String? activeLayerId,
  DrawingStroke? currentStroke,
  Set<int>? hiddenStrokeIndices,
}) {
  final bounds = Offset.zero & pageSize;
  canvas.drawRect(bounds, Paint()..color = Colors.white);

  for (final layer in layers) {
    if (!layer.isVisible || layer.opacity <= 0.0) continue;

    final isActive = layer.id == activeLayerId;
    final activeStroke = isActive ? currentStroke : null;
    if (layer.rasterImage == null && layer.strokes.isEmpty && activeStroke == null) {
      continue;
    }

    bool hasEraser = activeStroke?.brushType == BrushType.eraser;
    if (!hasEraser) {
      for (int i = 0; i < layer.strokes.length; i++) {
        if (isActive && hiddenStrokeIndices != null && hiddenStrokeIndices.contains(i)) {
          continue;
        }
        if (layer.strokes[i].brushType == BrushType.eraser) {
          hasEraser = true;
          break;
        }
      }
    }

    final needsSaveLayer = layer.opacity < 1.0 || hasEraser;
    if (needsSaveLayer) {
      final layerPaint = Paint()..color = Colors.white.withValues(alpha: layer.opacity);
      canvas.saveLayer(bounds, layerPaint);
    }

    final raster = layer.rasterImage;
    if (raster != null) {
      final src = Rect.fromLTWH(0, 0, raster.width.toDouble(), raster.height.toDouble());
      canvas.drawImageRect(raster, src, bounds, Paint()..filterQuality = FilterQuality.medium);
    }

    for (int i = 0; i < layer.strokes.length; i++) {
      if (isActive && hiddenStrokeIndices != null && hiddenStrokeIndices.contains(i)) {
        continue;
      }
      paintStroke(canvas, layer.strokes[i]);
    }
    if (activeStroke != null) {
      paintStroke(canvas, activeStroke);
    }

    if (needsSaveLayer) {
      canvas.restore();
    }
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
        canvas.drawPath(_getOrBuildTrianglePath(stroke), paint);
      }
      return;
    case BrushType.polyline:
      canvas.drawPath(_getOrBuildPolylinePath(stroke), paint);
      return;
    case BrushType.pencil:
    case BrushType.pen:
    case BrushType.marker:
    case BrushType.eraser:
      if (stroke.points.length == 1) {
        canvas.drawCircle(stroke.points.first.offset, paint.strokeWidth / 2, paint..style = PaintingStyle.fill);
        return;
      }
      canvas.drawPath(_getOrBuildSmoothPath(stroke), paint);
      return;
    case BrushType.fill:
    case BrushType.eyedropper:
    case BrushType.lasso:
      return;
  }
}

Path _getOrBuildTrianglePath(DrawingStroke stroke) {
  final cached = _strokePathCache[stroke];
  if (cached != null) return cached;
  final a = stroke.points.first.offset;
  final b = stroke.points.last.offset;
  final path = Path()
    ..moveTo((a.dx + b.dx) / 2, a.dy)
    ..lineTo(b.dx, b.dy)
    ..lineTo(a.dx, b.dy)
    ..close();
  _strokePathCache[stroke] = path;
  return path;
}

Path _getOrBuildPolylinePath(DrawingStroke stroke) {
  final cached = _strokePathCache[stroke];
  if (cached != null) return cached;
  final path = Path()..moveTo(stroke.points.first.offset.dx, stroke.points.first.offset.dy);
  for (int i = 1; i < stroke.points.length; i++) {
    path.lineTo(stroke.points[i].offset.dx, stroke.points[i].offset.dy);
  }
  if (stroke.isFilled && stroke.points.length >= 3) {
    path.close();
  }
  _strokePathCache[stroke] = path;
  return path;
}

Path _getOrBuildSmoothPath(DrawingStroke stroke) {
  final cached = _strokePathCache[stroke];
  if (cached != null) return cached;
  final path = _buildSmoothPath(stroke.points);
  _strokePathCache[stroke] = path;
  return path;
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
