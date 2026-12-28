import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../l10n/gen/app_localizations.dart';
import 'explorer_state.dart';
import 'track_data.dart';

/// Un grafico per grandezza, uno sotto l'altro e con lo stesso asse
/// orizzontale. Il mouse legge i valori, trascinando si sceglie un tratto.
class TrackCharts extends StatefulWidget {
  const TrackCharts({required this.data, required this.focus, required this.axis, super.key});

  final TrackData data;
  final ExplorerFocus focus;
  final TrackAxis axis;

  /// Spazio a sinistra per i valori dell'asse verticale.
  static const gutter = 48.0;
  static const right = 16.0;
  static const axisHeight = 20.0;

  @override
  State<TrackCharts> createState() => _TrackChartsState();
}

class _TrackChartsState extends State<TrackCharts> {
  int? _dragFrom;

  TrackData get _data => widget.data;

  int _indexAt(double dx, double width) {
    final plot = width - TrackCharts.gutter - TrackCharts.right;
    final x0 = _data.x(widget.axis, 0);
    final x1 = _data.x(widget.axis, _data.length - 1);
    final t = ((dx - TrackCharts.gutter) / plot).clamp(0.0, 1.0);
    return _data.indexAt(widget.axis, x0 + t * (x1 - x0));
  }

  void _drag(int to) {
    final from = _dragFrom;
    if (from == null) return;
    widget.focus.hover.value = to;
    // Un tremolio della mano non è una selezione.
    widget.focus.section.value = (to - from).abs() < 3 ? null : (math.min(from, to), math.max(from, to));
  }

