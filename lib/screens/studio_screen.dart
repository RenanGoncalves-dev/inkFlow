import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../state/studio_controller.dart';
import '../theme/studio_theme.dart';
import '../utils/comic_exporter.dart';
import '../utils/paper_scanner.dart';
import '../utils/project_storage.dart';
import '../widgets/crop_marks_frame.dart';
import '../widgets/drawing_canvas.dart';
import '../widgets/layers_panel.dart';
import '../widgets/pages_drawer.dart';
import '../widgets/rgb_color_picker.dart';
import '../widgets/studio_status_bar.dart';
import '../widgets/tool_rail.dart';

class StudioScreen extends StatefulWidget {
  const StudioScreen({super.key});

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  static const double _compactBreakpoint = 840;
  static const double _narrowTopBarBreakpoint = 720;

  bool _showPages = false;
  bool? _showLayersOverride;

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

  void _togglePages(bool isCompact) {
    setState(() {
      _showPages = !_showPages;
      if (isCompact && _showPages) _showLayersOverride = false;
    });
  }

  void _toggleLayers(bool isCompact, bool currentlyOpen) {
    setState(() {
      _showLayersOverride = !currentlyOpen;
      if (isCompact && (_showLayersOverride ?? false)) _showPages = false;
    });
  }

  void _closeCompactDrawers() {
    setState(() {
      _showPages = false;
      _showLayersOverride = false;
    });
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
            child: LayoutBuilder(
              builder: (_, constraints) {
                final isCompact = constraints.maxWidth < _compactBreakpoint;
                final isNarrowBar = constraints.maxWidth < _narrowTopBarBreakpoint;
                final showLayers = _showLayersOverride ?? !isCompact;

                return Column(
                  children: [
                    _buildTopBar(
                      controller,
                      isCompact: isCompact,
                      isNarrow: isNarrowBar,
                      showLayers: showLayers,
                    ),
                    Expanded(
                      child: Row(
                        children: [
                          ToolRail(
                            onOpenColorPicker: () => _openColorPicker(controller),
                          ),
                          if (!isCompact && _showPages) const PagesDrawer(),
                          Expanded(
                            child: isCompact
                                ? Stack(
                                    children: [
                                      _buildCanvasArea(controller),
                                      if (_showPages || showLayers)
                                        Positioned.fill(
                                          child: GestureDetector(
                                            behavior: HitTestBehavior.opaque,
                                            onTap: _closeCompactDrawers,
                                            child: const ColoredBox(color: Color(0x99000000)),
                                          ),
                                        ),
                                      if (_showPages)
                                        const Positioned(
                                          top: 0,
                                          bottom: 0,
                                          left: 0,
                                          child: PagesDrawer(),
                                        ),
                                      if (showLayers)
                                        const Positioned(
                                          top: 0,
                                          bottom: 0,
                                          right: 0,
                                          child: LayersPanel(),
                                        ),
                                    ],
                                  )
                                : _buildCanvasArea(controller),
                          ),
                          if (!isCompact && showLayers) const LayersPanel(),
                        ],
                      ),
                    ),
                    const StudioStatusBar(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(
    StudioController controller, {
    required bool isCompact,
    required bool isNarrow,
    required bool showLayers,
  }) {
    return Container(
      height: 44,
      padding: EdgeInsets.symmetric(horizontal: isNarrow ? 6 : 10),
      decoration: const BoxDecoration(
        color: StudioTheme.panel,
        border: Border(bottom: BorderSide(color: StudioTheme.border)),
      ),
      child: Row(
        children: [
          if (!isNarrow) ...[
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 6, height: 6, color: StudioTheme.accent),
                const SizedBox(width: 6),
                const Text(
                  'inkFlow',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: StudioTheme.textPrimary,
                  ),
                ),
              ],
            ),
            Container(
              width: 1,
              height: 18,
              margin: const EdgeInsets.symmetric(horizontal: 10),
              color: StudioTheme.borderStrong,
            ),
          ],
          _topAction(
            Icons.collections_bookmark_outlined,
            'Páginas',
            active: _showPages,
            compact: isNarrow,
            onTap: () => _togglePages(isCompact),
          ),
          SizedBox(width: isNarrow ? 4 : 10),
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
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: StudioTheme.textPrimary,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Desfazer',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    onPressed: state.canUndo ? controller.undo : null,
                    icon: const Icon(Icons.undo, size: 17),
                  ),
                  IconButton(
                    tooltip: 'Refazer',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                    onPressed: state.canRedo ? controller.redo : null,
                    icon: const Icon(Icons.redo, size: 17),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Limpar Camada',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            onPressed: controller.clearActiveLayer,
            icon: const Icon(Icons.delete_sweep_outlined, size: 17),
          ),
          PopupMenuButton<String>(
            tooltip: 'Projeto / Exportar',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
            icon: const Icon(Icons.folder_outlined, size: 17),
            onSelected: (v) {
              if (v == 'save') showSaveProjectDialog(context, controller);
              if (v == 'open') showOpenProjectDialog(context, controller);
              if (v == 'png') exportActivePagePng(context, controller.activePage);
              if (v == 'pdf') exportComicPdf(context, controller.pages);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'save',
                child: Text('Salvar Projeto', style: TextStyle(fontSize: 12)),
              ),
              PopupMenuItem(
                value: 'open',
                child: Text('Abrir Projeto', style: TextStyle(fontSize: 12)),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'png',
                child: Text('Exportar Página (PNG)', style: TextStyle(fontSize: 12)),
              ),
              PopupMenuItem(
                value: 'pdf',
                child: Text('Exportar Gibi (PDF)', style: TextStyle(fontSize: 12)),
              ),
            ],
          ),
          if (!isNarrow) const SizedBox(width: 4),
          _topAction(
            Icons.document_scanner_outlined,
            'Scanner',
            compact: isNarrow,
            onTap: () => _openScanner(controller),
          ),
          SizedBox(width: isNarrow ? 2 : 6),
          _topAction(
            Icons.layers_outlined,
            'Camadas',
            active: showLayers,
            compact: isNarrow,
            onTap: () => _toggleLayers(isCompact, showLayers),
          ),
        ],
      ),
    );
  }

