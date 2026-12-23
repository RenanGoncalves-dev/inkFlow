import 'package:flutter/material.dart';

import '../models/comic_models.dart';

mixin StudioPolylineMixin on ChangeNotifier {
  List<Offset> _polylinePoints = const [];
  Offset? _polylineHover;

  List<Offset> get polylinePoints => _polylinePoints;
  Offset? get polylineHover => _polylineHover;

  bool get canDrawOnActiveLayer;
  Color get selectedColor;
  double get strokeWidth;
  bool get isShapeFilled;
  void commitStrokeToActiveLayer(DrawingStroke stroke);

  void addPolylinePoint(Offset offset) {
    if (!canDrawOnActiveLayer) return;
    _polylinePoints = List<Offset>.unmodifiable([..._polylinePoints, offset]);
    notifyListeners();
  }

  void setPolylineHover(Offset? offset) {
    if (_polylinePoints.isEmpty || _polylineHover == offset) return;
    _polylineHover = offset;
    notifyListeners();
  }

  void finishPolyline({bool closeShape = false}) {
    if (_polylinePoints.length < 2) {
      cancelPolyline();
      return;
    }
    final pts = _polylinePoints.map((p) => StrokePoint(offset: p)).toList();
    if (closeShape && pts.length >= 3) pts.add(pts.first);
    final stroke = DrawingStroke(
      brushType: BrushType.polyline,
      color: selectedColor,
      width: strokeWidth,
      isFilled: closeShape && isShapeFilled,
      points: pts,
    );
    _polylinePoints = const [];
    _polylineHover = null;
    commitStrokeToActiveLayer(stroke);
  }

  void cancelPolyline() {
    if (_polylinePoints.isEmpty && _polylineHover == null) return;
    _polylinePoints = const [];
    _polylineHover = null;
    notifyListeners();
  }

  void clearPolylineQuietly() {
    _polylinePoints = const [];
    _polylineHover = null;
  }
}
