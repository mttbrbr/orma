import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/still_paint.dart';
import '../compare/compare_table.dart';
import 'chart_link.dart';
import 'chart_window.dart';
import 'explorer_state.dart';
import 'palette.dart';
import 'track_data.dart';

/// Una corsa disegnata nei grafici.
typedef ChartSeries = ({TrackData data, RunMark mark});

/// Un grafico per grandezza, uno sotto l'altro e con lo stesso asse
/// orizzontale. Il mouse legge i valori, trascinando si sceglie un tratto,
/// la rotellina ingrandisce.
class TrackCharts extends StatefulWidget {
  const TrackCharts({required this.series, required this.link, required this.axis, this.byValue = false, super.key});

  final List<ChartSeries> series;
  final ChartLink link;
  final TrackAxis axis;

  /// Linea colorata secondo il valore (una corsa sola, a colori).
  final bool byValue;

  /// Spazio a sinistra per i valori dell'asse verticale.
  static const gutter = 48.0;
  static const right = 16.0;
  static const axisHeight = 20.0;

  /// Finestra più stretta: sotto non c'è altro dettaglio da vedere.
  static double minSpan(TrackAxis axis) => axis == TrackAxis.distance ? 100 : 30000;

  /// Grandezze che almeno una corsa ha.
  static List<TrackMetric> metricsOf(Iterable<TrackData> data) =>
      TrackMetric.values.where((m) => data.any((d) => d.has(m))).toList();

  @override
  State<TrackCharts> createState() => _TrackChartsState();
}

class _TrackChartsState extends State<TrackCharts> {
  /// Inizio del trascinamento: posizione sull'asse e sullo schermo.
  (double, double)? _dragFrom;

  /// Zoom del touchpad: dove sta il mouse e quanto era già allargato.
  double _padAt = 0, _padScale = 1;

  ChartLink get _link => widget.link;

  XWindow get _full => _fullWindow(widget.series, widget.axis);

  XWindow get _visible => _link.window.value ?? _full;

  double _plot(double width) => math.max(1, width - TrackCharts.gutter - TrackCharts.right);

  double _xAt(double dx, double width) {
    final (a, b) = _visible;
    return a + ((dx - TrackCharts.gutter) / _plot(width)).clamp(0.0, 1.0) * (b - a);
  }

  void _drag(double dx, double width) {
    final from = _dragFrom;
    if (from == null) return;
    final to = _xAt(dx, width);
    _link.hoverAt(widget.axis, to);
    // Un tremolio della mano non è una selezione.
    _link.selectX(widget.axis, (dx - from.$2).abs() < 4 ? null : (math.min(from.$1, to), math.max(from.$1, to)));
  }

  void _zoom(double factor, double dx, double width) {
    _link.window.value = zoomWindow(
      _link.window.value,
      full: _full,
      anchor: _xAt(dx, width),
      factor: factor,
      minSpan: TrackCharts.minSpan(widget.axis),
    );
    _link.hoverAt(widget.axis, _xAt(dx, width));
  }

  void _pan(double pixels, double dx, double width) {
    final (a, b) = _visible;
    _link.window.value = panWindow(_link.window.value, full: _full, delta: pixels / _plot(width) * (b - a));
    _link.hoverAt(widget.axis, _xAt(dx, width));
  }

