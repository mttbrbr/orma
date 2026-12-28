import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/orma_map.dart';
import 'explorer_state.dart';
import 'track_data.dart';

/// Mappa da esplorare col mouse: vicino alla traccia mostra i dati del punto.
class ExplorerMap extends ConsumerStatefulWidget {
  const ExplorerMap({required this.data, required this.focus, super.key});

  final TrackData data;
  final ExplorerFocus focus;

  @override
  ConsumerState<ExplorerMap> createState() => _ExplorerMapState();
}

class _ExplorerMapState extends ConsumerState<ExplorerMap> {
  final _controller = MapController();
  late final List<LatLng> _latLng = [for (final p in widget.data.points) LatLng(p.lat, p.lng)];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  CameraFit _fit([TrackRange? r]) => CameraFit.coordinates(
        coordinates: r == null ? _latLng : _latLng.sublist(r.$1, r.$2 + 1),
        padding: const EdgeInsets.fromLTRB(48, 64, 48, 48),
        maxZoom: 18,
      );

  void _onHover(Offset cursor) {
    final camera = _controller.camera;
    widget.focus.hover.value = widget.data.indexNear(
      cursor,
      (i) => camera.latLngToScreenOffset(_latLng[i]),
      near: widget.focus.hover.value,
    );
  }

  void _zoom(double by) => _controller.move(_controller.camera.center, _controller.camera.zoom + by);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final source = ref.watch(mapTileSourceProvider);
    final view = ref.watch(explorerViewProvider);
    final shade = view.shade != null && widget.data.has(view.shade!) ? view.shade : null;

