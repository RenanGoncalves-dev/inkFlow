import 'package:flutter/material.dart';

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
  return Rect.fromLTRB(minX, minY, maxX, maxY).inflate(6);
}

class LassoOverlay extends StatefulWidget {
  const LassoOverlay({
    super.key,
    required this.selectedStrokes,
    required this.initialBounds,
    required this.onApply,
    required this.onCancel,
  });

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

  void _resizeCorner(int corner, Offset delta) {
    setState(() {
      double l = _bounds.left, t = _bounds.top, r = _bounds.right, b = _bounds.bottom;
      if (corner == 0 || corner == 2) l = (l + delta.dx).clamp(-500, r - 16);
      if (corner == 1 || corner == 3) r = (r + delta.dx).clamp(l + 16, 4000);
      if (corner == 0 || corner == 1) t = (t + delta.dy).clamp(-500, b - 16);
      if (corner == 2 || corner == 3) b = (b + delta.dy).clamp(t + 16, 4000);
      _bounds = Rect.fromLTRB(l, t, r, b);
    });
  }

  @override
  Widget build(BuildContext context) {
    final transformed = _buildTransformedStrokes();
    final corners = [_bounds.topLeft, _bounds.topRight, _bounds.bottomLeft, _bounds.bottomRight];

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(
          child: IgnorePointer(
            child: CustomPaint(
              painter: _LassoPainter(strokes: transformed.values.toList(), bounds: _bounds),
            ),
          ),
        ),
        Positioned.fromRect(
          rect: _bounds,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onPanUpdate: (d) => setState(() => _bounds = _bounds.shift(d.delta)),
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
          left: _bounds.left.clamp(8.0, 220.0),
          top: (_bounds.bottom + 8).clamp(8.0, 500.0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            decoration: BoxDecoration(
              color: StudioTheme.panel,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: StudioTheme.border),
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
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        decoration: BoxDecoration(
          color: accent ? StudioTheme.accent : StudioTheme.background,
          borderRadius: BorderRadius.circular(3),
          border: Border.all(color: accent ? StudioTheme.accent : StudioTheme.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: Colors.white),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 11, color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

class _LassoPainter extends CustomPainter {
  const _LassoPainter({required this.strokes, required this.bounds});
  final List<DrawingStroke> strokes;
  final Rect bounds;

  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      paintStroke(canvas, s);
    }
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

    drawDashed(bounds.topLeft, bounds.topRight);
    drawDashed(bounds.topRight, bounds.bottomRight);
    drawDashed(bounds.bottomRight, bounds.bottomLeft);
    drawDashed(bounds.bottomLeft, bounds.topLeft);
  }

  @override
  bool shouldRepaint(covariant _LassoPainter old) => old.strokes != strokes || old.bounds != bounds;
}
