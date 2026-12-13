import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../route_geometry.dart';

/// Solo la linea del percorso su nero, senza mappa (modalità "a colpo
/// d'occhio"). Proiezione di Mercatore, adattata al riquadro.
class RouteView extends StatelessWidget {
  const RouteView({
    required this.routes,
    this.position,
    this.revision = 0,
    this.color = OrmaColors.white,
    this.strokeWidth = 5,
    super.key,
  });

  final List<RouteLine> routes;
  final LatLng? position;
  final int revision;
  final Color color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: RoutePainter(
          routes: routes,
          position: position,
          revision: revision,
          color: color,
          strokeWidth: strokeWidth,
        ),
        size: Size.infinite,
      );
}

class RoutePainter extends CustomPainter {
  RoutePainter({
    required this.routes,
    required this.revision,
    required this.color,
    required this.strokeWidth,
    this.position,
  });

  final List<RouteLine> routes;
  final LatLng? position;
  final int revision;
  final Color color;
  final double strokeWidth;

  static Offset _project(LatLng p) {
    final lat = p.latitude.clamp(-85.0, 85.0) * math.pi / 180;
    return Offset(p.longitude * math.pi / 180, -math.log(math.tan(math.pi / 4 + lat / 2)));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final all = [
      ...routes.expand((r) => r.allPoints),
      ?position,
    ].map(_project).toList();
    if (all.isEmpty) return;

    var minX = double.infinity, minY = double.infinity;
    var maxX = -double.infinity, maxY = -double.infinity;
    for (final o in all) {
      minX = math.min(minX, o.dx);
      maxX = math.max(maxX, o.dx);
      minY = math.min(minY, o.dy);
      maxY = math.max(maxY, o.dy);
    }
    final pad = strokeWidth * 3;
    final box = Rect.fromLTRB(pad, pad, size.width - pad, size.height - pad);
    // Almeno ~200 m di estensione, così all'inizio la linea non "esplode".
    const minSpan = 200 / 6371000;
    final spanX = math.max(maxX - minX, minSpan);
    final spanY = math.max(maxY - minY, minSpan);
    final scale = math.min(box.width / spanX, box.height / spanY);
    final cx = (minX + maxX) / 2, cy = (minY + maxY) / 2;
    Offset toScreen(LatLng p) {
      final o = _project(p);
      return box.center + Offset((o.dx - cx) * scale, (o.dy - cy) * scale);
    }

    for (final route in routes) {
      final dashed = route.style == RouteStyle.whiteDashed || route.style == RouteStyle.greyDashed;
      final grey = route.style == RouteStyle.grey || route.style == RouteStyle.greyDashed;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = grey ? OrmaColors.greyMid : color;
      for (final seg in route.segments) {
        if (seg.isEmpty) continue;
        final path = Path()..moveTo(toScreen(seg.first).dx, toScreen(seg.first).dy);
        for (final p in seg.skip(1)) {
          final o = toScreen(p);
          path.lineTo(o.dx, o.dy);
        }
        canvas.drawPath(dashed ? _dash(path, 14, 10) : path, paint);
      }
      // Partenza: cerchio vuoto.
      final first = route.segments.firstOrNull?.firstOrNull;
      if (first != null) {
        canvas.drawCircle(
          toScreen(first),
          strokeWidth * 1.3,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = strokeWidth * 0.6
            ..color = paint.color,
        );
      }
    }
    final pos = position;
    if (pos != null) {
      canvas.drawCircle(toScreen(pos), strokeWidth * 1.8, Paint()..color = color);
    }
  }

  static Path _dash(Path source, double on, double off) {
    final out = Path();
    for (final ui.PathMetric m in source.computeMetrics()) {
      var d = 0.0;
      while (d < m.length) {
        out.addPath(m.extractPath(d, math.min(d + on, m.length)), Offset.zero);
        d += on + off;
      }
    }
    return out;
  }

  @override
  bool shouldRepaint(RoutePainter old) =>
      old.revision != revision ||
      old.position != position ||
      old.color != color ||
      !identical(old.routes, routes);
}