    return MouseRegion(
      onExit: (_) => widget.focus.hover.value = null,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              backgroundColor: OrmaColors.black,
              backgroundGridOptions: null,
              initialCameraFit: _fit(),
              maxZoom: source.maxZoom,
              minZoom: 3,
              interactionOptions: InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                cursorKeyboardRotationOptions: CursorKeyboardRotationOptions.disabled(),
              ),
              onPointerHover: (e, _) => _onHover(e.localPosition),
            ),
            children: [
              source.buildLayer(context),
              _TrackLayer(data: widget.data, latLng: _latLng, shade: shade, focus: widget.focus),
              _HoverLayer(data: widget.data, latLng: _latLng, focus: widget.focus),
            ],
          ),
          Positioned(
            left: 12,
            top: 12,
            right: 60,
            child: _ShadePicker(data: widget.data, shade: shade),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: Column(
              children: [
                _MapButton(icon: Icons.add_rounded, tooltip: l.zoomIn, onTap: () => _zoom(0.7)),
                _MapButton(icon: Icons.remove_rounded, tooltip: l.zoomOut, onTap: () => _zoom(-0.7)),
                _MapButton(
                  icon: Icons.fit_screen_outlined,
                  tooltip: l.fitMap,
                  onTap: () => _controller.fitCamera(_fit(widget.focus.section.value)),
                ),
              ],
            ),
          ),
          Positioned(
            left: 6,
            bottom: 4,
            child: IgnorePointer(
              child: Text(
                source.attribution,
                style: OrmaText.label.copyWith(fontSize: 10, letterSpacing: 0.3, color: OrmaColors.grey),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grigio più scuro della traccia: si deve vedere anche sulla mappa nera.
const _dark = Color(0xFF505050);

/// Traccia con intensità in base alla grandezza scelta, km e tratti.
class _TrackLayer extends StatelessWidget {
  const _TrackLayer({required this.data, required this.latLng, required this.shade, required this.focus});

  final TrackData data;
  final List<LatLng> latLng;
  final TrackMetric? shade;
  final ExplorerFocus focus;

  @override
  Widget build(BuildContext context) => SizedBox.expand(
        child: CustomPaint(painter: _TrackPainter(MapCamera.of(context), data, latLng, shade, focus)),
      );
}

class _TrackPainter extends CustomPainter {
  _TrackPainter(this.camera, this.data, this.latLng, this.shade, this.focus)
      : super(repaint: Listenable.merge([focus.section, focus.peek]));

  final MapCamera camera;
  final TrackData data;
  final List<LatLng> latLng;
  final TrackMetric? shade;
  final ExplorerFocus focus;

  static const _levels = 12;

  /// Livello di intensità di ogni punto, da 0 (scuro) a [_levels] (bianco).
  List<int> _shades() {
    final m = shade;
    if (m == null) return List.filled(data.length, _levels);
    final (lo, hi) = data.range(m, tail: 0.05);
    final span = hi - lo;
    return [
      for (var i = 0; i < data.length; i++)
        switch (data.value(m, i)) {
          null => 0,
          _ when span <= 0 => _levels,
          final v => (((v - lo) / span).clamp(0.0, 1.0) * _levels).round(),
        },
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final at = [for (final p in latLng) camera.latLngToScreenOffset(p)];
    final range = focus.section.value ?? focus.peek.value;
    final shades = _shades();
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Tratti consecutivi dello stesso grigio in un solo percorso.
    void draw(int from, int to, Color Function(int level) color, double width) {
      var i = from;
      while (i < to) {
        final path = Path()..moveTo(at[i].dx, at[i].dy);
        final level = shades[i];
        var j = i;
        while (j < to && shades[j] == level && data.points[j + 1].segment == data.points[j].segment) {
          j++;
          path.lineTo(at[j].dx, at[j].dy);
        }
        if (j > i) {
          canvas.drawPath(
            path,
            stroke
              ..color = color(level)
              ..strokeWidth = width,
          );
        }
        i = math.max(j, i + 1);
      }
    }

    Color grey(int level) => Color.lerp(_dark, OrmaColors.white, level / _levels)!;
    final last = data.length - 1;
    // Bordo nero: stacca la traccia dalle strade.
    draw(0, last, (_) => OrmaColors.black, 8);
    if (range == null) {
      draw(0, last, grey, 4);
    } else {
      draw(0, last, (_) => OrmaColors.greyDark, 3);
      draw(range.$1, range.$2, (_) => OrmaColors.black, 10);
      draw(range.$1, range.$2, grey, 6);
    }

    _marks(canvas, at);
  }

  /// Partenza, arrivo e km (saltati quando sarebbero uno sull'altro).
  void _marks(Canvas canvas, List<Offset> at) {
    final black = Paint()..color = OrmaColors.black;
    final white = Paint()..color = OrmaColors.white;
    final drawn = <Offset>[at.first, at.last];
    final totalKm = data.points.last.distanceM ~/ 1000;
    for (var km = 1; km <= totalKm; km++) {
      final o = at[data.indexAt(TrackAxis.distance, km * 1000.0)];
      if (drawn.any((d) => (d - o).distance < 26)) continue;
      drawn.add(o);
      final t = TextPainter(
        text: TextSpan(text: '$km', style: OrmaText.numberSmall.copyWith(fontSize: 12, color: OrmaColors.white)),
        textDirection: TextDirection.ltr,
      )..layout();
      canvas
        ..drawCircle(o, 10, white)
        ..drawCircle(o, 8.8, black);
      t.paint(canvas, o - Offset(t.width / 2, t.height / 2));
    }
    // Arrivo: anello. Partenza: pieno, sopra all'arrivo se coincidono.
    canvas
      ..drawCircle(at.last, 9, black)
      ..drawCircle(at.last, 7.5, white)
      ..drawCircle(at.last, 5, black)
      ..drawCircle(at.first, 5.5, black)
      ..drawCircle(at.first, 4, white);
  }

  @override
  bool shouldRepaint(_TrackPainter old) => old.camera != camera || old.data != data || old.shade != shade;
}

/// Segno sul punto letto e riquadro con i suoi dati.
class _HoverLayer extends StatefulWidget {
  const _HoverLayer({required this.data, required this.latLng, required this.focus});

  final TrackData data;
  final List<LatLng> latLng;
  final ExplorerFocus focus;

  @override
  State<_HoverLayer> createState() => _HoverLayerState();
}

class _HoverLayerState extends State<_HoverLayer> {
  final _side = _Side();

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final at = [for (final p in widget.latLng) camera.latLngToScreenOffset(p)];
    return SizedBox.expand(
      child: IgnorePointer(
        child: ValueListenableBuilder<int?>(
          valueListenable: widget.focus.hover,
          builder: (context, i, _) {
            if (i == null) return const SizedBox.shrink();
            final o = at[i];
            return Stack(
              children: [
                Positioned(
                  left: o.dx - 9,
                  top: o.dy - 9,
                  child: Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: OrmaColors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: OrmaColors.black, width: 4),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: CustomSingleChildLayout(
                    delegate: _BesidePoint(o, at, _side),
                    child: PointCard(data: widget.data, index: i),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Ultimo lato scelto per il riquadro.
class _Side {
  int index = 0;
}

/// Mette il riquadro accanto al punto, dal lato dove copre meno traccia.
class _BesidePoint extends SingleChildLayoutDelegate {
  _BesidePoint(this.point, this.track, this.side);

  final Offset point;
  final List<Offset> track;
  final _Side side;

  static const _gap = 20.0, _edge = 8.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => constraints.loosen();

  @override
  Offset getPositionForChild(Size size, Size child) {
    final bounds = (Offset.zero & size).deflate(_edge);
    var best = Offset.zero;
    var bestCost = double.infinity;
    var bestIndex = 0;
    var index = 0;
    for (final dx in const [1, -1, 0]) {
      for (final dy in const [0, -1, 1]) {
        if (dx == 0 && dy == 0) continue;
        final i = index++;
        final center = point + Offset(dx * (child.width / 2 + _gap), dy * (child.height / 2 + _gap));
        final rect = Rect.fromCenter(center: center, width: child.width, height: child.height);
        final fits = bounds.contains(rect.topLeft) && bounds.contains(rect.bottomRight);
        final covered = track.where(rect.inflate(4).contains).length / track.length;
        // Si cambia lato solo se conviene davvero: il riquadro non deve
        // saltare di qua e di là mentre si segue la traccia.
        final cost = covered + (fits ? 0 : 10) + (i == side.index ? 0 : 0.04);
        if (cost < bestCost) {
          bestCost = cost;
          best = rect.topLeft;
          bestIndex = i;
        }
      }
    }
    side.index = bestIndex;
    return Offset(
      best.dx.clamp(0.0, math.max(0.0, size.width - child.width)),
      best.dy.clamp(0.0, math.max(0.0, size.height - child.height)),
    );
  }

  @override
  bool shouldRelayout(_BesidePoint old) => old.point != point || old.track != track;
}

/// Tutti i dati di un punto della traccia.
class PointCard extends StatelessWidget {
  const PointCard({required this.data, required this.index, super.key});

  final TrackData data;
  final int index;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final p = data.points[index];
    final label = OrmaText.label.copyWith(fontSize: 11, letterSpacing: 1, color: const Color(0xFF5C5C5C));
    final value = OrmaText.numberSmall.copyWith(fontSize: 17, color: OrmaColors.black);

    TableRow row(String name, String v, String unit) => TableRow(
          children: [
            Padding(padding: const EdgeInsets.only(right: 14), child: Text(name, style: label)),
            Text(v, style: value, textAlign: TextAlign.right),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Text(unit, style: label.copyWith(letterSpacing: 0.3)),
            ),
          ],
        );

    return Container(
      color: OrmaColors.white,
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        defaultVerticalAlignment: TableCellVerticalAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          row(l.distance, Fmt.km(p.distanceM, locale), l.distanceUnit),
          row(l.time, Fmt.duration(p.movingMs), ''),
          for (final m in data.metrics) ...[
            row(m.label(l), m.format(data.value(m, index)), m.unit(l)),
            if (m == TrackMetric.pace) row(l.speedChart, Fmt.kmh(data.value(m, index), locale), l.speedUnit),
          ],
          row(l.clockTime, Fmt.timeOfDay(p.time, locale), ''),
        ],
      ),
    );
  }
}

/// Scelta della grandezza che dà l'intensità alla traccia, con la scala.
class _ShadePicker extends ConsumerWidget {
  const _ShadePicker({required this.data, required this.shade});

  final TrackData data;
  final TrackMetric? shade;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final set = ref.read(explorerViewProvider.notifier).setShade;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          children: [
            for (final m in [null, ...data.metrics])
              _Chip(label: m?.label(l) ?? l.plainTrack, active: m == shade, onTap: () => set(m)),
          ],
        ),
        if (shade case final m?) ...[
          const SizedBox(height: 6),
          IgnorePointer(child: _Legend(metric: m, range: data.range(m, tail: 0.05))),
        ],
      ],
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.metric, required this.range});

  final TrackMetric metric;
  final (double, double) range;

  @override
  Widget build(BuildContext context) {
    final style = OrmaText.numberSmall.copyWith(fontSize: 13);
    return Container(
      color: OrmaColors.black.withValues(alpha: 0.7),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(metric.format(range.$1), style: style),
          Container(
            width: 90,
            height: 5,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            decoration: const BoxDecoration(gradient: LinearGradient(colors: [_dark, OrmaColors.white])),
          ),
          Text(metric.format(range.$2), style: style),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.active, required this.onTap});

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: active ? OrmaColors.white : OrmaColors.black,
              border: Border.all(color: OrmaColors.white),
            ),
            child: Text(
              label,
              style: OrmaText.label.copyWith(fontSize: 12, color: active ? OrmaColors.black : OrmaColors.white),
            ),
          ),
        ),
      );
}

class _MapButton extends StatelessWidget {
  const _MapButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tooltip(
        message: tooltip,
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          child: GestureDetector(
            onTap: onTap,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: OrmaColors.black, border: Border.all(color: OrmaColors.white)),
              child: Icon(icon, size: 20, color: OrmaColors.white),
            ),
          ),
        ),
      );
}
