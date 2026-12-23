import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/comic_models.dart';
import 'canvas_renderer.dart';

Future<Directory> _exportsDir() async {
  final root = await getApplicationDocumentsDirectory();
  final dir = Directory('${root.path}/inkflow_exports');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
}

Future<Uint8List?> renderPageToPngBytes(ComicPage page) async {
  final image = await renderPageToImage(page);
  try {
    final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData?.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}

Future<void> exportActivePagePng(
  BuildContext context,
  ComicPage page,
) async {
  final png = await renderPageToPngBytes(page);
  if (png == null || !context.mounted) return;

  final dir = await _exportsDir();
  final safe = page.title.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  final file = File('${dir.path}/${safe}_${DateTime.now().millisecondsSinceEpoch}.png');
  await file.writeAsBytes(png);

  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('PNG exportado: ${file.path}')),
  );
}

Future<void> exportComicPdf(
  BuildContext context,
  List<ComicPage> pages,
) async {
  final doc = pw.Document();

  for (final page in pages) {
    final png = await renderPageToPngBytes(page);
    if (png == null) continue;
    final memImage = pw.MemoryImage(png);
    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: pw.EdgeInsets.zero,
        build: (_) => pw.Center(child: pw.Image(memImage, fit: pw.BoxFit.contain)),
      ),
    );
  }

  final dir = await _exportsDir();
  final file = File('${dir.path}/inkflow_gibi_${DateTime.now().millisecondsSinceEpoch}.pdf');
  await file.writeAsBytes(await doc.save());

  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('PDF exportado: ${file.path}')),
  );
}
