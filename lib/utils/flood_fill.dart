import 'dart:async';
import 'dart:collection';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

Future<ui.Image?> runFloodFill({
  required ui.Image compositeImage,
  ui.Image? existingLayerImage,
  required int startX,
  required int startY,
  required Color fillColor,
  required int tolerance,
}) async {
  final width = compositeImage.width;
  final height = compositeImage.height;
  if (startX < 0 || startX >= width || startY < 0 || startY >= height) {
    return null;
  }

  final compData =
      await compositeImage.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (compData == null) return null;
  final compBytes = compData.buffer.asUint8List();

  Uint8List? layerBytes;
  if (existingLayerImage != null &&
      existingLayerImage.width == width &&
      existingLayerImage.height == height) {
    final lData =
        await existingLayerImage.toByteData(format: ui.ImageByteFormat.rawRgba);
    layerBytes = lData?.buffer.asUint8List();
  }

  final r = (fillColor.r * 255).round();
  final g = (fillColor.g * 255).round();
  final b = (fillColor.b * 255).round();
  final a = (fillColor.a * 255).round();

  final resultBytes = await Isolate.run(() {
    return _floodFillIsolate(
      compBytes: compBytes,
      layerBytes: layerBytes,
      width: width,
      height: height,
      startX: startX,
      startY: startY,
      fillR: r,
      fillG: g,
      fillB: b,
      fillA: a,
      tolerance: tolerance,
    );
  });

  if (resultBytes == null) return null;

  final completer = Completer<ui.Image>();
  ui.decodeImageFromPixels(
    resultBytes,
    width,
    height,
    ui.PixelFormat.rgba8888,
    completer.complete,
  );
  return completer.future;
}

Uint8List? _floodFillIsolate({
  required Uint8List compBytes,
  required Uint8List? layerBytes,
  required int width,
  required int height,
  required int startX,
  required int startY,
  required int fillR,
  required int fillG,
  required int fillB,
  required int fillA,
  required int tolerance,
}) {
  final startIdx = (startY * width + startX) * 4;
  final targetR = compBytes[startIdx];
  final targetG = compBytes[startIdx + 1];
  final targetB = compBytes[startIdx + 2];
  final targetA = compBytes[startIdx + 3];

  if ((targetR - fillR).abs() <= 2 &&
      (targetG - fillG).abs() <= 2 &&
      (targetB - fillB).abs() <= 2 &&
      (targetA - fillA).abs() <= 2) {
    return null;
  }

  final out = layerBytes != null
      ? Uint8List.fromList(layerBytes)
      : Uint8List(width * height * 4);
  final visited = Uint8List(width * height);
  final queue = Queue<int>()..add(startY * width + startX);
  visited[startY * width + startX] = 1;

  while (queue.isNotEmpty) {
    final pos = queue.removeFirst();
    final pIdx = pos * 4;

    out[pIdx] = fillR;
    out[pIdx + 1] = fillG;
    out[pIdx + 2] = fillB;
    out[pIdx + 3] = fillA;

    final x = pos % width;
    final y = pos ~/ width;

    void tryEnqueue(int nx, int ny) {
      if (nx < 0 || nx >= width || ny < 0 || ny >= height) return;
      final nPos = ny * width + nx;
      if (visited[nPos] != 0) return;
      final idx = nPos * 4;
      if ((compBytes[idx] - targetR).abs() <= tolerance &&
          (compBytes[idx + 1] - targetG).abs() <= tolerance &&
          (compBytes[idx + 2] - targetB).abs() <= tolerance &&
          (compBytes[idx + 3] - targetA).abs() <= tolerance) {
        visited[nPos] = 1;
        queue.add(nPos);
      }
    }

    tryEnqueue(x - 1, y);
    tryEnqueue(x + 1, y);
    tryEnqueue(x, y - 1);
    tryEnqueue(x, y + 1);
  }

  return out;
}
