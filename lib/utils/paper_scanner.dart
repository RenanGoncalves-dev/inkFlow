import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../theme/studio_theme.dart';

Future<ui.Image?> showPaperScannerDialog(BuildContext context) async {
  return showDialog<ui.Image>(
    context: context,
    builder: (_) => const _PaperScannerDialog(),
  );
}

class _PaperScannerDialog extends StatefulWidget {
  const _PaperScannerDialog();

  @override
  State<_PaperScannerDialog> createState() => _PaperScannerDialogState();
}

class _PaperScannerDialogState extends State<_PaperScannerDialog> {
  final _picker = ImagePicker();
  Uint8List? _sourceBytes;
  ui.Image? _previewImage;
  double _threshold = 160;
  bool _processing = false;
  bool _returnedPreview = false;

  bool get _supportsCamera => Platform.isAndroid || Platform.isIOS;

  @override
  void dispose() {
    if (!_returnedPreview) {
      _previewImage?.dispose();
    }
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    setState(() => _sourceBytes = bytes);
    await _reprocess();
  }

  Future<void> _reprocess() async {
    final bytes = _sourceBytes;
    if (bytes == null) return;
    setState(() => _processing = true);

    final threshold = _threshold.round();
    final processed = await Isolate.run(() => _processPaperBytes(bytes, threshold));
    if (processed == null || !mounted) {
      if (mounted) setState(() => _processing = false);
      return;
    }

    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(
      processed.rgba,
      processed.width,
      processed.height,
      ui.PixelFormat.rgba8888,
      completer.complete,
    );
    final uiImage = await completer.future;
    if (!mounted) {
      uiImage.dispose();
      return;
    }
    final previous = _previewImage;
    setState(() {
      _previewImage = uiImage;
      _processing = false;
    });
    if (previous != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => previous.dispose());
    }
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
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Scanner de Papel',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (_supportsCamera) ...[
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _pickImage(ImageSource.camera),
                        icon: const Icon(Icons.camera_alt_outlined, size: 16),
                        label: const Text('Câmera'),
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _pickImage(ImageSource.gallery),
                      icon: const Icon(Icons.photo_library_outlined, size: 16),
                      label: const Text('Galeria / Arquivo'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: StudioTheme.border),
                  ),
                  alignment: Alignment.center,
                  child: _processing
                      ? const CircularProgressIndicator(strokeWidth: 2)
                      : _previewImage != null
                          ? RawImage(image: _previewImage, fit: BoxFit.contain)
                          : const Text(
                              'Selecione uma foto do papel',
                              style: TextStyle(color: Colors.black54, fontSize: 12),
                            ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Limiar', style: TextStyle(fontSize: 12)),
                  Expanded(
                    child: Slider(
                      value: _threshold,
                      min: 40,
                      max: 240,
                      onChanged: (v) => setState(() => _threshold = v),
                      onChangeEnd: (_) => _reprocess(),
                    ),
                  ),
                  Text(
                    '${_threshold.round()}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontFeatures: StudioTheme.tabularFigures,
                    ),
                  ),
                ],
              ),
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
                    onPressed: _previewImage == null
                        ? null
                        : () {
                            _returnedPreview = true;
                            Navigator.pop(context, _previewImage);
                          },
                    child: const Text('Adicionar Camada'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannedPixels {
  const _ScannedPixels(this.rgba, this.width, this.height);
  final Uint8List rgba;
  final int width;
  final int height;
}

_ScannedPixels? _processPaperBytes(Uint8List bytes, int threshold) {
  final decoded = img.decodeImage(bytes);
  if (decoded == null) return null;

  final resized = decoded.width > 1200
      ? img.copyResize(decoded, width: 1200)
      : decoded;

  final w = resized.width;
  final h = resized.height;
  final out = Uint8List(w * h * 4);

  for (int y = 0; y < h; y++) {
    for (int x = 0; x < w; x++) {
      final p = resized.getPixel(x, y);
      final lum = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).round();
      final idx = (y * w + x) * 4;
      if (lum > threshold) {
        out[idx] = 0;
        out[idx + 1] = 0;
        out[idx + 2] = 0;
        out[idx + 3] = 0;
      } else {
        out[idx] = 0;
        out[idx + 1] = 0;
        out[idx + 2] = 0;
        out[idx + 3] = 255;
      }
    }
  }
  return _ScannedPixels(out, w, h);
}
