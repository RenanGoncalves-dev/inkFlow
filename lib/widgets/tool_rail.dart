import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../features/canvas/core/page_constants.dart';
import '../models/comic_models.dart';
import '../state/studio_controller.dart';
import '../theme/studio_theme.dart';

class ToolRail extends StatelessWidget {
  const ToolRail({
    super.key,
    required this.onOpenColorPicker,
  });

  final VoidCallback onOpenColorPicker;

  static const _tools = [
    (BrushType.pencil, Icons.create_outlined, 'Lápis'),
    (BrushType.pen, Icons.edit, 'Caneta'),
    (BrushType.marker, Icons.brush, 'Marcador'),
    (BrushType.eraser, Icons.cleaning_services_outlined, 'Borracha'),
    (BrushType.fill, Icons.format_color_fill, 'Balde de Tinta'),
    (BrushType.eyedropper, Icons.colorize, 'Conta-gotas'),
    (BrushType.lasso, Icons.gesture, 'Laço de Seleção'),
  ];

  static const _shapes = [
    (BrushType.polyline, Icons.polyline, 'Polilinha'),
    (BrushType.line, Icons.show_chart, 'Linha Reta'),
    (BrushType.rect, Icons.crop_square, 'Retângulo'),
    (BrushType.ellipse, Icons.circle_outlined, 'Elipse'),
    (BrushType.triangle, Icons.change_history, 'Triângulo'),
  ];

  bool _isShapeOrPoly(BrushType b) =>
      b == BrushType.polyline ||
      b == BrushType.line ||
      b == BrushType.rect ||
      b == BrushType.ellipse ||
      b == BrushType.triangle;

  @override
  Widget build(BuildContext context) {
    final controller = context.read<StudioController>();
    return Selector<StudioController,
        ({BrushType brush, bool isFilled, Color color, double width})>(
      selector: (_, c) => (
        brush: c.selectedBrush,
        isFilled: c.isShapeFilled,
        color: c.selectedColor,
        width: c.strokeWidth,
      ),
      builder: (_, state, __) {
        final shapeActive = _isShapeOrPoly(state.brush);
        return Container(
          width: 48,
          decoration: const BoxDecoration(
            color: StudioTheme.panel,
            border: Border(right: BorderSide(color: StudioTheme.border)),
          ),
          child: Column(
            children: [
              for (final (type, icon, tip) in _tools)
                IconButton(
                  tooltip: tip,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minHeight: 34, minWidth: 40),
                  onPressed: () => controller.selectBrush(type),
                  icon: Icon(
                    icon,
                    size: 18,
                    color: state.brush == type
                        ? StudioTheme.accent
                        : StudioTheme.textSecondary,
                  ),
                ),
              PopupMenuButton<BrushType>(
                tooltip: 'Formas e Polilinha',
                color: StudioTheme.panel,
                onSelected: controller.selectBrush,
                icon: Icon(
                  Icons.category_outlined,
                  size: 18,
                  color: shapeActive ? StudioTheme.accent : StudioTheme.textSecondary,
                ),
                itemBuilder: (_) => [
                  for (final (type, icon, label) in _shapes)
                    PopupMenuItem(
                      value: type,
                      child: Row(
                        children: [
                          Icon(
                            icon,
                            size: 16,
                            color: state.brush == type ? StudioTheme.accent : null,
                          ),
                          const SizedBox(width: 8),
                          Text(label, style: const TextStyle(fontSize: 13)),
                        ],
                      ),
                    ),
                ],
              ),
              if (shapeActive)
                IconButton(
                  tooltip: state.isFilled ? 'Preenchido' : 'Contorno',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minHeight: 32, minWidth: 40),
                  onPressed: controller.toggleShapeFilled,
                  icon: Icon(
                    state.isFilled ? Icons.square : Icons.check_box_outline_blank,
                    size: 16,
                    color: StudioTheme.accent,
                  ),
                ),
              const Divider(height: 10, indent: 8, endIndent: 8),
              GestureDetector(
                onTap: onOpenColorPicker,
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: state.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: StudioTheme.border, width: 2),
                  ),
                ),
              ),
              Expanded(
                child: RotatedBox(
                  quarterTurns: 3,
                  child: Slider(
                    value: state.width.clamp(
                      PageConstants.minStrokeWidth,
                      PageConstants.maxStrokeWidth,
                    ),
                    min: PageConstants.minStrokeWidth,
                    max: PageConstants.maxStrokeWidth,
                    onChanged: controller.setStrokeWidth,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '${state.width.round()}',
                  style: const TextStyle(fontSize: 10, color: StudioTheme.textSecondary),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
