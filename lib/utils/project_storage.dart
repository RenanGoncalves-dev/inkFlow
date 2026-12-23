import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';

import '../features/canvas/core/canvas_coordinate_mapper.dart';
import '../features/canvas/core/page_constants.dart';
import '../models/comic_models.dart';
import '../state/studio_controller.dart';
import '../theme/studio_theme.dart';

Future<Directory> _projectsDir() async {
  final root = await getApplicationDocumentsDirectory();
  final dir = Directory('${root.path}/inkflow_projects');
  if (!await dir.exists()) await dir.create(recursive: true);
  return dir;
}

Future<void> showSaveProjectDialog(BuildContext context, StudioController controller) async {
  final nameCtrl = TextEditingController(text: 'meu_gibi');
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: StudioTheme.panel,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: StudioTheme.borderStrong),
      ),
      title: const Text('Salvar Projeto', style: TextStyle(fontSize: 14)),
      content: TextField(
        controller: nameCtrl,
        autofocus: true,
        decoration: const InputDecoration(
          labelText: 'Nome do arquivo (.inkflow.json)',
          isDense: true,
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: StudioTheme.accent,
            foregroundColor: StudioTheme.onAccent,
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
          ),
          onPressed: () => Navigator.pop(ctx, nameCtrl.text.trim()),
          child: const Text('Salvar'),
        ),
      ],
    ),
  );
  nameCtrl.dispose();
  if (name == null || name.isEmpty || !context.mounted) return;

  final path = await saveProjectToFile(name, controller.pages);
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Projeto salvo: $path')));
}

Future<void> showOpenProjectDialog(BuildContext context, StudioController controller) async {
  final dir = await _projectsDir();
  final files = dir
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.inkflow.json'))
      .toList()
    ..sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));

  if (!context.mounted) return;
  final selected = await showDialog<File>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: StudioTheme.panel,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: StudioTheme.borderStrong),
      ),
      title: const Text('Abrir Projeto', style: TextStyle(fontSize: 14)),
      content: SizedBox(
        width: 320,
        height: 240,
        child: files.isEmpty
            ? const Center(child: Text('Nenhum projeto salvo ainda.', style: TextStyle(fontSize: 12)))
            : ListView.builder(
                itemCount: files.length,
                itemBuilder: (_, i) {
                  final f = files[i];
                  final name = f.uri.pathSegments.last.replaceAll('.inkflow.json', '');
                  return ListTile(
                    dense: true,
                    leading: const Icon(Icons.description_outlined, size: 18),
                    title: Text(name, style: const TextStyle(fontSize: 13)),
                    onTap: () => Navigator.pop(ctx, f),
                  );
                },
              ),
      ),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Fechar'))],
    ),
  );
  if (selected == null || !context.mounted) return;

  final pages = await loadProjectFromFile(selected);
  if (pages.isNotEmpty) controller.loadPages(pages);
}

Future<String> saveProjectToFile(String name, List<ComicPage> pages) async {
  final dir = await _projectsDir();
  final safeName = name.replaceAll(RegExp(r'[^a-zA-Z0-9_\-]'), '_');
  final file = File('${dir.path}/$safeName.inkflow.json');

  final encodedPages = <Map<String, dynamic>>[];
  for (final p in pages) {
    final encodedLayers = <Map<String, dynamic>>[];
    for (final l in p.layers) {
      String? rasterB64;
      if (l.rasterImage != null) {
        final data = await l.rasterImage!.toByteData(format: ui.ImageByteFormat.png);
        if (data != null) rasterB64 = base64Encode(data.buffer.asUint8List());
      }
      encodedLayers.add({
        'id': l.id,
        'name': l.name,
        'isVisible': l.isVisible,
        'opacity': l.opacity,
        'rasterBase64': rasterB64,
        'strokes': l.strokes
            .map((s) => {
                  'brushType': s.brushType.name,
                  'color': s.color.toARGB32(),
                  'width': s.width,
                  'isFilled': s.isFilled,
                  'points': s.points.map((pt) => {'x': pt.offset.dx, 'y': pt.offset.dy, 'p': pt.pressure}).toList(),
                })
            .toList(),
      });
    }
    encodedPages.add({
      'id': p.id,
      'title': p.title,
      'width': p.width,
      'height': p.height,
      'layers': encodedLayers,
    });
  }

  await file.writeAsString(jsonEncode({
    'version': PageConstants.currentProjectVersion,
    'pages': encodedPages,
  }));
  return file.path;
}

Future<List<ComicPage>> loadProjectFromFile(File file) async {
  final raw = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
  final version = (raw['version'] as num?)?.toInt() ?? 1;
  final shouldMigrateLegacy = version < PageConstants.currentProjectVersion;
  final pagesJson = (raw['pages'] as List<dynamic>? ?? []);
  final pages = <ComicPage>[];

  for (final pMap in pagesJson.cast<Map<String, dynamic>>()) {
    final pageWidth = (pMap['width'] as num?)?.toDouble() ?? PageConstants.defaultWidth;
    final pageHeight = (pMap['height'] as num?)?.toDouble() ?? PageConstants.defaultHeight;
    final pageSize = Size(pageWidth, pageHeight);
    final widthScale = shouldMigrateLegacy
        ? CanvasCoordinateMapper.legacyScaleFactor(pageSize)
        : 1.0;

    final layers = <DrawingLayer>[];
    for (final lMap in (pMap['layers'] as List<dynamic>).cast<Map<String, dynamic>>()) {
      ui.Image? raster;
      final b64 = lMap['rasterBase64'] as String?;
      if (b64 != null && b64.isNotEmpty) {
        final codec = await ui.instantiateImageCodec(base64Decode(b64));
        raster = (await codec.getNextFrame()).image;
      }
      final strokes = (lMap['strokes'] as List<dynamic>).cast<Map<String, dynamic>>().map((sMap) {
        final brush = BrushType.values.firstWhere(
          (b) => b.name == sMap['brushType'],
          orElse: () => BrushType.pen,
        );
        final pts = (sMap['points'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .map((pt) {
              final rawOffset = Offset(
                (pt['x'] as num).toDouble(),
                (pt['y'] as num).toDouble(),
              );
              return StrokePoint(
                offset: shouldMigrateLegacy
                    ? CanvasCoordinateMapper.legacyPointToPage(rawOffset, pageSize)
                    : rawOffset,
                pressure: (pt['p'] as num?)?.toDouble() ?? 1.0,
              );
            })
            .toList();
        return DrawingStroke(
          brushType: brush,
          color: Color(sMap['color'] as int),
          width: (sMap['width'] as num).toDouble() * widthScale,
          isFilled: (sMap['isFilled'] as bool?) ?? false,
          points: pts,
        );
      }).toList();

      layers.add(DrawingLayer(
        id: lMap['id'] as String,
        name: lMap['name'] as String,
        isVisible: (lMap['isVisible'] as bool?) ?? true,
        opacity: (lMap['opacity'] as num?)?.toDouble() ?? 1.0,
        rasterImage: raster,
        strokes: strokes,
      ));
    }

    pages.add(ComicPage(
      id: pMap['id'] as String,
      title: pMap['title'] as String,
      width: pageWidth,
      height: pageHeight,
      layers: layers,
    ));
  }
  return pages;
}
