import 'package:flutter/material.dart';

import '../theme/studio_theme.dart';

Future<Color?> showRgbColorPicker(
  BuildContext context, {
  required Color initialColor,
  required List<Color> recentColors,
}) {
  return showDialog<Color>(
    context: context,
    builder: (_) => _RgbColorPickerDialog(
      initialColor: initialColor,
      recentColors: recentColors,
    ),
  );
}

class _RgbColorPickerDialog extends StatefulWidget {
  const _RgbColorPickerDialog({
    required this.initialColor,
    required this.recentColors,
  });

  final Color initialColor;
  final List<Color> recentColors;

  @override
  State<_RgbColorPickerDialog> createState() => _RgbColorPickerDialogState();
}

class _RgbColorPickerDialogState extends State<_RgbColorPickerDialog> {
  late int _r;
  late int _g;
  late int _b;
  late final TextEditingController _hexController;

  @override
  void initState() {
    super.initState();
    _r = (widget.initialColor.r * 255).round();
    _g = (widget.initialColor.g * 255).round();
    _b = (widget.initialColor.b * 255).round();
    _hexController = TextEditingController(text: _toHex());
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  Color get _currentColor => Color.fromARGB(255, _r, _g, _b);

  String _toHex() {
    String h(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();
    return '${h(_r)}${h(_g)}${h(_b)}';
  }

  void _syncHex() {
    _hexController.text = _toHex();
  }

  void _applyHex(String raw) {
    final cleaned = raw.replaceAll('#', '').trim();
    if (cleaned.length != 6) return;
    final parsed = int.tryParse(cleaned, radix: 16);
    if (parsed == null) return;
    setState(() {
      _r = (parsed >> 16) & 0xFF;
      _g = (parsed >> 8) & 0xFF;
      _b = parsed & 0xFF;
    });
  }

  void _setFromColor(Color color) {
    setState(() {
      _r = (color.r * 255).round();
      _g = (color.g * 255).round();
      _b = (color.b * 255).round();
      _syncHex();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: StudioTheme.panel,
      elevation: 0,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.zero,
        side: BorderSide(color: StudioTheme.borderStrong),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 320),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: _currentColor,
                      border: Border.all(color: StudioTheme.borderStrong),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _hexController,
                      onChanged: _applyHex,
                      maxLength: 6,
                      style: const TextStyle(
                        fontSize: 13,
                        letterSpacing: 1,
                        fontFeatures: StudioTheme.tabularFigures,
                      ),
                      decoration: const InputDecoration(
                        prefixText: '# ',
                        counterText: '',
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: StudioTheme.borderStrong),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.zero,
                          borderSide: BorderSide(color: StudioTheme.accent),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _rgbSlider('R', _r, const Color(0xFFE53935), (v) {
                setState(() {
                  _r = v;
                  _syncHex();
                });
              }),
              _rgbSlider('G', _g, const Color(0xFF43A047), (v) {
                setState(() {
                  _g = v;
                  _syncHex();
                });
              }),
              _rgbSlider('B', _b, StudioTheme.accent, (v) {
                setState(() {
                  _b = v;
                  _syncHex();
                });
              }),
              const SizedBox(height: 8),
              const Text('Recentes', style: TextStyle(fontSize: 11, color: StudioTheme.textSecondary)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final c in widget.recentColors)
                    InkWell(
                      onTap: () => _setFromColor(c),
                      borderRadius: BorderRadius.zero,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: c,
                          border: Border.all(color: StudioTheme.borderStrong),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancelar'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: StudioTheme.accent,
                      foregroundColor: StudioTheme.onAccent,
                      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
                    ),
                    onPressed: () => Navigator.pop(context, _currentColor),
                    child: const Text('Aplicar'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rgbSlider(
    String label,
    int value,
    Color activeColor,
    ValueChanged<int> onChanged,
  ) {
    return Row(
      children: [
        SizedBox(width: 16, child: Text(label, style: const TextStyle(fontSize: 12))),
        Expanded(
          child: Slider(
            value: value.toDouble(),
            min: 0,
            max: 255,
            activeColor: activeColor,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
        SizedBox(
          width: 30,
          child: Text(
            '$value',
            textAlign: TextAlign.right,
            style: const TextStyle(
              fontSize: 11,
              color: StudioTheme.textSecondary,
              fontFeatures: StudioTheme.tabularFigures,
            ),
          ),
        ),
      ],
    );
  }
}