  /// Rotellina o touchpad: [delta] in pixel, come in uno scorrimento.
  void _scroll(Offset delta, double dx, double width) {
    final shift = HardwareKeyboard.instance.isShiftPressed;
    if (shift || delta.dx.abs() > delta.dy.abs()) {
      _pan(delta.dx != 0 ? delta.dx : delta.dy, dx, width);
    } else if (delta.dy != 0) {
      // Uno scatto della rotellina (~53 px) ingrandisce di circa un quarto.
      _zoom(math.exp(delta.dy.clamp(-200, 200) / 240), dx, width);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final metrics = TrackCharts.metricsOf(widget.series.map((s) => s.data));
    final locale = Localizations.localeOf(context).toLanguageTag();
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        return Listener(
          // Registrato qui, lo scorrimento non muove anche l'elenco attorno.
          onPointerSignal: (e) {
            if (e is! PointerScrollEvent) return;
            GestureBinding.instance.pointerSignalResolver.register(
              e,
              (_) => _scroll(e.scrollDelta, e.localPosition.dx, w),
            );
          },
          child: MouseRegion(
            cursor: SystemMouseCursors.precise,
            onHover: (e) => _link.hoverAt(widget.axis, _xAt(e.localPosition.dx, w)),
            onExit: (_) => _link.hoverAt(widget.axis, null),
            child: RawGestureDetector(
              gestures: {
                _TrackpadRecognizer: GestureRecognizerFactoryWithHandlers<_TrackpadRecognizer>(
                  _TrackpadRecognizer.new,
                  (r) => r
                    ..onStart = (d) {
                      _padAt = d.localFocalPoint.dx;
                      _padScale = 1;
                    }
                    ..onUpdate = (d) {
                      if (d.scale != _padScale) {
                        _zoom(_padScale / d.scale, _padAt, w);
                        _padScale = d.scale;
                      } else {
                        _scroll(-d.focalPointDelta, _padAt, w);
                      }
                    },
                ),
              },
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                // Il touchpad a due dita scorre, non seleziona.
                supportedDevices: const {
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.touch,
                  PointerDeviceKind.stylus,
                  PointerDeviceKind.invertedStylus,
                  PointerDeviceKind.unknown,
                },
                dragStartBehavior: DragStartBehavior.down,
                onTap: () => _link.selectX(widget.axis, null),
                onHorizontalDragStart: (d) =>
                    _dragFrom = (_xAt(d.localPosition.dx, w), d.localPosition.dx),
                onHorizontalDragUpdate: (d) => _drag(d.localPosition.dx, w),
                onHorizontalDragEnd: (_) => _dragFrom = null,
                onHorizontalDragCancel: () => _dragFrom = null,
                child: ValueListenableBuilder<XWindow?>(
                  valueListenable: _link.window,
                  builder: (context, window, _) => Column(
                    children: [
                      for (final m in metrics)
                        Expanded(
                          child: _Chart(
                            series: widget.series,
                            metric: m,
                            axis: widget.axis,
                            link: _link,
                            window: window,
                            byValue: widget.byValue,
                          ),
                        ),
                      SizedBox(
                        height: TrackCharts.axisHeight,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            CustomPaint(painter: _AxisPainter(_full, window, widget.axis, locale)),
                            if (window != null)
                              Positioned(
                                left: 4,
                                top: 1,
                                bottom: 1,
                                child: _ShowAll(label: l.showAll, onTap: () => _link.window.value = null),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Scorrimento a due dita: vince subito, anche contro l'elenco attorno.
class _TrackpadRecognizer extends ScaleGestureRecognizer {
  _TrackpadRecognizer() : super(supportedDevices: {PointerDeviceKind.trackpad});

  @override
  void addAllowedPointerPanZoom(PointerPanZoomStartEvent event) {
    super.addAllowedPointerPanZoom(event);
    resolve(GestureDisposition.accepted);
  }
}

class _ShowAll extends StatelessWidget {
  const _ShowAll({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(border: Border.all(color: OrmaColors.white)),
            child: Text(label, style: OrmaText.label.copyWith(fontSize: 10, letterSpacing: 0.5)),
          ),
        ),
      );
}

/// Tutto l'asse coperto dalle corse.
XWindow _fullWindow(List<ChartSeries> series, TrackAxis axis) {
  var from = double.infinity, to = double.negativeInfinity;
  for (final s in series) {
    if (s.data.length < 2) continue;
    from = math.min(from, s.data.x(axis, 0));
    to = math.max(to, s.data.x(axis, s.data.length - 1));
  }
  if (from > to) return (0, 1);
  return (from, math.max(from + 1, to));
}

class _Chart extends StatelessWidget {
  const _Chart({
    required this.series,
    required this.metric,
    required this.axis,
    required this.link,
    required this.window,
    required this.byValue,
  });

  final List<ChartSeries> series;
  final TrackMetric metric;
  final TrackAxis axis;
  final ChartLink link;
  final XWindow? window;
  final bool byValue;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(child: StillPaint(painter: _LinePainter(series, metric, axis, window, byValue))),
        CustomPaint(painter: _FocusPainter(series, metric, axis, window, byValue, link)),
        Positioned(
          left: TrackCharts.gutter + 2,
          right: TrackCharts.right,
          top: 2,
          child: Align(
            alignment: Alignment.topLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topLeft,
              child: ListenableBuilder(
                listenable: link.changes,
                builder: (_, _) => _title(l),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Nome della grandezza e, col mouse sopra, il valore di ogni corsa.
  Widget _title(AppLocalizations l) {
    final hovering = link.hoverX(axis) != null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(metric.label(l), style: OrmaText.label.copyWith(fontSize: 12, color: OrmaColors.grey)),
        if (hovering) ...[
          for (final s in series) ...[
            const SizedBox(width: 8),
            if (series.length > 1) ...[
              // Il campione non ha linea di base: lo si abbassa a metà delle cifre.
              Padding(padding: const EdgeInsets.only(top: 6), child: RunSwatch(s.mark, width: 19)),
              const SizedBox(width: 4),
            ],
            Text(
              metric.format(switch (link.hoverIndex(s.data, axis)) {
                final i? => s.data.value(metric, i),
                null => null,
              }),
              style: OrmaText.numberSmall.copyWith(fontSize: 18),
            ),
          ],
          const SizedBox(width: 4),
          Text(metric.unit(l), style: OrmaText.label.copyWith(fontSize: 11, letterSpacing: 0.5, color: OrmaColors.grey)),
        ],
      ],
    );
  }
}

/// Dal valore al pixel, uguale per la linea e per ciò che le sta sopra.
class _Scale {
  _Scale(List<ChartSeries> series, this.metric, this.axis, XWindow? window, this.size) {
    var lo = double.infinity, hi = double.negativeInfinity;
    for (final s in series) {
      if (!s.data.has(metric)) continue;
      // Ritmo: partenza e semafori, lentissimi, schiaccerebbero tutto il resto.
      final (a, b) = s.data.range(metric, tail: switch (metric) {
        TrackMetric.pace || TrackMetric.stepLength => 0.03,
        TrackMetric.altitude => 0,
        _ => 0.01,
      });
      lo = math.min(lo, a);
      hi = math.max(hi, b);
    }
    if (lo > hi) lo = hi = 0;
    // Escursione minima: un andamento quasi piatto deve sembrare piatto.
    final span = math.max(hi - lo, switch (metric) {
      TrackMetric.pace => 0.8,
      TrackMetric.altitude || TrackMetric.stepLength => 20.0,
      _ => 30.0,
    });
    final mid = (lo + hi) / 2;
    // La scala verticale è di tutta la corsa: ingrandendo non cambia.
    bottom = mid - span * 0.6;
    top = mid + span * 0.6;
    final visible = window ?? _fullWindow(series, axis);
    x0 = visible.$1;
    x1 = visible.$2;
  }

  final TrackMetric metric;
  final TrackAxis axis;
  final Size size;
  late final double bottom, top, x0, x1;

  /// Riga del titolo: la linea resta sotto.
  static const header = 22.0;

  double get width => size.width - TrackCharts.gutter - TrackCharts.right;
  double px(double x) => TrackCharts.gutter + (x - x0) / (x1 - x0) * width;
  double py(double v) =>
      (size.height - 3 - (v - bottom) / (top - bottom) * (size.height - 3 - header)).clamp(header, size.height - 3);

  /// Area del disegno: ciò che esce ai lati non si vede.
  Rect get plot => Rect.fromLTRB(TrackCharts.gutter, 0, TrackCharts.gutter + width, size.height);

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

/// Tacche tonde dell'asse orizzontale: km o minuti, più fitte se ingrandito.
List<(double, String)> _xTicks(XWindow visible, TrackAxis axis, {required bool zoomed, String? locale}) {
  final (x0, x1) = visible;
  final time = axis == TrackAxis.time;
  final unit = time ? 60000.0 : 1000.0;
  final span = (x1 - x0) / unit;
  final step = [
    if (zoomed) ...(time ? const [1 / 12, 1 / 6, 0.25] : const [0.02, 0.05, 0.1, 0.2]),
    0.5, 1, 2, 5, 10, 20, 30, 60, //
  ].firstWhere((s) => span / s <= 12, orElse: () => 120).toDouble();
  final format = NumberFormat('0.##', locale);
  String label(double v) {
    if (!time) return format.format(v);
    final seconds = (v * 60).round();
    final rest = seconds % 60;
    return "${seconds ~/ 60}'${rest == 0 ? '' : '$rest'.padLeft(2, '0')}";
  }

  return [
    // Contando i passi interi non si accumulano errori di arrotondamento.
    for (var k = (x0 / unit / step - 1e-6).ceil(); k * step <= x1 / unit + 1e-9; k++)
      (k * step * unit, label(k * step)),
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
  _AxisPainter(this.full, this.window, this.axis, this.locale);
  final XWindow full;
  final XWindow? window;
  final TrackAxis axis;
  final String locale;

  @override
  void paint(Canvas canvas, Size size) {
    final (x0, x1) = window ?? full;
    final width = size.width - TrackCharts.gutter - TrackCharts.right;
    // Solo le tacche dentro la finestra.
    for (final (x, label) in _xTicks((x0, x1), axis, zoomed: window != null, locale: locale)) {
      final t = _text(label);
      t.paint(canvas, Offset(TrackCharts.gutter + (x - x0) / (x1 - x0) * width - t.width / 2, 5));
    }
    if (window == null) return;
    // Striscia: quale parte della corsa si sta guardando.
    double at(double x) => TrackCharts.gutter + (x - full.$1) / (full.$2 - full.$1) * width;
    canvas
      ..drawRect(Rect.fromLTWH(TrackCharts.gutter, 1, width, 3), Paint()..color = OrmaColors.greyDark)
      ..drawRect(Rect.fromLTRB(at(x0), 0, at(x1), 5), Paint()..color = OrmaColors.white);
  }

  @override
  bool shouldRepaint(_AxisPainter old) =>
      old.full != full || old.window != window || old.axis != axis || old.locale != locale;
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.series, this.metric, this.axis, this.window, this.byValue);
  final List<ChartSeries> series;
  final TrackMetric metric;
  final TrackAxis axis;
  final XWindow? window;
  final bool byValue;

  @override
  void paint(Canvas canvas, Size size) {
    final s = _Scale(series, metric, axis, window, size);
    final grid = Paint()
      ..color = const Color(0xFF242424)
      ..strokeWidth = 1;
    for (final (x, _) in _xTicks((s.x0, s.x1), axis, zoomed: window != null)) {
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

    canvas.save();
    // Solo da ingrandito c'è qualcosa oltre i bordi.
    if (window != null) canvas.clipRect(s.plot);
    for (final series in series) {
      _line(canvas, s, series, fill: this.series.length == 1);
    }
    canvas.restore();
    canvas.drawLine(
      Offset(TrackCharts.gutter, size.height - 0.5),
      Offset(size.width - TrackCharts.right, size.height - 0.5),
      Paint()..color = OrmaColors.greyDark,
    );
  }

  void _line(Canvas canvas, _Scale s, ChartSeries series, {required bool fill}) {
    final data = series.data;
    if (!data.has(metric)) return;
    // Solo i punti visibili (più uno per lato): ingrandendo esce il dettaglio.
    final first = window == null ? 0 : math.max(0, data.indexAt(axis, s.x0) - 1);
    final last = window == null ? data.length - 1 : math.min(data.length - 1, data.indexAt(axis, s.x1) + 1);
    // Una media per pixel: con migliaia di punti la linea resta leggibile.
    final bucket = math.max(1, ((last - first + 1) / math.max(1, s.width)).ceil());
    final runs = <List<Offset>>[[]];
    // Gruppi sempre dagli stessi punti: scorrendo la linea non "bolle".
    for (var i = first ~/ bucket * bucket; i <= last; i += bucket) {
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
      ..color = series.mark.color
      ..style = PaintingStyle.stroke
      ..strokeWidth = byValue ? 2 : 1.6
      ..strokeJoin = StrokeJoin.round;
    final under = Paint()..color = const Color(0xFF1C1C1C);
    if (byValue) {
      // Stessi estremi della legenda sulla mappa: stesso ritmo, stesso colore.
      final (lo, hi) = data.range(metric, tail: 0.05);
      if (hi > lo) {
        ui.Gradient gradient(double alpha) => ui.Gradient.linear(
              // Gli estremi non vanno limitati al grafico, o i colori slittano.
              Offset(0, _unclamped(s, lo)),
              Offset(0, _unclamped(s, hi)),
              [for (final c in rainbowStops) c.withValues(alpha: alpha)],
              [for (var i = 0; i < rainbowStops.length; i++) i / (rainbowStops.length - 1)],
            );
        line
          ..color = OrmaColors.white
          ..shader = gradient(1);
        under
          ..color = OrmaColors.white
          ..shader = gradient(0.16);
      } else {
        line.color = rainbowColor(1);
        under.color = rainbowColor(1).withValues(alpha: 0.16);
      }
    }
    for (final r in runs.where((r) => r.length > 1)) {
      final path = Path()..addPolygon(r, false);
      if (fill) {
        canvas.drawPath(
          Path.from(path)
            ..lineTo(r.last.dx, s.size.height)
            ..lineTo(r.first.dx, s.size.height)
            ..close(),
          under,
        );
      }
      canvas.drawPath(series.mark.dashed ? _dashed(path) : path, line);
    }
  }

  static double _unclamped(_Scale s, double v) =>
      s.size.height - 3 - (v - s.bottom) / (s.top - s.bottom) * (s.size.height - 3 - _Scale.header);

  static Path _dashed(Path path) {
    final out = Path();
    for (final m in path.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 11) {
        out.addPath(m.extractPath(d, math.min(d + 7, m.length)), Offset.zero);
      }
    }
    return out;
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.series != series ||
      old.metric != metric ||
      old.axis != axis ||
      old.window != window ||
      old.byValue != byValue;
}

/// Mirino e tratto selezionato, ridisegnati da soli a ogni movimento.
class _FocusPainter extends CustomPainter {
  _FocusPainter(this.series, this.metric, this.axis, this.window, this.byValue, this.link)
      : super(repaint: link.changes);
  final List<ChartSeries> series;
  final TrackMetric metric;
  final TrackAxis axis;
  final XWindow? window;
  final bool byValue;
  final ChartLink link;

  @override
  void paint(Canvas canvas, Size size) {
    final s = _Scale(series, metric, axis, window, size);
    // Fuori dalla finestra non si disegna; sul bordo i pallini restano interi.
    bool visible(double px) => px >= s.plot.left - 0.5 && px <= s.plot.right + 0.5;
    if (link.sectionX(axis) case final r?) {
      final a = s.px(r.$1), b = s.px(r.$2);
      canvas.drawRect(
        Rect.fromLTRB(
          a.clamp(s.plot.left, s.plot.right),
          _Scale.header,
          b.clamp(s.plot.left, s.plot.right),
          size.height,
        ),
        Paint()..color = OrmaColors.white.withValues(alpha: 0.16),
      );
      final edge = Paint()..color = OrmaColors.white;
      for (final x in [a, b].where(visible)) {
        canvas.drawLine(Offset(x, _Scale.header), Offset(x, size.height), edge);
      }
    }
    final hover = link.hoverX(axis);
    if (hover == null) return;
    final x = s.px(hover);
    if (visible(x)) {
      canvas.drawLine(Offset(x, _Scale.header), Offset(x, size.height), Paint()..color = OrmaColors.grey);
    }
    for (final series in series) {
      final data = series.data;
      final i = link.hoverIndex(data, axis);
      if (i == null) continue;
      final v = data.value(metric, i);
      if (v == null || !visible(s.px(data.x(axis, i)))) continue;
      var color = series.mark.color;
      if (byValue) {
        final (lo, hi) = data.range(metric, tail: 0.05);
        color = rainbowValue(v, lo, hi);
      }
      final at = Offset(s.px(data.x(axis, i)), s.py(v));
      canvas
        ..drawCircle(at, 5.5, Paint()..color = OrmaColors.black)
        ..drawCircle(at, 4, Paint()..color = color);
      // Come sulla mappa: le corse tratteggiate hanno il pallino vuoto.
      if (series.mark.dashed) canvas.drawCircle(at, 2, Paint()..color = OrmaColors.black);
    }
  }

  @override
  bool shouldRepaint(_FocusPainter old) =>
      old.series != series ||
      old.metric != metric ||
      old.axis != axis ||
      old.window != window ||
      old.byValue != byValue;
}
