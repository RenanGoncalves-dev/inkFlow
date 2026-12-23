import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../core/graphics/image_lifecycle.dart';
import '../features/canvas/core/page_constants.dart';
import '../models/comic_models.dart';
import 'studio_polyline_mixin.dart';

class StudioController extends ChangeNotifier with StudioPolylineMixin {
  StudioController() {
    _pages.add(_createDefaultPage(1));
    _activeLayerByPage[_pages.first.id] = _pages.first.layers.last.id;
  }

  final List<ComicPage> _pages = [];
  final Map<String, String> _activeLayerByPage = {};
  int _activePageIndex = 0;
  int _pageCounter = 1;
  int _layerCounter = 2;
  int _pagesVersion = 0;

  BrushType _selectedBrush = BrushType.pen;
  BrushType _lastDrawingBrush = BrushType.pen;
  Color _selectedColor = Colors.black;
  double _strokeWidth = PageConstants.defaultStrokeWidth;
  int _fillTolerance = 32;
  bool _isShapeFilled = false;
  DrawingStroke? _currentStroke;

  final List<Color> _recentColors = [
    Colors.black, const Color(0xFF4F8EF7), const Color(0xFFE53935),
    const Color(0xFF43A047), const Color(0xFFFB8C00), Colors.white,
  ];

  List<ComicPage> get pages => List.unmodifiable(_pages);
  int get pagesVersion => _pagesVersion;
  int get activePageIndex => _activePageIndex;
  ComicPage get activePage => _pages[_activePageIndex];
  List<DrawingLayer> get layers => activePage.layers;
  BrushType get selectedBrush => _selectedBrush;
  @override
  Color get selectedColor => _selectedColor;
  @override
  double get strokeWidth => _strokeWidth;
  int get fillTolerance => _fillTolerance;
  @override
  bool get isShapeFilled => _isShapeFilled;
  DrawingStroke? get currentStroke => _currentStroke;
  List<Color> get recentColors => List.unmodifiable(_recentColors);
  bool get canUndo => activePage.undoStack.isNotEmpty;
  bool get canRedo => activePage.redoStack.isNotEmpty;
  String get activeLayerId => _activeLayerByPage[activePage.id] ?? activePage.layers.last.id;
  DrawingLayer get activeLayer =>
      activePage.layers.firstWhere((l) => l.id == activeLayerId, orElse: () => activePage.layers.last);
  @override
  bool get canDrawOnActiveLayer => activeLayer.isVisible;

  ComicPage _createDefaultPage(int number) {
    final sketch = DrawingLayer(id: 'l_${++_layerCounter}', name: 'Rascunho');
    final ink = DrawingLayer(id: 'l_${++_layerCounter}', name: 'Arte-Final');
    return ComicPage(id: 'page_$number', title: 'Página $number', layers: [sketch, ink]);
  }

  void loadPages(List<ComicPage> loaded) {
    if (loaded.isEmpty) return;
    final before = collectPageImages(_pages);
    _pages..clear()..addAll(loaded);
    _activeLayerByPage.clear();
    for (final p in _pages) {
      if (p.layers.isNotEmpty) _activeLayerByPage[p.id] = p.layers.last.id;
    }
    _activePageIndex = 0;
    _pageCounter = _pages.length;
    _pagesVersion++;
    clearPolylineQuietly();
    _currentStroke = null;
    disposeOrphanedImages(before: before, after: collectPageImages(_pages));
    notifyListeners();
  }

  void addPage() {
    final page = _createDefaultPage(++_pageCounter);
    _pages.add(page);
    _activePageIndex = _pages.length - 1;
    _activeLayerByPage[page.id] = page.layers.last.id;
    _pagesVersion++;
    notifyListeners();
  }

  void duplicatePage() {
    _pageCounter++;
    final src = activePage;
    final copied = src.layers.map((l) => l.copyWith(id: 'l_${++_layerCounter}')).toList();
    final copy = ComicPage(
      id: 'page_$_pageCounter',
      title: '${src.title} (Cópia)',
      width: src.width,
      height: src.height,
      layers: copied,
    );
    _pages.insert(_activePageIndex + 1, copy);
    _activePageIndex++;
    _activeLayerByPage[copy.id] = copy.layers.last.id;
    _pagesVersion++;
    notifyListeners();
  }

  void deletePage(int index) {
    if (_pages.length <= 1 || index < 0 || index >= _pages.length) return;
    final before = collectPageImages(_pages);
    _activeLayerByPage.remove(_pages.removeAt(index).id);
    if (_activePageIndex >= _pages.length) _activePageIndex = _pages.length - 1;
    _pagesVersion++;
    disposeOrphanedImages(before: before, after: collectPageImages(_pages));
    notifyListeners();
  }

  void switchPage(int index) {
    if (index < 0 || index >= _pages.length || index == _activePageIndex) return;
    _currentStroke = null;
    clearPolylineQuietly();
    _activePageIndex = index;
    notifyListeners();
  }

  void selectBrush(BrushType brush) {
    if (_selectedBrush == brush) return;
    if (_selectedBrush == BrushType.polyline) clearPolylineQuietly();
    _selectedBrush = brush;
    if (brush != BrushType.eyedropper && brush != BrushType.fill && brush != BrushType.lasso) {
      _lastDrawingBrush = brush;
    }
    notifyListeners();
  }

  void setStrokeWidth(double width) {
    _strokeWidth = width.clamp(PageConstants.minStrokeWidth, PageConstants.maxStrokeWidth);
    notifyListeners();
  }
  void setFillTolerance(int tolerance) { _fillTolerance = tolerance.clamp(0, 128); notifyListeners(); }
  void toggleShapeFilled() { _isShapeFilled = !_isShapeFilled; notifyListeners(); }

