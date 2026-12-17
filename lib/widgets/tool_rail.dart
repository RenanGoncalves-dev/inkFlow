import 'package:flutter/material.dart';

import '../models/comic_models.dart';
import '../state/studio_controller.dart';
import '../theme/studio_theme.dart';

class ToolRail extends StatelessWidget {
  const ToolRail({
    super.key,
    required this.controller,
    required this.onOpenColorPicker,
  });

  final StudioController controller;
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
    final shapeActive = _isShapeOrPoly(controller.selectedBrush);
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
                color: controller.selectedBrush == type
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
                        color: controller.selectedBrush == type ? StudioTheme.accent : null,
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
              tooltip: controller.isShapeFilled ? 'Preenchido' : 'Contorno',
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(minHeight: 32, minWidth: 40),
              onPressed: controller.toggleShapeFilled,
              icon: Icon(
                controller.isShapeFilled ? Icons.square : Icons.check_box_outline_blank,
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
                color: controller.selectedColor,
                shape: BoxShape.circle,
                border: Border.all(color: StudioTheme.border, width: 2),
              ),
            ),
          ),
          Expanded(
            child: RotatedBox(
              quarterTurns: 3,
              child: Slider(
                value: controller.strokeWidth,
                min: 1,
                max: 48,
                onChanged: controller.setStrokeWidth,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              '${controller.strokeWidth.round()}',
              style: const TextStyle(fontSize: 10, color: StudioTheme.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
