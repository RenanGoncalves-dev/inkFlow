import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';

import '../models/comic_models.dart';
import '../state/studio_controller.dart';
import '../theme/studio_theme.dart';
import '../utils/canvas_renderer.dart';
import '../utils/flood_fill.dart';
import 'lasso_overlay.dart';

class DrawingCanvas extends StatefulWidget {
  const DrawingCanvas({super.key});

  @override
  State<DrawingCanvas> createState() => _DrawingCanvasState();
}

class _DrawingCanvasState extends State<DrawingCanvas> {
  final _boundaryKey = GlobalKey();
  bool _isBusy = false;

  List<Offset> _lassoPath = [];
  Map<int, DrawingStroke>? _capturedStrokes;
  Rect? _lassoBounds;

  Future<void> _handleTapTool(TapUpDetails details, StudioController controller) async {
    final brush = controller.selectedBrush;
    if (brush != BrushType.eyedropper && brush != BrushType.fill) return;
    if (_isBusy) return;

    final boundary = _boundaryKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return;

    _isBusy = true;
    try {
      final image = await boundary.toImage(pixelRatio: 1.0);
      final x = details.localPosition.dx.round().clamp(0, image.width - 1);
      final y = details.localPosition.dy.round().clamp(0, image.height - 1);

      if (brush == BrushType.eyedropper) {
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (data == null) return;
        final o = (y * image.width + x) * 4;
        controller.pickColorFromEyedropper(
          Color.fromARGB(data.getUint8(o + 3), data.getUint8(o), data.getUint8(o + 1), data.getUint8(o + 2)),
        );
      } else if (brush == BrushType.fill) {
        final filled = await runFloodFill(
          compositeImage: image,
          existingLayerImage: controller.activeLayer.rasterImage,
          startX: x,
          startY: y,
          fillColor: controller.selectedColor,
          tolerance: controller.fillTolerance,
        );
        if (filled != null && mounted) controller.applyFloodFill(filled);
      }
    } finally {
      _isBusy = false;
    }
  }

  void _finishLasso(StudioController controller) {
    if (_lassoPath.length < 3) {
      setState(() => _lassoPath = []);
      return;
    }
    final captured = <int, DrawingStroke>{};
    final strokes = controller.activeLayer.strokes;
    for (int i = 0; i < strokes.length; i++) {
      if (strokes[i].points.any((pt) => pointInPolygon(pt.offset, _lassoPath))) {
        captured[i] = strokes[i];
      }
    }
    setState(() {
      _lassoPath = [];
      if (captured.isNotEmpty) {
        _capturedStrokes = captured;
        _lassoBounds = computeStrokesBounds(captured.values);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<StudioController>();
    final brush = controller.selectedBrush;
    final isTapTool = brush == BrushType.eyedropper || brush == BrushType.fill;
    final isPolyline = brush == BrushType.polyline;
    final isLasso = brush == BrushType.lasso;

    return Stack(
      children: [
        ClipRect(
          child: MouseRegion(
            onHover: isPolyline ? (e) => controller.setPolylineHover(e.localPosition) : null,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: isTapTool
                  ? (d) => _handleTapTool(d, controller)
                  : isPolyline
                      ? (d) => controller.addPolylinePoint(d.localPosition)
                      : null,
              onDoubleTap: isPolyline ? () => controller.finishPolyline() : null,
              onPanStart: (isTapTool || isPolyline)
                  ? null
                  : (d) => isLasso
                      ? setState(() => _lassoPath = [d.localPosition])
                      : controller.startStroke(d.localPosition),
              onPanUpdate: (isTapTool || isPolyline)
                  ? null
                  : (d) => isLasso
                      ? setState(() => _lassoPath = [..._lassoPath, d.localPosition])
                      : controller.appendPoint(d.localPosition),
              onPanEnd: (isTapTool || isPolyline)
                  ? null
                  : (_) => isLasso ? _finishLasso(controller) : controller.endStroke(),
              onPanCancel: (isTapTool || isPolyline || isLasso) ? null : controller.endStroke,
              child: RepaintBoundary(
                key: _boundaryKey,
                child: CustomPaint(
                  painter: _CanvasPainter(
                    layers: controller.layers,
                    activeLayerId: controller.activeLayerId,
                    currentStroke: controller.currentStroke,
                    polylinePoints: controller.polylinePoints,
                    polylineHover: controller.polylineHover,
                    polylineColor: controller.selectedColor,
                    polylineWidth: controller.strokeWidth,
                    lassoPath: _lassoPath,
                    hiddenStrokeIndices: _capturedStrokes?.keys.toSet(),
                  ),
                  size: Size.infinite,
                ),
              ),
            ),
          ),
        ),
        if (_capturedStrokes != null && _lassoBounds != null)
          LassoOverlay(
            selectedStrokes: _capturedStrokes!,
            initialBounds: _lassoBounds!,
            onApply: (updated) {
              controller.applyLassoTransform(updated);
              setState(() {
                _capturedStrokes = null;
                _lassoBounds = null;
              });
            },
            onCancel: () => setState(() {
              _capturedStrokes = null;
              _lassoBounds = null;
            }),
          ),
      ],
    );
  }
}

class _CanvasPainter extends CustomPainter {
  const _CanvasPainter({
    required this.layers,
    required this.activeLayerId,
    required this.currentStroke,
    required this.polylinePoints,
    required this.polylineHover,
    required this.polylineColor,
    required this.polylineWidth,
    required this.lassoPath,
    required this.hiddenStrokeIndices,
  });

  final List<DrawingLayer> layers;
  final String activeLayerId;
  final DrawingStroke? currentStroke;
  final List<Offset> polylinePoints;
  final Offset? polylineHover;
  final Color polylineColor;
  final double polylineWidth;
  final List<Offset> lassoPath;
  final Set<int>? hiddenStrokeIndices;

  @override
  void paint(Canvas canvas, Size size) {
    paintComicLayers(
      canvas,
      size,
      layers,
      activeLayerId: activeLayerId,
      currentStroke: currentStroke,
      hiddenStrokeIndices: hiddenStrokeIndices,
    );

    if (polylinePoints.isNotEmpty) {
      final p = Paint()
        ..color = polylineColor
        ..strokeWidth = polylineWidth
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < polylinePoints.length - 1; i++) {
        canvas.drawLine(polylinePoints[i], polylinePoints[i + 1], p);
      }
      if (polylineHover != null) {
        canvas.drawLine(
          polylinePoints.last,
          polylineHover!,
          p..color = polylineColor.withValues(alpha: 0.45),
        );
      }
      for (final pt in polylinePoints) {
        canvas.drawCircle(pt, 3.5, Paint()..color = StudioTheme.accent);
      }
    }

    if (lassoPath.length >= 2) {
      final path = Path()..moveTo(lassoPath.first.dx, lassoPath.first.dy);
      for (final pt in lassoPath.skip(1)) {
        path.lineTo(pt.dx, pt.dy);
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = StudioTheme.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CanvasPainter old) => true;
}