  void selectColor(Color color) {
    _selectedColor = color;
    _recordRecentColor(color);
    if (_selectedBrush == BrushType.eraser || _selectedBrush == BrushType.eyedropper) {
      _selectedBrush = _lastDrawingBrush;
    }
    notifyListeners();
  }

  void pickColorFromEyedropper(Color color) {
    _selectedColor = color;
    _recordRecentColor(color);
    _selectedBrush = _lastDrawingBrush;
    notifyListeners();
  }

  void _recordRecentColor(Color color) {
    _recentColors.removeWhere((c) => c.toARGB32() == color.toARGB32());
    _recentColors.insert(0, color);
    if (_recentColors.length > 12) _recentColors.removeLast();
  }

  void selectLayer(String layerId) {
    if (activeLayerId == layerId) return;
    _activeLayerByPage[activePage.id] = layerId;
    notifyListeners();
  }

  void addLayer({String? name, ui.Image? rasterImage}) {
    final layer = DrawingLayer(id: 'l_${++_layerCounter}', name: name ?? 'Camada $_layerCounter', rasterImage: rasterImage);
    _commitLayers([...layers, layer]);
    _activeLayerByPage[activePage.id] = layer.id;
    notifyListeners();
  }

  void addScannedLayer(ui.Image image) => addLayer(name: 'Scanner - Rascunho', rasterImage: image);
  void toggleLayerVisibility(String id) => _updateLayerNoUndo(id, (l) => l.copyWith(isVisible: !l.isVisible));
  void setLayerOpacity(String id, double opacity) => _updateLayerNoUndo(id, (l) => l.copyWith(opacity: opacity.clamp(0.0, 1.0)));

  void startStroke(Offset offset) {
    if (!activeLayer.isVisible) return;
    _currentStroke = DrawingStroke(
      brushType: _selectedBrush, color: _selectedColor, width: _strokeWidth,
      isFilled: _isShapeFilled, points: [StrokePoint(offset: offset)],
    );
    notifyListeners();
  }

  void appendPoint(Offset offset) {
    final s = _currentStroke;
    if (s == null) return;
    final isShape = s.brushType == BrushType.line || s.brushType == BrushType.rect ||
        s.brushType == BrushType.ellipse || s.brushType == BrushType.triangle;
    _currentStroke = s.copyWith(
      points: isShape ? [s.points.first, StrokePoint(offset: offset)] : [...s.points, StrokePoint(offset: offset)],
    );
    notifyListeners();
  }

  void endStroke() {
    final s = _currentStroke;
    if (s == null) return;
    _currentStroke = null;
    commitStrokeToActiveLayer(s);
  }

  @override
  void commitStrokeToActiveLayer(DrawingStroke stroke) {
    _commitLayers(layers.map((l) => l.id == activeLayerId ? l.copyWith(strokes: [...l.strokes, stroke]) : l).toList());
    notifyListeners();
  }

  void applyLassoTransform(Map<int, DrawingStroke> updatedByIndex) {
    if (updatedByIndex.isEmpty) return;
    final updatedStrokes = [for (int i = 0; i < activeLayer.strokes.length; i++) updatedByIndex[i] ?? activeLayer.strokes[i]];
    _commitLayers(layers.map((l) => l.id == activeLayerId ? l.copyWith(strokes: updatedStrokes) : l).toList());
    notifyListeners();
  }

  void applyFloodFill(ui.Image filledImage) {
    _commitLayers(layers.map((l) => l.id == activeLayerId ? l.copyWith(rasterImage: filledImage) : l).toList());
    notifyListeners();
  }

  void clearActiveLayer() {
    if (activeLayer.strokes.isEmpty && activeLayer.rasterImage == null) return;
    _commitLayers(layers.map((l) => l.id == activeLayerId ? l.copyWith(strokes: const [], clearRaster: true) : l).toList());
    notifyListeners();
  }

  void undo() {
    if (!canUndo) return;
    final undoList = List<List<DrawingLayer>>.from(activePage.undoStack);
    final prev = undoList.removeLast();
    final redoList = List<List<DrawingLayer>>.from(activePage.redoStack)..add(layers);
    _pages[_activePageIndex] = activePage.copyWith(layers: prev, undoStack: undoList, redoStack: redoList);
    notifyListeners();
  }

  void redo() {
    if (!canRedo) return;
    final redoList = List<List<DrawingLayer>>.from(activePage.redoStack);
    final next = redoList.removeLast();
    final undoList = List<List<DrawingLayer>>.from(activePage.undoStack)..add(layers);
    _pages[_activePageIndex] = activePage.copyWith(layers: next, undoStack: undoList, redoStack: redoList);
    notifyListeners();
  }

  void _commitLayers(List<DrawingLayer> nextLayers) {
    final before = collectPageImages(_pages);
    final undoList = List<List<DrawingLayer>>.from(activePage.undoStack)..add(layers);
    if (undoList.length > PageConstants.maxUndoSteps) undoList.removeAt(0);
    _pages[_activePageIndex] = activePage.copyWith(layers: nextLayers, undoStack: undoList, redoStack: const []);
    disposeOrphanedImages(before: before, after: collectPageImages(_pages));
  }

  void _updateLayerNoUndo(String id, DrawingLayer Function(DrawingLayer) fn) {
    _pages[_activePageIndex] = activePage.copyWith(layers: layers.map((l) => l.id == id ? fn(l) : l).toList());
    notifyListeners();
  }

  @override
  void dispose() {
    for (final image in collectPageImages(_pages)) {
      image.dispose();
    }
    super.dispose();
  }
}
