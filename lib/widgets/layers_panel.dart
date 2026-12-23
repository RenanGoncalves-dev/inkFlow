import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/comic_models.dart';
import '../state/studio_controller.dart';
import '../theme/studio_theme.dart';

class LayersPanel extends StatelessWidget {
  const LayersPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.read<StudioController>();

    return Selector<StudioController,
        ({List<DrawingLayer> layers, String activeLayerId})>(
      selector: (_, c) => (layers: c.layers, activeLayerId: c.activeLayerId),
      builder: (_, state, __) {
        final active = state.layers.firstWhere(
          (l) => l.id == state.activeLayerId,
          orElse: () => state.layers.last,
        );
        final layerCount = state.layers.length.toString().padLeft(2, '0');

        return Container(
          width: 232,
          decoration: const BoxDecoration(
            color: StudioTheme.panel,
            border: Border(left: BorderSide(color: StudioTheme.border)),
          ),
          child: Column(
            children: [
              Container(
                height: 38,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const BoxDecoration(
                  border: Border(bottom: BorderSide(color: StudioTheme.border)),
                ),
                child: Row(
                  children: [
                    const Text(
                      'CAMADAS',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: StudioTheme.textSecondary,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        border: Border.all(color: StudioTheme.borderStrong),
                      ),
                      child: Text(
                        layerCount,
                        style: const TextStyle(
                          fontSize: 10,
                          color: StudioTheme.textSecondary,
                          fontFeatures: StudioTheme.tabularFigures,
                        ),
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'Nova Camada',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      onPressed: controller.addLayer,
                      icon: const Icon(Icons.add, size: 17, color: StudioTheme.accent),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                child: Row(
                  children: [
                    const Text(
                      'Opacidade',
                      style: TextStyle(fontSize: 11, color: StudioTheme.textSecondary),
                    ),
                    Expanded(
                      child: Slider(
                        value: active.opacity,
                        min: 0,
                        max: 1,
                        onChanged: (v) => controller.setLayerOpacity(active.id, v),
                      ),
                    ),
                    SizedBox(
                      width: 34,
                      child: Text(
                        '${(active.opacity * 100).round()}%',
                        textAlign: TextAlign.right,
                        style: const TextStyle(
                          fontSize: 11,
                          color: StudioTheme.textPrimary,
                          fontFeatures: StudioTheme.tabularFigures,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(6),
                  children: state.layers.reversed.map((layer) {
                    final isActive = layer.id == state.activeLayerId;
                    return InkWell(
                      onTap: () => controller.selectLayer(layer.id),
                      borderRadius: BorderRadius.zero,
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                        decoration: BoxDecoration(
                          color: isActive
                              ? StudioTheme.surfaceElevated
                              : StudioTheme.background,
                          border: Border(
                            left: BorderSide(
                              color: isActive ? StudioTheme.accent : StudioTheme.border,
                              width: isActive ? 2 : 1,
                            ),
                            top: BorderSide(
                              color: isActive
                                  ? StudioTheme.borderStrong
                                  : StudioTheme.border,
                            ),
                            right: BorderSide(
                              color: isActive
                                  ? StudioTheme.borderStrong
                                  : StudioTheme.border,
                            ),
                            bottom: BorderSide(
                              color: isActive
                                  ? StudioTheme.borderStrong
                                  : StudioTheme.border,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Tooltip(
                              message: layer.isVisible
                                  ? 'Ocultar camada'
                                  : 'Mostrar camada',
                              child: InkWell(
                                onTap: () => controller.toggleLayerVisibility(layer.id),
                                borderRadius: BorderRadius.zero,
                                child: Padding(
                                  padding: const EdgeInsets.all(4),
                                  child: Icon(
                                    layer.isVisible
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                    size: 15,
                                    color: layer.isVisible
                                        ? StudioTheme.textPrimary
                                        : StudioTheme.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                layer.name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isActive
                                      ? StudioTheme.textPrimary
                                      : StudioTheme.textSecondary,
                                ),
                              ),
                            ),
                            if (layer.rasterImage != null) ...[
                              const Icon(
                                Icons.image_outlined,
                                size: 13,
                                color: StudioTheme.textSecondary,
                              ),
                              const SizedBox(width: 4),
                            ],
                            if (layer.strokes.isNotEmpty)
                              Text(
                                '${layer.strokes.length}',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: StudioTheme.textSecondary,
                                  fontFeatures: StudioTheme.tabularFigures,
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