  @override
  Widget build(BuildContext context) {
    final metrics = _data.metrics;
    final focus = widget.focus;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return MouseRegion(
          cursor: SystemMouseCursors.precise,
          onHover: (e) => focus.hover.value = _indexAt(e.localPosition.dx, w),
          onExit: (_) => focus.hover.value = null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTap: () => focus.section.value = null,
            onHorizontalDragStart: (d) => _dragFrom = _indexAt(d.localPosition.dx, w),
            onHorizontalDragUpdate: (d) => _drag(_indexAt(d.localPosition.dx, w)),
            onHorizontalDragEnd: (_) => _dragFrom = null,
            onHorizontalDragCancel: () => _dragFrom = null,
            child: Column(
              children: [
                for (final m in metrics)
                  Expanded(child: _Chart(data: _data, metric: m, axis: widget.axis, focus: focus)),
                SizedBox(
                  height: TrackCharts.axisHeight,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _AxisPainter(_data, widget.axis, Localizations.localeOf(context).toLanguageTag()),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Chart extends StatelessWidget {
  const _Chart({required this.data, required this.metric, required this.axis, required this.focus});

  final TrackData data;
  final TrackMetric metric;
  final TrackAxis axis;
  final ExplorerFocus focus;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: CustomPaint(painter: _LinePainter(data, metric, axis))),
        CustomPaint(painter: _FocusPainter(data, metric, axis, focus)),
        Positioned(
          left: TrackCharts.gutter + 2,
          top: 2,
          child: ValueListenableBuilder<int?>(
            valueListenable: focus.hover,
            builder: (_, i, _) => Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(metric.label(l), style: OrmaText.label.copyWith(fontSize: 12, color: OrmaColors.grey)),
                if (i != null) ...[
                  const SizedBox(width: 8),
                  Text(metric.format(data.value(metric, i)), style: OrmaText.numberSmall.copyWith(fontSize: 18)),
                  const SizedBox(width: 4),
                  Text(
                    metric.unit(l),
                    style: OrmaText.label.copyWith(fontSize: 11, letterSpacing: 0.5, color: OrmaColors.grey),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Dal valore al pixel, uguale per la linea e per ciò che le sta sopra.
class _Scale {
  _Scale(this.data, this.metric, this.axis, this.size) {
    // Ritmo: partenza e semafori, lentissimi, schiaccerebbero tutto il resto.
    final (lo, hi) = data.range(metric, tail: switch (metric) {
      TrackMetric.pace || TrackMetric.stepLength => 0.03,
      TrackMetric.altitude => 0,
      _ => 0.01,
    });
    // Escursione minima: un andamento quasi piatto deve sembrare piatto.
    final span = math.max(hi - lo, switch (metric) {
      TrackMetric.pace => 0.8,
      TrackMetric.altitude || TrackMetric.stepLength => 20.0,
      _ => 30.0,
    });
    final mid = (lo + hi) / 2;
    bottom = mid - span * 0.6;
    top = mid + span * 0.6;
    x0 = data.x(axis, 0);
    x1 = math.max(x0 + 1, data.x(axis, data.length - 1));
  }

  final TrackData data;
  final TrackMetric metric;
  final TrackAxis axis;
  final Size size;
  late final double bottom, top, x0, x1;

  /// Riga del titolo: la linea resta sotto.
  static const header = 22.0;

  double get width => size.width - TrackCharts.gutter - TrackCharts.right;
  double px(double x) => TrackCharts.gutter + (x - x0) / (x1 - x0) * width;
  double pxAt(int i) => px(data.x(axis, i));
  double py(double v) =>
      (size.height - 3 - (v - bottom) / (top - bottom) * (size.height - 3 - header)).clamp(header, size.height - 3);

  /// Valori "tondi" da scrivere a sinistra.
  List<double> get ticks {
    if (metric == TrackMetric.pace) {
      // Passi tondi di ritmo (m:ss), non di velocità.
      final fast = 1000 / math.max(top, 0.6), slow = 1000 / math.max(bottom, 0.6);
      final step = [5, 10, 15, 30, 60, 120, 300].firstWhere((s) => (slow - fast) / s <= 5, orElse: () => 600);
      return [for (var p = (fast / step).ceil() * step; p <= slow; p += step) 1000 / p];
    }
    final step = [5, 10, 20, 25, 50, 100, 200, 500].firstWhere((s) => (top - bottom) / s <= 4, orElse: () => 1000);
    return [for (var v = (bottom / step).ceil() * step; v <= top; v += step) v.toDouble()];
  }
}

/// Tacche tonde dell'asse orizzontale: km o minuti.
List<(double, String)> _xTicks(TrackData data, TrackAxis axis, [String? locale]) {
  final x0 = data.x(axis, 0), x1 = data.x(axis, data.length - 1);
  final unit = axis == TrackAxis.distance ? 1000.0 : 60000.0;
  final span = (x1 - x0) / unit;
  final step = [0.5, 1, 2, 5, 10, 20, 30, 60].firstWhere((s) => span / s <= 12, orElse: () => 120).toDouble();
  final format = NumberFormat('0.#', locale);
  return [
    for (var v = (x0 / unit / step).ceil() * step; v <= x1 / unit; v += step)
      (v * unit, '${format.format(v)}${axis == TrackAxis.time ? "'" : ''}'),
  ];
}

const _axisStyle = TextStyle(
  fontFamily: OrmaText.family,
  fontWeight: FontWeight.w600,
  fontSize: 11,
  color: OrmaColors.grey,
  fontFeatures: [FontFeature.tabularFigures()],
);

TextPainter _text(String s) =>
    TextPainter(text: TextSpan(text: s, style: _axisStyle), textDirection: TextDirection.ltr)..layout();

class _AxisPainter extends CustomPainter {
  _AxisPainter(this.data, this.axis, this.locale);
  final TrackData data;
  final TrackAxis axis;
  final String locale;

  @override
  void paint(Canvas canvas, Size size) {
    final s = _Scale(data, TrackMetric.pace, axis, size);
    for (final (x, label) in _xTicks(data, axis, locale)) {
      final t = _text(label);
      t.paint(canvas, Offset(s.px(x) - t.width / 2, 4));
    }
  }

  @override
  bool shouldRepaint(_AxisPainter old) => old.data != data || old.axis != axis || old.locale != locale;
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.data, this.metric, this.axis);
  final TrackData data;
  final TrackMetric metric;
  final TrackAxis axis;

  @override
  void paint(Canvas canvas, Size size) {
    final s = _Scale(data, metric, axis, size);
    final grid = Paint()
      ..color = const Color(0xFF242424)
      ..strokeWidth = 1;
    for (final (x, _) in _xTicks(data, axis)) {
      canvas.drawLine(Offset(s.px(x), _Scale.header), Offset(s.px(x), size.height), grid);
    }
    var lastY = double.infinity;
    for (final v in s.ticks) {
      final y = s.py(v);
      canvas.drawLine(Offset(TrackCharts.gutter, y), Offset(size.width - TrackCharts.right, y), grid);
      if ((lastY - y).abs() < 13) continue;
      lastY = y;
      final t = _text(metric.format(v));
      t.paint(canvas, Offset(TrackCharts.gutter - 6 - t.width, y - t.height / 2));
    }

    // Una media per pixel: con migliaia di punti la linea resta leggibile.
    final bucket = math.max(1, (data.length / math.max(1, s.width)).ceil());
    final runs = <List<Offset>>[[]];
    for (var i = 0; i < data.length; i += bucket) {
      var sum = 0.0, xs = 0.0, n = 0;
      for (var j = i; j < math.min(i + bucket, data.length); j++) {
        final v = data.value(metric, j);
        if (v == null) continue;
        sum += v;
        xs += data.x(axis, j);
        n++;
      }
      if (n == 0) {
        if (runs.last.isNotEmpty) runs.add([]);
      } else {
        runs.last.add(Offset(s.px(xs / n), s.py(sum / n)));
      }
    }
    final line = Paint()
      ..color = OrmaColors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()..color = const Color(0xFF1C1C1C);
    for (final r in runs.where((r) => r.length > 1)) {
      final path = Path()..addPolygon(r, false);
      canvas
        ..drawPath(
          Path.from(path)
            ..lineTo(r.last.dx, size.height)
            ..lineTo(r.first.dx, size.height)
            ..close(),
          fill,
        )
        ..drawPath(path, line);
    }
    canvas.drawLine(
      Offset(TrackCharts.gutter, size.height - 0.5),
      Offset(size.width - TrackCharts.right, size.height - 0.5),
      Paint()..color = OrmaColors.greyDark,
    );
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.data != data || old.metric != metric || old.axis != axis;
}

/// Mirino e tratto selezionato, ridisegnati da soli a ogni movimento.
class _FocusPainter extends CustomPainter {
  _FocusPainter(this.data, this.metric, this.axis, this.focus)
      : super(repaint: Listenable.merge([focus.hover, focus.section, focus.peek]));
  final TrackData data;
  final TrackMetric metric;
  final TrackAxis axis;
  final ExplorerFocus focus;

  @override
  void paint(Canvas canvas, Size size) {
    final s = _Scale(data, metric, axis, size);
    if (focus.section.value ?? focus.peek.value case final r?) {
      final a = s.pxAt(r.$1), b = s.pxAt(r.$2);
      canvas.drawRect(
        Rect.fromLTRB(a, _Scale.header, b, size.height),
        Paint()..color = OrmaColors.white.withValues(alpha: 0.16),
      );
      final edge = Paint()..color = OrmaColors.white;
      for (final x in [a, b]) {
        canvas.drawLine(Offset(x, _Scale.header), Offset(x, size.height), edge);
      }
    }
    if (focus.hover.value case final i?) {
      final x = s.pxAt(i);
      canvas.drawLine(Offset(x, _Scale.header), Offset(x, size.height), Paint()..color = OrmaColors.grey);
      if (data.value(metric, i) case final v?) {
        canvas
          ..drawCircle(Offset(x, s.py(v)), 5, Paint()..color = OrmaColors.black)
          ..drawCircle(Offset(x, s.py(v)), 3.5, Paint()..color = OrmaColors.white);
      }
    }
  }

  @override
  bool shouldRepaint(_FocusPainter old) => old.data != data || old.metric != metric || old.axis != axis;
}
