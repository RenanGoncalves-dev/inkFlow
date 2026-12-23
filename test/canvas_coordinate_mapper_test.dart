import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:ink_flow/features/canvas/core/canvas_coordinate_mapper.dart';
import 'package:ink_flow/features/canvas/core/page_constants.dart';

void main() {
  group('CanvasCoordinateMapper', () {
    const mapper = CanvasCoordinateMapper(
      pageSize: PageConstants.defaultSize,
      viewportSize: Size(400, 600),
    );

    test('converts screenToPage and pageToScreen round-trip accurately', () {
      const screenPoint = Offset(125.5, 240.25);
      final pagePoint = mapper.screenToPage(screenPoint);
      expect(pagePoint.dx, closeTo(376.5, 1e-6));
      expect(pagePoint.dy, closeTo(720.75, 1e-6));

      final roundTrip = mapper.pageToScreen(pagePoint);
      expect(roundTrip.dx, closeTo(screenPoint.dx, 1e-6));
      expect(roundTrip.dy, closeTo(screenPoint.dy, 1e-6));
    });

    test('converts deltas and rectangles between spaces', () {
      expect(mapper.screenDeltaToPageDelta(const Offset(10, -20)), const Offset(30, -60));

      const pageRect = Rect.fromLTWH(300, 600, 300, 300);
      final screenRect = mapper.pageRectToScreenRect(pageRect);
      expect(screenRect, const Rect.fromLTWH(100, 200, 100, 100));
      expect(mapper.screenRectToPageRect(screenRect), pageRect);
    });

    test('clamps screenToPagePixel within page bounds', () {
      expect(mapper.screenToPagePixel(const Offset(-50, -50)), (x: 0, y: 0));
      expect(mapper.screenToPagePixel(const Offset(999, 999)), (x: 1199, y: 1799));
      expect(mapper.screenToPagePixel(const Offset(200, 300)), (x: 600, y: 900));
    });

    test('handles empty viewport safely', () {
      const empty = CanvasCoordinateMapper(
        pageSize: PageConstants.defaultSize,
        viewportSize: Size.zero,
      );
      expect(empty.isValid, isFalse);
      expect(empty.scaleX, 1.0);
      expect(empty.scaleY, 1.0);
      expect(empty.screenToPage(const Offset(50, 50)), Offset.zero);
      expect(empty.pageToScreen(const Offset(50, 50)), Offset.zero);
      expect(empty.screenDeltaToPageDelta(const Offset(50, 50)), Offset.zero);
      expect(empty.screenToPagePixel(const Offset(50, 50)), (x: 0, y: 0));
    });

    test('migrates legacy v1 coordinates and stroke width scale', () {
      final migrated = CanvasCoordinateMapper.legacyPointToPage(
        const Offset(200, 300),
        PageConstants.defaultSize,
      );
      expect(migrated, const Offset(600, 900));
      expect(
        CanvasCoordinateMapper.legacyScaleFactor(PageConstants.defaultSize),
        closeTo(3.0, 1e-6),
      );
    });

    test('implements value equality and hashCode', () {
      const same = CanvasCoordinateMapper(
        pageSize: Size(1200, 1800),
        viewportSize: Size(400, 600),
      );
      const different = CanvasCoordinateMapper(
        pageSize: Size(1200, 1800),
        viewportSize: Size(500, 750),
      );
      expect(mapper, equals(same));
      expect(mapper.hashCode, equals(same.hashCode));
      expect(mapper, isNot(equals(different)));
    });
  });
}
