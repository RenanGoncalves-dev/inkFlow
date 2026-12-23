import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../features/canvas/core/page_constants.dart';

enum BrushType {
  pencil,
  pen,
  marker,
  eraser,
  fill,
  eyedropper,
  polyline,
  line,
  rect,
  ellipse,
  triangle,
  lasso,
}

class StrokePoint {
  const StrokePoint({
    required this.offset,
    this.pressure = 1.0,
  });

  final Offset offset;
  final double pressure;
}

class DrawingStroke {
  const DrawingStroke({
    required this.brushType,
    required this.color,
    required this.width,
    required this.points,
    this.isFilled = false,
  });

  final BrushType brushType;
  final Color color;
  final double width;
  final List<StrokePoint> points;
  final bool isFilled;

  DrawingStroke copyWith({
    BrushType? brushType,
    Color? color,
    double? width,
    List<StrokePoint>? points,
    bool? isFilled,
  }) {
    return DrawingStroke(
      brushType: brushType ?? this.brushType,
      color: color ?? this.color,
      width: width ?? this.width,
      points: points ?? this.points,
      isFilled: isFilled ?? this.isFilled,
    );
  }
}

class DrawingLayer {
  const DrawingLayer({
    required this.id,
    required this.name,
    this.isVisible = true,
    this.opacity = 1.0,
    this.strokes = const [],
    this.rasterImage,
    this.backgroundImage,
  });

  final String id;
  final String name;
  final bool isVisible;
  final double opacity;
  final List<DrawingStroke> strokes;
  final ui.Image? rasterImage;
  final String? backgroundImage;

  DrawingLayer copyWith({
    String? id,
    String? name,
    bool? isVisible,
    double? opacity,
    List<DrawingStroke>? strokes,
    ui.Image? rasterImage,
    bool clearRaster = false,
    String? backgroundImage,
  }) {
    return DrawingLayer(
      id: id ?? this.id,
      name: name ?? this.name,
      isVisible: isVisible ?? this.isVisible,
      opacity: opacity ?? this.opacity,
      strokes: strokes ?? this.strokes,
      rasterImage: clearRaster ? null : (rasterImage ?? this.rasterImage),
      backgroundImage: backgroundImage ?? this.backgroundImage,
    );
  }
}

class ComicPage {
  const ComicPage({
    required this.id,
    required this.title,
    this.width = PageConstants.defaultWidth,
    this.height = PageConstants.defaultHeight,
    required this.layers,
    this.undoStack = const [],
    this.redoStack = const [],
  });

  final String id;
  final String title;
  final double width;
  final double height;
  final List<DrawingLayer> layers;
  final List<List<DrawingLayer>> undoStack;
  final List<List<DrawingLayer>> redoStack;

  Size get size => Size(width, height);
  double get aspectRatio => height == 0
      ? PageConstants.defaultWidth / PageConstants.defaultHeight
      : width / height;

  ComicPage copyWith({
    String? id,
    String? title,
    double? width,
    double? height,
    List<DrawingLayer>? layers,
    List<List<DrawingLayer>>? undoStack,
    List<List<DrawingLayer>>? redoStack,
  }) {
    return ComicPage(
      id: id ?? this.id,
      title: title ?? this.title,
      width: width ?? this.width,
      height: height ?? this.height,
      layers: layers ?? this.layers,
      undoStack: undoStack ?? this.undoStack,
      redoStack: redoStack ?? this.redoStack,
    );
  }
}
