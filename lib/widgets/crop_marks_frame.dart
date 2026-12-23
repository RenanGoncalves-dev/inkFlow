import 'package:flutter/material.dart';

import '../theme/studio_theme.dart';

class CropMarksFrame extends StatelessWidget {
  const CropMarksFrame({
    super.key,
    required this.child,
    this.markLength = 10,
    this.markOffset = 4,
    this.color = StudioTheme.borderStrong,
  });

  final Widget child;
  final double markLength;
  final double markOffset;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final pad = markLength + markOffset;
    return CustomPaint(
      painter: _CropMarksPainter(
        markLength: markLength,
        markOffset: markOffset,
        color: color,
      ),
      child: Padding(
        padding: EdgeInsets.all(pad),
        child: child,
      ),
    );
  }
}

class _CropMarksPainter extends CustomPainter {
  const _CropMarksPainter({
    required this.markLength,
    required this.markOffset,
    required this.color,
  });

  final double markLength;
  final double markOffset;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final pad = markLength + markOffset;
    final left = pad;
    final top = pad;
    final right = size.width - pad;
    final bottom = size.height - pad;
    if (right <= left || bottom <= top) return;

    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    // Top-left
    canvas.drawLine(Offset(left - markOffset - markLength, top), Offset(left - markOffset, top), paint);
    canvas.drawLine(Offset(left, top - markOffset - markLength), Offset(left, top - markOffset), paint);

    // Top-right
    canvas.drawLine(Offset(right + markOffset, top), Offset(right + markOffset + markLength, top), paint);
    canvas.drawLine(Offset(right, top - markOffset - markLength), Offset(right, top - markOffset), paint);

    // Bottom-left
    canvas.drawLine(Offset(left - markOffset - markLength, bottom), Offset(left - markOffset, bottom), paint);
    canvas.drawLine(Offset(left, bottom + markOffset), Offset(left, bottom + markOffset + markLength), paint);

    // Bottom-right
    canvas.drawLine(Offset(right + markOffset, bottom), Offset(right + markOffset + markLength, bottom), paint);
    canvas.drawLine(Offset(right, bottom + markOffset), Offset(right, bottom + markOffset + markLength), paint);
  }

  @override
  bool shouldRepaint(covariant _CropMarksPainter old) =>
      old.markLength != markLength ||
      old.markOffset != markOffset ||
      old.color != color;
}
