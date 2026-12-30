import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// Un [CustomPaint] per disegni pesanti che cambiano di rado.
///
/// Nel browser ogni fotogramma ridisegna tutto, anche ciò che è fermo: qui
/// il disegno, quando smette di cambiare, diventa un'immagine. Altrove è un
/// [CustomPaint] normale, perché Flutter evita già quel lavoro.
class StillPaint extends StatelessWidget {
  const StillPaint({required this.painter, this.repaint, super.key});

  final CustomPainter painter;

  /// Lo stesso passato al painter, se ne ha uno.
  final Listenable? repaint;

  @override
  Widget build(BuildContext context) => kIsWeb
      ? LayoutBuilder(
          builder: (context, box) => _Still(
            painter,
            repaint,
            box.biggest,
            MediaQuery.devicePixelRatioOf(context),
          ),
        )
      : CustomPaint(painter: painter);
}

class _Still extends StatefulWidget {
  const _Still(this.painter, this.repaint, this.size, this.ratio);

  final CustomPainter painter;
  final Listenable? repaint;
  final Size size;
  final double ratio;

  @override
  State<_Still> createState() => _StillState();
}

class _StillState extends State<_Still> {
  Timer? _timer;
  ui.Image? _image;

  @override
  void initState() {
    super.initState();
    widget.repaint?.addListener(_changed);
    _wait();
  }

  @override
  void didUpdateWidget(_Still old) {
    super.didUpdateWidget(old);
    if (old.repaint != widget.repaint) {
      old.repaint?.removeListener(_changed);
      widget.repaint?.addListener(_changed);
    }
    if (old.size != widget.size || old.ratio != widget.ratio || widget.painter.shouldRepaint(old.painter)) _wait();
  }

  @override
  void dispose() {
    widget.repaint?.removeListener(_changed);
    _timer?.cancel();
    _image?.dispose();
    super.dispose();
  }

  void _changed() => setState(_wait);

  /// Torna al disegno vivo finché non passa un momento senza cambi.
  void _wait() {
    _image?.dispose();
    _image = null;
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 140), _capture);
  }

  void _capture() {
    final size = widget.size;
    if (!mounted || size.isEmpty || !size.isFinite) return;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(widget.ratio);
    widget.painter.paint(canvas, size);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(
      (size.width * widget.ratio).ceil(),
      (size.height * widget.ratio).ceil(),
    );
    picture.dispose();
    setState(() => _image = image);
  }

  @override
  Widget build(BuildContext context) => _image == null
      ? CustomPaint(painter: widget.painter, size: widget.size)
      : RawImage(image: _image, scale: widget.ratio, alignment: Alignment.topLeft, fit: BoxFit.none);
}
