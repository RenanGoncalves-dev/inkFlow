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

        return Container(
          width: 220,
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
                    const Expanded(
                      child: Text(
                        'CAMADAS',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: StudioTheme.textSecondary,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Nova Camada',
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                      onPressed: controller.addLayer,
                      icon: const Icon(Icons.add, size: 18, color: StudioTheme.accent),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    const Text('Opacidade', style: TextStyle(fontSize: 11, color: StudioTheme.textSecondary)),
                    Expanded(
                      child: Slider(
                        value: active.opacity,
                        min: 0,
                        max: 1,
                        onChanged: (v) => controller.setLayerOpacity(active.id, v),
                      ),
                    ),
                    Text('${(active.opacity * 100).round()}%', style: const TextStyle(fontSize: 11)),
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
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 4),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                        decoration: BoxDecoration(
                          color: isActive
                              ? StudioTheme.accent.withValues(alpha: 0.14)
                              : StudioTheme.background,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: isActive ? StudioTheme.accent : StudioTheme.border,
                          ),
                        ),
                        child: Row(
                          children: [
                            InkWell(
                              onTap: () => controller.toggleLayerVisibility(layer.id),
                              child: Icon(
                                layer.isVisible ? Icons.visibility : Icons.visibility_off,
                                size: 16,
                                color: layer.isVisible
                                    ? StudioTheme.textPrimary
                                    : StudioTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(width: 8),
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
