import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/studio_controller.dart';
import '../theme/studio_theme.dart';
import '../utils/comic_exporter.dart';
import '../utils/paper_scanner.dart';
import '../utils/project_storage.dart';
import '../widgets/drawing_canvas.dart';
import '../widgets/layers_panel.dart';
import '../widgets/pages_drawer.dart';
import '../widgets/rgb_color_picker.dart';
import '../widgets/tool_rail.dart';

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  bool _showPages = false;
  bool _showLayers = true;

  Future<void> _openColorPicker(StudioController controller) async {
    final c = await showRgbColorPicker(
      context,
      initialColor: controller.selectedColor,
      recentColors: controller.recentColors,
    );
    if (c != null && mounted) controller.selectColor(c);
  }

  Future<void> _openScanner(StudioController controller) async {
    final image = await showPaperScannerDialog(context);
    if (image == null) return;
    if (!mounted) {
      image.dispose();
      return;
    }
    controller.addScannedLayer(image);
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.read<StudioController>();

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (controller.polylinePoints.isNotEmpty) controller.finishPolyline();
        },
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (controller.polylinePoints.isNotEmpty) controller.cancelPolyline();
        },
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: SafeArea(
            child: Column(
              children: [
                _buildTopBar(controller),
                Expanded(
                  child: Row(
                    children: [
                      ToolRail(
                        onOpenColorPicker: () => _openColorPicker(controller),
                      ),
                      if (_showPages) const PagesDrawer(),
                      Expanded(child: _buildCanvasArea(controller)),
                      if (_showLayers) const LayersPanel(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(StudioController controller) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: const BoxDecoration(
        color: StudioTheme.panel,
        border: Border(bottom: BorderSide(color: StudioTheme.border)),
      ),
      child: Row(
        children: [
          _topAction(Icons.collections_bookmark_outlined, 'Páginas',
              active: _showPages, onTap: () => setState(() => _showPages = !_showPages)),
          const SizedBox(width: 8),
          Expanded(
            child: Selector<StudioController, ({String title, bool canUndo, bool canRedo})>(
              selector: (_, c) => (
                title: c.activePage.title,
                canUndo: c.canUndo,
                canRedo: c.canRedo,
              ),
              builder: (_, state, __) => Row(
                children: [
                  Expanded(
                    child: Text(
                      state.title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Desfazer',
                    onPressed: state.canUndo ? controller.undo : null,
                    icon: const Icon(Icons.undo, size: 18),
                  ),
                  IconButton(
                    tooltip: 'Refazer',
                    onPressed: state.canRedo ? controller.redo : null,
                    icon: const Icon(Icons.redo, size: 18),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Limpar Camada',
            onPressed: controller.clearActiveLayer,
            icon: const Icon(Icons.delete_sweep_outlined, size: 18),
          ),
          PopupMenuButton<String>(
            tooltip: 'Projeto / Exportar',
            color: StudioTheme.panel,
            icon: const Icon(Icons.folder_outlined, size: 18),
            onSelected: (v) {
              if (v == 'save') showSaveProjectDialog(context, controller);
              if (v == 'open') showOpenProjectDialog(context, controller);
              if (v == 'png') exportActivePagePng(context, controller.activePage);
              if (v == 'pdf') exportComicPdf(context, controller.pages);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'save', child: Text('Salvar Projeto', style: TextStyle(fontSize: 13))),
              PopupMenuItem(value: 'open', child: Text('Abrir Projeto', style: TextStyle(fontSize: 13))),
              PopupMenuDivider(),
              PopupMenuItem(value: 'png', child: Text('Exportar Página (PNG)', style: TextStyle(fontSize: 13))),
              PopupMenuItem(value: 'pdf', child: Text('Exportar Gibi (PDF)', style: TextStyle(fontSize: 13))),
            ],
          ),
          _topAction(Icons.document_scanner_outlined, 'Scanner', onTap: () => _openScanner(controller)),
          const SizedBox(width: 6),
          _topAction(Icons.layers_outlined, 'Camadas',
              active: _showLayers, onTap: () => setState(() => _showLayers = !_showLayers)),
        ],
      ),
    );
  }

  Widget _topAction(IconData icon, String label, {bool active = false, required VoidCallback onTap}) {
    final color = active ? StudioTheme.accent : StudioTheme.textPrimary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: active ? StudioTheme.accent.withValues(alpha: 0.14) : null,
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: active ? StudioTheme.accent : StudioTheme.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: color),
            const SizedBox(width: 4),
            Text(label, style: TextStyle(fontSize: 12, color: color)),
          ],
        ),
      ),
    );
  }

  Widget _buildCanvasArea(StudioController controller) {
    return Stack(
      children: [
        Container(
          color: StudioTheme.background,
          child: InteractiveViewer(
            minScale: 0.5,
            maxScale: 5.0,
            boundaryMargin: const EdgeInsets.all(160),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Selector<StudioController, double>(
                  selector: (_, c) => c.activePage.aspectRatio,
                  builder: (_, aspectRatio, __) => AspectRatio(
                    aspectRatio: aspectRatio,
                    child: DecoratedBox(
                      decoration: BoxDecoration(border: Border.all(color: StudioTheme.border)),
                      child: const DrawingCanvas(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Selector<StudioController, bool>(
          selector: (_, c) => c.polylinePoints.isNotEmpty,
          builder: (_, hasPolyline, __) {
            if (!hasPolyline) return const SizedBox.shrink();
            return Positioned(
              bottom: 14,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: StudioTheme.panel,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: StudioTheme.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextButton(
                        onPressed: () => controller.finishPolyline(),
                        child: const Text('Concluir (Enter)', style: TextStyle(fontSize: 12)),
                      ),
                      TextButton(
                        onPressed: () => controller.finishPolyline(closeShape: true),
                        child: const Text('Fechar Forma', style: TextStyle(fontSize: 12)),
                      ),
                      TextButton(
                        onPressed: controller.cancelPolyline,
                        child: const Text('Cancelar (Esc)', style: TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}
