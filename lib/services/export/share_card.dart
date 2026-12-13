import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/track_point.dart';

/// Testi già formattati (lingua e unità) per l'immagine.
@immutable
class ShareCardTexts {
  const ShareCardTexts({
    required this.date,
    required this.distance,
    required this.distanceUnit,
    required this.stats,
  });

  /// Es. "SAB 13 DIC 2026 · 07:42".
  final String date;
  final String distance;
  final String distanceUnit;

  /// Coppie (etichetta, valore) in basso: tempo, ritmo, dislivello…
  final List<(String, String)> stats;
}

/// Immagine in bianco e nero di una corsa, da condividere.
abstract final class ShareCard {
  static const width = 1080.0;
  static const height = 1350.0;

  static Future<Uint8List> render(List<TrackPoint> points, ShareCardTexts t) async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, const Rect.fromLTWH(0, 0, width, height));
    paint(canvas, points, t);
    final image = await recorder.endRecording().toImage(width.toInt(), height.toInt());
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return bytes!.buffer.asUint8List();
  }

  static void paint(Canvas canvas, List<TrackPoint> points, ShareCardTexts t) {
    canvas.drawRect(const Rect.fromLTWH(0, 0, width, height), Paint()..color = OrmaColors.black);
    const pad = 84.0;

    _text(canvas, 'ORMA', const Offset(pad, pad), OrmaText.title.copyWith(fontSize: 44, letterSpacing: 8));
    _text(
      canvas,
      t.date,
      const Offset(pad, pad + 64),
      OrmaText.label.copyWith(fontSize: 30, color: OrmaColors.grey, letterSpacing: 2),
    );

    // Traccia: tra l'intestazione e i numeri.
    const routeBox = Rect.fromLTRB(pad, 250, width - pad, 860);
    _route(canvas, points, routeBox);

    // Distanza enorme.
    final big = _layout(t.distance, OrmaText.hero(230).copyWith(color: OrmaColors.white));
    big.paint(canvas, const Offset(pad - 8, 870));
    _text(
      canvas,
      t.distanceUnit,
      Offset(pad + big.width + 12, 870 + big.height - 84),
      OrmaText.label.copyWith(fontSize: 54, color: OrmaColors.grey),
    );

    // Statistiche in colonne.
    final n = t.stats.length;
    if (n > 0) {
      final colW = (width - 2 * pad) / n;
      for (var i = 0; i < n; i++) {
        final (label, value) = t.stats[i];
        final x = pad + colW * i;
        _text(canvas, label, Offset(x, 1140), OrmaText.label.copyWith(fontSize: 26, color: OrmaColors.grey));
        _text(
          canvas,
          value,
          Offset(x, 1176),
          OrmaText.number.copyWith(fontSize: 76, color: OrmaColors.white),
          maxWidth: colW - 12,
        );
      }
    }
  }

  static void _route(Canvas canvas, List<TrackPoint> points, Rect box) {
    if (points.length < 2) return;
    // Proiezione equirettangolare con la correzione della latitudine media.
    final lat0 = points.map((p) => p.lat).reduce((a, b) => a + b) / points.length;
    final k = math.cos(lat0 * math.pi / 180);
    double px(TrackPoint p) => p.lng * k;
    double py(TrackPoint p) => -p.lat;
    var minX = double.infinity, maxX = -double.infinity, minY = double.infinity, maxY = -double.infinity;
    for (final p in points) {
      minX = math.min(minX, px(p));
      maxX = math.max(maxX, px(p));
      minY = math.min(minY, py(p));
      maxY = math.max(maxY, py(p));
    }
    final w = math.max(maxX - minX, 1e-9);
    final h = math.max(maxY - minY, 1e-9);
    final scale = math.min(box.width / w, box.height / h);
    final ox = box.left + (box.width - w * scale) / 2;
    final oy = box.top + (box.height - h * scale) / 2;
    Offset at(TrackPoint p) => Offset(ox + (px(p) - minX) * scale, oy + (py(p) - minY) * scale);

    final paint = Paint()
      ..color = OrmaColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    int? seg;
    for (final p in points) {
      final o = at(p);
      if (p.segment != seg) {
        path.moveTo(o.dx, o.dy);
        seg = p.segment;
      } else {
        path.lineTo(o.dx, o.dy);
      }
    }
    canvas.drawPath(path, paint);
    // Partenza: cerchio vuoto; arrivo: cerchio pieno.
    canvas
      ..drawCircle(at(points.first), 16, Paint()..color = OrmaColors.black)
      ..drawCircle(at(points.first), 16, paint..strokeWidth = 6)
      ..drawCircle(at(points.last), 18, Paint()..color = OrmaColors.white);
  }

  static TextPainter _layout(String text, TextStyle style, {double maxWidth = width}) => TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: maxWidth);

  static void _text(Canvas canvas, String text, Offset at, TextStyle style, {double maxWidth = width}) =>
      _layout(text, style, maxWidth: maxWidth).paint(canvas, at);
}
