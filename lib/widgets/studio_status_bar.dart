import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/comic_models.dart';
import '../state/studio_controller.dart';
import '../theme/studio_theme.dart';

class StudioStatusBar extends StatelessWidget {
  const StudioStatusBar({super.key});

  static String _brushLabel(BrushType brush) {
    return switch (brush) {
      BrushType.pencil => 'Lápis',
      BrushType.pen => 'Caneta',
      BrushType.marker => 'Marcador',
      BrushType.eraser => 'Borracha',
      BrushType.fill => 'Balde',
      BrushType.eyedropper => 'Conta-gotas',
      BrushType.polyline => 'Polilinha',
      BrushType.line => 'Linha',
      BrushType.rect => 'Retângulo',
      BrushType.ellipse => 'Elipse',
      BrushType.triangle => 'Triângulo',
      BrushType.lasso => 'Laço',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      width: double.infinity,
      decoration: const BoxDecoration(
        color: StudioTheme.panel,
        border: Border(top: BorderSide(color: StudioTheme.border)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Selector<StudioController, ({BrushType brush, double width})>(
              selector: (_, c) => (brush: c.selectedBrush, width: c.strokeWidth),
              builder: (_, state, __) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    color: StudioTheme.accent,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _brushLabel(state.brush),
                    style: const TextStyle(fontSize: 11, color: StudioTheme.textPrimary),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${state.width.round()}px',
                    style: const TextStyle(
                      fontSize: 11,
                      color: StudioTheme.textSecondary,
                      fontFeatures: StudioTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
            _divider(),
            Selector<StudioController, ({String name, double opacity})>(
              selector: (_, c) => (
                name: c.activeLayer.name,
                opacity: c.activeLayer.opacity,
              ),
              builder: (_, state, __) => Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    state.name,
                    style: const TextStyle(fontSize: 11, color: StudioTheme.textPrimary),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(state.opacity * 100).round()}%',
                    style: const TextStyle(
                      fontSize: 11,
                      color: StudioTheme.textSecondary,
                      fontFeatures: StudioTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
            ),
            _divider(),
            Selector<StudioController,
                ({int pageIndex, int pageCount, int width, int height})>(
              selector: (_, c) => (
                pageIndex: c.activePageIndex,
                pageCount: c.pages.length,
                width: c.activePage.width.round(),
                height: c.activePage.height.round(),
              ),
              builder: (_, state, __) {
                final cur = (state.pageIndex + 1).toString().padLeft(2, '0');
                final total = state.pageCount.toString().padLeft(2, '0');
                return Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$cur/$total',
                      style: const TextStyle(
                        fontSize: 11,
                        color: StudioTheme.textPrimary,
                        fontFeatures: StudioTheme.tabularFigures,
                      ),
                    ),
                    _divider(),
                    Text(
                      '${state.width}×${state.height}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: StudioTheme.textSecondary,
                        fontFeatures: StudioTheme.tabularFigures,
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 14,
      margin: const EdgeInsets.symmetric(horizontal: 10),
      color: StudioTheme.borderStrong,
    );
  }
}