  Widget _topAction(
    IconData icon,
    String label, {
    bool active = false,
    bool compact = false,
    required VoidCallback onTap,
  }) {
    final fg = active ? StudioTheme.accent : StudioTheme.textPrimary;
    final button = InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      child: Container(
        height: 30,
        constraints: BoxConstraints(minWidth: compact ? 34 : 0),
        padding: EdgeInsets.symmetric(horizontal: compact ? 6 : 8),
        decoration: BoxDecoration(
          color: active ? StudioTheme.surfaceElevated : Colors.transparent,
          border: Border.all(
            color: active ? StudioTheme.accent : StudioTheme.borderStrong,
          ),
        ),
        alignment: Alignment.center,
        child: compact
            ? Icon(icon, size: 16, color: fg)
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: 6),
                  Text(label, style: TextStyle(fontSize: 11, color: fg)),
                ],
              ),
      ),
    );
    return compact ? Tooltip(message: label, child: button) : button;
  }

  Widget _buildCanvasArea(StudioController controller) {
    return Stack(
      children: [
        ColoredBox(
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
                  builder: (_, aspectRatio, __) => CropMarksFrame(
                    child: AspectRatio(
                      aspectRatio: aspectRatio,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(color: StudioTheme.borderStrong),
                        ),
                        child: const DrawingCanvas(),
                      ),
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
              left: 8,
              right: 8,
              child: Center(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                    decoration: BoxDecoration(
                      color: StudioTheme.panel,
                      border: Border.all(color: StudioTheme.borderStrong),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FilledButton(
                          onPressed: () => controller.finishPolyline(),
                          child: const Text('Concluir (Enter)'),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton(
                          onPressed: () => controller.finishPolyline(closeShape: true),
                          child: const Text('Fechar Forma'),
                        ),
                        const SizedBox(width: 6),
                        TextButton(
                          onPressed: controller.cancelPolyline,
                          child: const Text('Cancelar (Esc)'),
                        ),
                      ],
                    ),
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
