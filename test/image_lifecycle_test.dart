import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ink_flow/core/graphics/image_lifecycle.dart';
import 'package:ink_flow/models/comic_models.dart';
import 'package:ink_flow/state/studio_controller.dart';

Future<ui.Image> _createTestImage() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 2, 2),
    Paint()..color = Colors.black,
  );
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(2, 2);
  } finally {
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('image_lifecycle', () {
    test('collectPageImages deduplicates shared images across layers and stacks', () async {
      final shared = await _createTestImage();
      final onlyUndo = await _createTestImage();
      final onlyRedo = await _createTestImage();
      try {
        final layerShared = DrawingLayer(id: 'l1', name: 'L1', rasterImage: shared);
        final page = ComicPage(
          id: 'p1',
          title: 'P1',
          layers: [layerShared],
          undoStack: [
            [
              layerShared,
              DrawingLayer(id: 'l2', name: 'L2', rasterImage: onlyUndo),
            ],
          ],
          redoStack: [
            [DrawingLayer(id: 'l3', name: 'L3', rasterImage: onlyRedo)],
          ],
        );

        final collected = collectPageImages([page, page]);
        expect(collected.length, 3);
        expect(collected.contains(shared), isTrue);
        expect(collected.contains(onlyUndo), isTrue);
        expect(collected.contains(onlyRedo), isTrue);
      } finally {
        shared.dispose();
        onlyUndo.dispose();
        onlyRedo.dispose();
      }
    });

    test('disposeOrphanedImages disposes only unreferenced images', () async {
      final kept = await _createTestImage();
      final orphan = await _createTestImage();
      try {
        disposeOrphanedImages(
          before: Set<ui.Image>.identity()..addAll([kept, orphan]),
          after: Set<ui.Image>.identity()..add(kept),
        );
        expect(kept.debugDisposed, isFalse);
        expect(orphan.debugDisposed, isTrue);
      } finally {
        if (!kept.debugDisposed) kept.dispose();
        if (!orphan.debugDisposed) orphan.dispose();
      }
    });
  });

  group('StudioController ui.Image lifecycle', () {
    test('clears orphaned redo image when committing a new stroke after undo', () async {
      final controller = StudioController();
      final img1 = await _createTestImage();
      final img2 = await _createTestImage();

      controller.applyFloodFill(img1);
      controller.applyFloodFill(img2);
      controller.undo();
      expect(img2.debugDisposed, isFalse);

      // New stroke clears redo stack, making img2 orphaned.
      controller.startStroke(const Offset(10, 10));
      controller.endStroke();

      expect(img1.debugDisposed, isFalse);
      expect(img2.debugDisposed, isTrue);

      controller.dispose();
      expect(img1.debugDisposed, isTrue);
    });

    test('keeps shared image alive after duplicating and deleting original page', () async {
      final controller = StudioController();
      final shared = await _createTestImage();

      controller.applyFloodFill(shared);
      controller.duplicatePage();
      controller.deletePage(0);

      expect(shared.debugDisposed, isFalse);

      final replacement = ComicPage(
        id: 'p_new',
        title: 'New',
        layers: const [DrawingLayer(id: 'l_new', name: 'New Layer')],
      );
      controller.loadPages([replacement]);

      expect(shared.debugDisposed, isTrue);
      controller.dispose();
    });
  });
}
