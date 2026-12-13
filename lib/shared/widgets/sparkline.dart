import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/geo/speed_series.dart';

/// Piccolo grafico dell'andamento della velocità durante la corsa
/// (ultimi [window] di tempo in movimento).
class SpeedSparkline extends StatelessWidget {
  const SpeedSparkline({
    required this.series,
    required this.revision,
    required this.color,
    this.window = const Duration(minutes: 10),
    super.key,
  });

  final List<SpeedSample> series;
  final int revision;
  final Color color;
  final Duration window;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _SparkPainter(series, revision, color, window.inMilliseconds),
        size: Size.infinite,
      );
}

class _SparkPainter extends CustomPainter {
  _SparkPainter(this.series, this.revision, this.color, this.windowMs);

  final List<SpeedSample> series;
  final int revision;
  final Color color;
  final int windowMs;

  @override
  void paint(Canvas canvas, Size size) {
    // Linea di base.
    canvas.drawLine(
      Offset(0, size.height - 0.5),
      Offset(size.width, size.height - 0.5),
      Paint()
        ..color = color.withValues(alpha: 0.25)
        ..strokeWidth = 1,
    );
    if (series.length < 2) return;
    final endMs = series.last.movingMs;
    final startMs = math.max(series.first.movingMs, endMs - windowMs);
    final visible = series.where((s) => s.movingMs >= startMs).toList();
    if (visible.length < 2) return;

    var lo = double.infinity, hi = -double.infinity;
    for (final s in visible) {
      lo = math.min(lo, s.speed);
      hi = math.max(hi, s.speed);
    }
    // Almeno 1 m/s di escursione: niente zoom sul rumore.
    final mid = (lo + hi) / 2;
    if (hi - lo < 1) {
      lo = mid - 0.5;
      hi = mid + 0.5;
    }
    final spanMs = math.max(1, endMs - startMs);
    Offset pt(SpeedSample s) => Offset(
          (s.movingMs - startMs) / spanMs * size.width,
          size.height - 2 - (s.speed - lo) / (hi - lo) * (size.height - 4),
        );

    final line = Path()..moveTo(pt(visible.first).dx, pt(visible.first).dy);
    for (final s in visible.skip(1)) {
      final o = pt(s);
      line.lineTo(o.dx, o.dy);
    }
    final fill = Path.from(line)
      ..lineTo(pt(visible.last).dx, size.height)
      ..lineTo(pt(visible.first).dx, size.height)
      ..close();
    canvas
      ..drawPath(fill, Paint()..color = color.withValues(alpha: 0.12))
      ..drawPath(
        line,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..strokeJoin = StrokeJoin.round
          ..color = color,
      );
  }

  @override
  bool shouldRepaint(_SparkPainter old) =>
      old.revision != revision || old.color != color || old.windowMs != windowMs;
}
