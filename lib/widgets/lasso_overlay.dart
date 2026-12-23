import 'package:flutter/material.dart';

import '../features/canvas/core/canvas_coordinate_mapper.dart';
import '../models/comic_models.dart';
import '../theme/studio_theme.dart';
import '../utils/canvas_renderer.dart';

bool pointInPolygon(Offset p, List<Offset> poly) {
  if (poly.length < 3) return false;
  bool inside = false;
  for (int i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    final xi = poly[i].dx, yi = poly[i].dy;
    final xj = poly[j].dx, yj = poly[j].dy;
    final intersect = ((yi > p.dy) != (yj > p.dy)) &&
        (p.dx < (xj - xi) * (p.dy - yi) / ((yj - yi) == 0 ? 1e-6 : (yj - yi)) + xi);
    if (intersect) inside = !inside;
  }
  return inside;
}

Rect computeStrokesBounds(Iterable<DrawingStroke> strokes) {
  double minX = double.infinity, minY = double.infinity;
  double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
  for (final s in strokes) {
    for (final pt in s.points) {
      if (pt.offset.dx < minX) minX = pt.offset.dx;
      if (pt.offset.dy < minY) minY = pt.offset.dy;
      if (pt.offset.dx > maxX) maxX = pt.offset.dx;
      if (pt.offset.dy > maxY) maxY = pt.offset.dy;
    }
  }
  if (!minX.isFinite) return Rect.zero;
  return Rect.fromLTRB(minX, minY, maxX, maxY).inflate(12.0);
}

class LassoOverlay extends StatefulWidget {
  const LassoOverlay({
    super.key,
    required this.mapper,
    required this.selectedStrokes,
    required this.initialBounds,
    required this.onApply,
    required this.onCancel,
  });

  final CanvasCoordinateMapper mapper;
  final Map<int, DrawingStroke> selectedStrokes;
  final Rect initialBounds;
  final ValueChanged<Map<int, DrawingStroke>> onApply;
  final VoidCallback onCancel;

  @override
  State<LassoOverlay> createState() => _LassoOverlayState();
}

class _LassoOverlayState extends State<LassoOverlay> {
  late Rect _bounds;
  bool _flipH = false;

  @override
  void initState() {
    super.initState();
    _bounds = widget.initialBounds;
  }

  Map<int, DrawingStroke> _buildTransformedStrokes() {
    final orig = widget.initialBounds;
    final origW = orig.width < 1 ? 1.0 : orig.width;
    final origH = orig.height < 1 ? 1.0 : orig.height;

    return widget.selectedStrokes.map((idx, stroke) {
      final pts = stroke.points.map((pt) {
        var nx = (pt.offset.dx - orig.left) / origW;
        if (_flipH) nx = 1.0 - nx;
        final ny = (pt.offset.dy - orig.top) / origH;
        return StrokePoint(
          offset: Offset(_bounds.left + nx * _bounds.width, _bounds.top + ny * _bounds.height),
          pressure: pt.pressure,
        );
      }).toList();
      return MapEntry(idx, stroke.copyWith(points: pts));
    });
  }

  void _resizeCorner(int corner, Offset screenDelta) {
    final delta = widget.mapper.screenDeltaToPageDelta(screenDelta);
    final pageW = widget.mapper.pageSize.width;
    final pageH = widget.mapper.pageSize.height;
    const minSize = 24.0;
    setState(() {
      double l = _bounds.left, t = _bounds.top, r = _bounds.right, b = _bounds.bottom;
      if (corner == 0 || corner == 2) l = (l + delta.dx).clamp(-pageW, r - minSize);
      if (corner == 1 || corner == 3) r = (r + delta.dx).clamp(l + minSize, pageW * 2);
      if (corner == 0 || corner == 1) t = (t + delta.dy).clamp(-pageH, b - minSize);
      if (corner == 2 || corner == 3) b = (b + delta.dy).clamp(t + minSize, pageH * 2);
      _bounds = Rect.fromLTRB(l, t, r, b);
    });
  }

