import 'dart:ui' as ui;

import '../../models/comic_models.dart';

Set<ui.Image> collectPageImages(Iterable<ComicPage> pages) {
  final images = Set<ui.Image>.identity();
  for (final page in pages) {
    _collectFromLayers(page.layers, images);
    for (final snapshot in page.undoStack) {
      _collectFromLayers(snapshot, images);
    }
    for (final snapshot in page.redoStack) {
      _collectFromLayers(snapshot, images);
    }
  }
  return images;
}

void _collectFromLayers(List<DrawingLayer> layers, Set<ui.Image> target) {
  for (final layer in layers) {
    final image = layer.rasterImage;
    if (image != null) {
      target.add(image);
    }
  }
}

List<ui.Image> findOrphanedImages({
  required Set<ui.Image> before,
  required Set<ui.Image> after,
}) {
  return [
    for (final image in before)
      if (!after.contains(image)) image,
  ];
}

void disposeOrphanedImages({
  required Set<ui.Image> before,
  required Set<ui.Image> after,
}) {
  for (final image in findOrphanedImages(before: before, after: after)) {
    image.dispose();
  }
}
