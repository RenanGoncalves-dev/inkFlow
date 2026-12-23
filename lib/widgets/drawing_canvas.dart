import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/canvas/core/canvas_coordinate_mapper.dart';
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
  bool _isBusy = false;

  List<Offset> _lassoPath = const [];
  Map<int, DrawingStroke>? _capturedStrokes;
  Set<int>? _hiddenStrokeIndices;
  Rect? _lassoBounds;

  Future<void> _handleTapTool(
    TapUpDetails details,
    CanvasCoordinateMapper mapper,
  ) async {
    final controller = context.read<StudioController>();
    final brush = controller.selectedBrush;
    if (brush != BrushType.eyedropper && brush != BrushType.fill) return;
    if (_isBusy || !mapper.isValid) return;

    _isBusy = true;
    ui.Image? image;
    try {
      image = await renderPageToImage(controller.activePage);
      if (!mounted) return;
      final pixel = mapper.screenToPagePixel(details.localPosition);

      if (brush == BrushType.eyedropper) {
        final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
        if (data == null || !mounted) return;
        final o = (pixel.y * image.width + pixel.x) * 4;
        controller.pickColorFromEyedropper(
          Color.fromARGB(
            data.getUint8(o + 3),
            data.getUint8(o),
            data.getUint8(o + 1),
            data.getUint8(o + 2),
          ),
        );
      } else if (brush == BrushType.fill) {
        final filled = await runFloodFill(
          compositeImage: image,
          existingLayerImage: controller.activeLayer.rasterImage,
          startX: pixel.x,
          startY: pixel.y,
          fillColor: controller.selectedColor,
          tolerance: controller.fillTolerance,
        );
        if (filled != null && mounted) {
          controller.applyFloodFill(filled);
        }
      }
    } finally {
      image?.dispose();
      _isBusy = false;
    }
  }

  void _finishLasso(StudioController controller) {
    if (_lassoPath.length < 3) {
      setState(() => _lassoPath = const []);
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
      _lassoPath = const [];
      if (captured.isNotEmpty) {
        _capturedStrokes = captured;
        _hiddenStrokeIndices = captured.keys.toSet();
        _lassoBounds = computeStrokesBounds(captured.values);
      }
    });
  }

  void _clearLassoSelection() {
    setState(() {
      _capturedStrokes = null;
      _hiddenStrokeIndices = null;
      _lassoBounds = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.read<StudioController>();

    return Selector<StudioController, ({Size pageSize, BrushType brush})>(
      selector: (_, c) => (pageSize: c.activePage.size, brush: c.selectedBrush),
      builder: (_, canvasMeta, __) {
        final brush = canvasMeta.brush;
        final isTapTool = brush == BrushType.eyedropper || brush == BrushType.fill;
        final isPolyline = brush == BrushType.polyline;
        final isLasso = brush == BrushType.lasso;

        return LayoutBuilder(
          builder: (_, constraints) {
            final mapper = CanvasCoordinateMapper(
              pageSize: canvasMeta.pageSize,
              viewportSize: constraints.biggest,
            );

            return Stack(
              children: [
                ClipRect(
                  child: MouseRegion(
                    onHover: isPolyline
                        ? (e) => controller.setPolylineHover(mapper.screenToPage(e.localPosition))
                        : null,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: isTapTool
                          ? (d) => _handleTapTool(d, mapper)
                          : isPolyline
                              ? (d) => controller.addPolylinePoint(mapper.screenToPage(d.localPosition))
                              : null,
                      onDoubleTap: isPolyline ? () => controller.finishPolyline() : null,
                      onPanStart: (isTapTool || isPolyline)
                          ? null
                          : (d) {
                              final pt = mapper.screenToPage(d.localPosition);
                              if (isLasso) {
                                setState(() => _lassoPath = [pt]);
                              } else {
                                controller.startStroke(pt);
                              }
                            },
                      onPanUpdate: (isTapTool || isPolyline)
                          ? null
                          : (d) {
                              final pt = mapper.screenToPage(d.localPosition);
                              if (isLasso) {
                                setState(() => _lassoPath = [..._lassoPath, pt]);
                              } else {
                                controller.appendPoint(pt);
                              }
                            },
                      onPanEnd: (isTapTool || isPolyline)
                          ? null
                          : (_) => isLasso ? _finishLasso(controller) : controller.endStroke(),
                      onPanCancel: (isTapTool || isPolyline || isLasso)
                          ? null
                          : controller.endStroke,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          RepaintBoundary(
                            child: Selector<
                                StudioController,
                                ({
                                  List<DrawingLayer> layers,
                                  String activeLayerId,
                                  DrawingStroke? currentStroke,
                                })>(
                              selector: (_, c) => (
                                layers: c.layers,
                                activeLayerId: c.activeLayerId,
                                currentStroke: c.currentStroke,
                              ),
                              builder: (_, layerState, __) => CustomPaint(
                                painter: _ComicCanvasPainter(
                                  mapper: mapper,
                                  layers: layerState.layers,
                                  activeLayerId: layerState.activeLayerId,
                                  currentStroke: layerState.currentStroke,
                                  hiddenStrokeIndices: _hiddenStrokeIndices,
                                ),
                                size: Size.infinite,
                              ),
                            ),
                          ),
                          IgnorePointer(
                            child: Selector<
                                StudioController,
                                ({
                                  List<Offset> polylinePoints,
                                  Offset? polylineHover,
                                  Color selectedColor,
                                  double strokeWidth,
                                })>(
                              selector: (_, c) => (
                                polylinePoints: c.polylinePoints,
                                polylineHover: c.polylineHover,
                                selectedColor: c.selectedColor,
                                strokeWidth: c.strokeWidth,
                              ),
                              builder: (_, toolState, __) => CustomPaint(
                                painter: _ToolOverlayPainter(
                                  mapper: mapper,
                                  polylinePoints: toolState.polylinePoints,
                                  polylineHover: toolState.polylineHover,
                                  polylineColor: toolState.selectedColor,
                                  polylineWidth: toolState.strokeWidth,
                                  lassoPath: _lassoPath,
                                ),
                                size: Size.infinite,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (_capturedStrokes != null && _lassoBounds != null)
                  LassoOverlay(
                    mapper: mapper,
                    selectedStrokes: _capturedStrokes!,
                    initialBounds: _lassoBounds!,
                    onApply: (updated) {
                      controller.applyLassoTransform(updated);
                      _clearLassoSelection();
                    },
                    onCancel: _clearLassoSelection,
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ComicCanvasPainter extends CustomPainter {
  const _ComicCanvasPainter({
    required this.mapper,
    required this.layers,
    required this.activeLayerId,
    required this.currentStroke,
    required this.hiddenStrokeIndices,
  });

  final CanvasCoordinateMapper mapper;
  final List<DrawingLayer> layers;
  final String activeLayerId;
  final DrawingStroke? currentStroke;
  final Set<int>? hiddenStrokeIndices;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    mapper.applyPageToScreenTransform(canvas);
    paintComicLayers(
      canvas,
      mapper.pageSize,
      layers,
      activeLayerId: activeLayerId,
      currentStroke: currentStroke,
      hiddenStrokeIndices: hiddenStrokeIndices,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ComicCanvasPainter old) =>
      old.mapper != mapper ||
      !identical(old.layers, layers) ||
      old.activeLayerId != activeLayerId ||
      old.currentStroke != currentStroke ||
      !identical(old.hiddenStrokeIndices, hiddenStrokeIndices);
}

class _ToolOverlayPainter extends CustomPainter {
  const _ToolOverlayPainter({
    required this.mapper,
    required this.polylinePoints,
    required this.polylineHover,
    required this.polylineColor,
    required this.polylineWidth,
    required this.lassoPath,
  });

  final CanvasCoordinateMapper mapper;
  final List<Offset> polylinePoints;
  final Offset? polylineHover;
  final Color polylineColor;
  final double polylineWidth;
  final List<Offset> lassoPath;

  @override
  void paint(Canvas canvas, Size size) {
    if (polylinePoints.isNotEmpty) {
      canvas.save();
      mapper.applyPageToScreenTransform(canvas);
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
      canvas.restore();

      final dotPaint = Paint()..color = StudioTheme.accent;
      for (final pt in polylinePoints) {
        canvas.drawCircle(mapper.pageToScreen(pt), 3.5, dotPaint);
      }
    }

    if (lassoPath.length >= 2) {
      final first = mapper.pageToScreen(lassoPath.first);
      final path = Path()..moveTo(first.dx, first.dy);
      for (final pt in lassoPath.skip(1)) {
        final screenPt = mapper.pageToScreen(pt);
        path.lineTo(screenPt.dx, screenPt.dy);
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
  bool shouldRepaint(covariant _ToolOverlayPainter old) =>
      old.mapper != mapper ||
      !identical(old.polylinePoints, polylinePoints) ||
      old.polylineHover != polylineHover ||
      old.polylineColor != polylineColor ||
      old.polylineWidth != polylineWidth ||
      !identical(old.lassoPath, lassoPath);
}