  @override
  Widget build(BuildContext context) {
    final transformed = _buildTransformedStrokes();
    final screenBounds = widget.mapper.pageRectToScreenRect(_bounds);
    final corners = [
      screenBounds.topLeft,
      screenBounds.topRight,
      screenBounds.bottomLeft,
      screenBounds.bottomRight,
    ];
    final maxToolbarLeft =
        (widget.mapper.viewportSize.width - 220.0).clamp(8.0, double.infinity);
    final maxToolbarTop =
        (widget.mapper.viewportSize.height - 44.0).clamp(8.0, double.infinity);

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _LassoPainter(
                mapper: widget.mapper,
                strokes: transformed.values.toList(),
                screenBounds: screenBounds,
              ),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: screenBounds,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onPanUpdate: (d) => setState(
              () => _bounds = _bounds.shift(widget.mapper.screenDeltaToPageDelta(d.delta)),
            ),
          ),
        ),
        for (int i = 0; i < 4; i++)
          Positioned(
            left: corners[i].dx - 7,
            top: corners[i].dy - 7,
            child: GestureDetector(
              onPanUpdate: (d) => _resizeCorner(i, d.delta),
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: StudioTheme.panel,
                  border: Border.all(color: StudioTheme.accent, width: 1.5),
                ),
              ),
            ),
          ),
        Positioned(
          left: screenBounds.left.clamp(8.0, maxToolbarLeft),
          top: (screenBounds.bottom + 8).clamp(8.0, maxToolbarTop),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: StudioTheme.panel,
              border: Border.all(color: StudioTheme.borderStrong),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _actionBtn(Icons.flip, 'Espelhar', () => setState(() => _flipH = !_flipH)),
                const SizedBox(width: 4),
                _actionBtn(Icons.check, 'Aplicar', () => widget.onApply(transformed), accent: true),
                const SizedBox(width: 4),
                _actionBtn(Icons.close, 'Cancelar', widget.onCancel),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _actionBtn(IconData icon, String label, VoidCallback onTap, {bool accent = false}) {
    final fg = accent ? StudioTheme.onAccent : StudioTheme.textPrimary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: accent ? StudioTheme.accent : StudioTheme.background,
          border: Border.all(color: accent ? StudioTheme.accent : StudioTheme.borderStrong),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: accent ? FontWeight.w600 : FontWeight.w400,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LassoPainter extends CustomPainter {
  const _LassoPainter({
    required this.mapper,
    required this.strokes,
    required this.screenBounds,
  });

  final CanvasCoordinateMapper mapper;
  final List<DrawingStroke> strokes;
  final Rect screenBounds;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    mapper.applyPageToScreenTransform(canvas);
    for (final s in strokes) {
      paintStroke(canvas, s);
    }
    canvas.restore();

    final paint = Paint()
      ..color = StudioTheme.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    const dash = 5.0;
    const gap = 4.0;
    void drawDashed(Offset a, Offset b) {
      final total = (b - a).distance;
      final dir = (b - a) / (total == 0 ? 1 : total);
      double d = 0;
      while (d < total) {
        final end = (d + dash).clamp(0.0, total);
        canvas.drawLine(a + dir * d, a + dir * end, paint);
        d += dash + gap;
      }
    }

    drawDashed(screenBounds.topLeft, screenBounds.topRight);
    drawDashed(screenBounds.topRight, screenBounds.bottomRight);
    drawDashed(screenBounds.bottomRight, screenBounds.bottomLeft);
    drawDashed(screenBounds.bottomLeft, screenBounds.topLeft);
  }

  @override
  bool shouldRepaint(covariant _LassoPainter old) =>
      old.mapper != mapper ||
      old.strokes != strokes ||
      old.screenBounds != screenBounds;
}
