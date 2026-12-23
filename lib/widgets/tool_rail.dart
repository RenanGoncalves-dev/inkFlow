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
          width: 52,
          decoration: const BoxDecoration(
            color: StudioTheme.panel,
            border: Border(right: BorderSide(color: StudioTheme.border)),
          ),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 4),
                      for (final (type, icon, tip) in _tools)
                        _toolButton(
                          icon: icon,
                          tooltip: tip,
                          active: state.brush == type,
                          onPressed: () => controller.selectBrush(type),
                        ),
                      PopupMenuButton<BrushType>(
                        tooltip: 'Formas e Polilinha',
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 44, minHeight: 38),
                        onSelected: controller.selectBrush,
                        icon: Container(
                          width: 44,
                          height: 38,
                          decoration: BoxDecoration(
                            color: shapeActive
                                ? StudioTheme.surfaceElevated
                                : Colors.transparent,
                            border: Border(
                              left: BorderSide(
                                color: shapeActive
                                    ? StudioTheme.accent
                                    : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                          child: Icon(
                            Icons.category_outlined,
                            size: 18,
                            color: shapeActive
                                ? StudioTheme.accent
                                : StudioTheme.textSecondary,
                          ),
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
                                    color: state.brush == type
                                        ? StudioTheme.accent
                                        : StudioTheme.textSecondary,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(label, style: const TextStyle(fontSize: 12)),
                                ],
                              ),
                            ),
                        ],
                      ),
                      if (shapeActive)
                        _toolButton(
                          icon: state.isFilled
                              ? Icons.square
                              : Icons.check_box_outline_blank,
                          tooltip: state.isFilled ? 'Preenchido' : 'Contorno',
                          active: true,
                          onPressed: controller.toggleShapeFilled,
                        ),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              const SizedBox(height: 8),
              Tooltip(
                message: 'Cor do pincel',
                child: InkWell(
                  onTap: onOpenColorPicker,
                  borderRadius: BorderRadius.zero,
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: state.color,
                      border: Border.all(color: StudioTheme.borderStrong, width: 1.5),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                height: 110,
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
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  '${state.width.round()}px',
                  style: const TextStyle(
                    fontSize: 10,
                    color: StudioTheme.textSecondary,
                    fontFeatures: StudioTheme.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _toolButton({
    required IconData icon,
    required String tooltip,
    required bool active,
    required VoidCallback onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.zero,
        child: Container(
          width: 44,
          height: 38,
          decoration: BoxDecoration(
            color: active ? StudioTheme.surfaceElevated : Colors.transparent,
            border: Border(
              left: BorderSide(
                color: active ? StudioTheme.accent : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          alignment: Alignment.center,
          child: Icon(
            icon,
            size: 18,
            color: active ? StudioTheme.accent : StudioTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}
