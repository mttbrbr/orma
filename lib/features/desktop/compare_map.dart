import 'dart:math' as math;

import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' show LatLng;
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/route_geometry.dart';
import '../../shared/widgets/map_attribution.dart';
import '../../shared/widgets/orma_map.dart';
import '../compare/compare_table.dart';
import 'chart_link.dart';
import 'desktop_controls.dart';
import 'explorer_state.dart';
import 'track_data.dart';

/// Una delle corse confrontate; [data] è vuota se non ha la traccia.
typedef ComparedRun = ({Run run, TrackData data, RunMark mark});

/// Tracce sovrapposte: vicino a una si legge la sua posizione sull'asse, e
/// tutte le corse si mostrano a quella stessa distanza (o tempo).
class CompareMap extends ConsumerStatefulWidget {
  const CompareMap({required this.runs, required this.focus, required this.axis, super.key});

  final List<ComparedRun> runs;
  final CompareFocus focus;
  final TrackAxis axis;

  @override
  ConsumerState<CompareMap> createState() => _CompareMapState();
}

class _CompareMapState extends ConsumerState<CompareMap> {
  final _controller = MapController();
  late final List<List<LatLng>> _latLng = [
    for (final r in widget.runs) [for (final p in r.data.points) LatLng(p.lat, p.lng)],
  ];

  /// Corsa su cui sta il mouse.
  int? _near;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Punti del tratto [section] per la corsa [k], tutta la traccia se null.
  List<LatLng> _part(int k, (double, double)? section) {
    if (section == null) return _latLng[k];
    final data = widget.runs[k].data;
    if (data.length < 2 || section.$1 >= data.x(widget.axis, data.length - 1)) return const [];
    return _latLng[k].sublist(data.indexAt(widget.axis, section.$1), data.indexAt(widget.axis, section.$2) + 1);
  }

  CameraFit? _fit([(double, double)? section]) {
    final points = [for (var k = 0; k < widget.runs.length; k++) ..._part(k, section)];
    if (points.length < 2) return null;
    return CameraFit.coordinates(
      coordinates: points,
      padding: const EdgeInsets.fromLTRB(48, 64, 48, 48),
      maxZoom: 18,
    );
  }

  void _onHover(Offset cursor) {
    final camera = _controller.camera;
    final found = <(int run, int index, double px)>[];
    for (var k = 0; k < widget.runs.length; k++) {
      final data = widget.runs[k].data;
      if (data.length < 2) continue;
      Offset at(int i) => camera.latLngToScreenOffset(_latLng[k][i]);
      final i = data.indexNear(cursor, at, near: CompareFocus.indexIn(data, widget.axis, widget.focus.hover.value));
      if (i != null) found.add((k, i, (at(i) - cursor).distance));
    }
    if (found.isEmpty) {
      _near = null;
      widget.focus.hover.value = null;
      return;
    }
    var best = found.reduce((a, b) => b.$3 < a.$3 ? b : a);
    // Sulla stessa strada si resta sulla corsa che si stava seguendo,
    // altrimenti la posizione salterebbe dall'una all'altra.
    for (final f in found) {
      if (f.$1 == _near && f.$3 <= best.$3 + 6) best = f;
    }
    _near = best.$1;
    widget.focus.hover.value = widget.runs[best.$1].data.x(widget.axis, best.$2);
  }

  /// Larghezze decrescenti: dove le tracce coincidono si vedono tutte.
  static const _widths = [8.0, 5.5, 4.0, 2.5];

  Polyline _line(List<LatLng> points, RunMark mark, double width) => Polyline(
        points: points,
        color: mark.color,
        strokeWidth: width,
        strokeCap: StrokeCap.round,
        strokeJoin: StrokeJoin.round,
        pattern: mark.dashed ? StrokePattern.dashed(segments: const [10, 8]) : const StrokePattern.solid(),
      );

  /// Segmenti (le pause spezzano la traccia) della parte [section].
  List<List<LatLng>> _segments(int k, (double, double)? section) {
    final data = widget.runs[k].data;
    final part = _part(k, section);
    if (part.length < 2) return const [];
    if (section == null) return segmentsOf(data.points);
    final from = data.indexAt(widget.axis, section.$1);
    return segmentsOf(data.points.sublist(from, from + part.length));
  }

  Widget _tracks((double, double)? section) {
    final runs = widget.runs;
    Iterable<(int, List<LatLng>)> parts((double, double)? s) sync* {
      for (var k = 0; k < runs.length; k++) {
        for (final segment in _segments(k, s)) {
          if (segment.length > 1) yield (k, segment);
        }
      }
    }

    Polyline plain(List<LatLng> points, Color color, double width) => Polyline(
          points: points,
          color: color,
          strokeWidth: width,
          strokeCap: StrokeCap.round,
          strokeJoin: StrokeJoin.round,
        );

    return PolylineLayer(
      polylines: [
        // Prima tutti i bordi neri, poi le tracce: il bordo di una non
        // cancella quella sotto.
        for (final (_, points) in parts(null)) plain(points, OrmaColors.black, _widths.first + 4),
        if (section != null) ...[
          for (final (_, points) in parts(null)) plain(points, OrmaColors.greyDark, 3),
          for (final (_, points) in parts(section)) plain(points, OrmaColors.black, _widths.first + 4),
        ],
        for (final (k, points) in parts(section)) _line(points, runs[k].mark, _widths[k % _widths.length]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final source = ref.watch(mapTileSourceProvider);
    final fit = _fit();
    if (fit == null) {
      return Center(child: Text(l.noRoute, style: OrmaText.body.copyWith(color: OrmaColors.grey)));
    }
    return MouseRegion(
      onExit: (_) => widget.focus.hover.value = null,
      child: Stack(
        children: [
          FlutterMap(
            mapController: _controller,
            options: MapOptions(
              backgroundColor: OrmaColors.black,
              backgroundGridOptions: null,
              initialCameraFit: fit,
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
              ValueListenableBuilder(
                valueListenable: widget.focus.section,
                builder: (_, section, _) => _tracks(section),
              ),
              _Markers(runs: widget.runs, latLng: _latLng, focus: widget.focus, axis: widget.axis),
            ],
          ),
          Positioned(
            left: 12,
            top: 12,
            right: 60,
            child: IgnorePointer(
              child: ValueListenableBuilder<double?>(
                valueListenable: widget.focus.hover,
                builder: (_, x, _) => x == null
                    ? const SizedBox.shrink()
                    : Align(
                        alignment: Alignment.topLeft,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.topLeft,
                          child: CompareCard(runs: widget.runs, axis: widget.axis, x: x),
                        ),
                      ),
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: 12,
            child: MapButtons(
              onZoom: (by) => _controller.move(_controller.camera.center, _controller.camera.zoom + by),
              onFit: () {
                final f = _fit(widget.focus.section.value) ?? _fit();
                if (f != null) _controller.fitCamera(f);
              },
            ),
          ),
          Positioned(left: 6, bottom: 0, child: MapAttribution(source.attribution)),
        ],
      ),
    );
  }
}

/// Un segno per corsa alla posizione letta; chi non ci arriva non ne ha.
class _Markers extends StatelessWidget {
  const _Markers({required this.runs, required this.latLng, required this.focus, required this.axis});

  final List<ComparedRun> runs;
  final List<List<LatLng>> latLng;
  final CompareFocus focus;
  final TrackAxis axis;

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    return SizedBox.expand(
      child: IgnorePointer(
        child: ValueListenableBuilder<double?>(
          valueListenable: focus.hover,
          builder: (_, x, _) => Stack(
            children: [
              for (var k = 0; k < runs.length; k++)
                if (CompareFocus.indexIn(runs[k].data, axis, x) case final i?)
                  _marker(k, camera.latLngToScreenOffset(latLng[k][i])),
            ],
          ),
        ),
      ),
    );
  }

  Widget _marker(int k, Offset at) {
    final mark = runs[k].mark;
    // Segni sempre più piccoli, come le tracce: sovrapposti si vedono tutti.
    final size = math.max(12.0, 22.0 - k * 3);
    return Positioned(
      key: ValueKey('segno $k'),
      left: at.dx - size / 2,
      top: at.dy - size / 2,
      child: Container(
        width: size,
        height: size,
        padding: const EdgeInsets.all(3),
        decoration: const BoxDecoration(color: OrmaColors.black, shape: BoxShape.circle),
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Le corse tratteggiate hanno il segno vuoto.
            color: mark.dashed ? OrmaColors.black : mark.color,
            border: Border.all(color: mark.color, width: 2.5),
          ),
        ),
      ),
    );
  }
}

/// I dati di ogni corsa nella posizione [x] dell'asse.
class CompareCard extends StatelessWidget {
  const CompareCard({required this.runs, required this.axis, required this.x, super.key});

  final List<ComparedRun> runs;
  final TrackAxis axis;
  final double x;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final label = OrmaText.label.copyWith(fontSize: 11, letterSpacing: 1, color: OrmaColors.grey);
    final value = OrmaText.numberSmall.copyWith(fontSize: 17);
    final byDistance = axis == TrackAxis.distance;
    final metrics = [
      for (final m in const [TrackMetric.pace, TrackMetric.heartRate, TrackMetric.cadence])
        if (runs.any((r) => r.data.has(m))) m,
    ];

    Widget cell(String text, TextStyle style) => Padding(
          padding: const EdgeInsets.only(left: 14, top: 2, bottom: 2),
          child: Text(text, style: style, textAlign: TextAlign.right),
        );

    return Container(
      // Fondo nero: i colori dei segni devono restare leggibili.
      decoration: BoxDecoration(
        color: OrmaColors.black.withValues(alpha: 0.88),
        border: Border.all(color: OrmaColors.white),
      ),
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
      child: Table(
        defaultColumnWidth: const IntrinsicColumnWidth(),
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          TableRow(
            children: [
              const SizedBox.shrink(),
              Text(
                byDistance ? '${Fmt.km(x, locale)} ${l.distanceUnit}' : Fmt.duration(x.round()),
                style: value,
              ),
              // L'altra grandezza: a parità di km il tempo, e viceversa.
              cell(byDistance ? l.time : l.distanceUnit, label),
              for (final m in metrics) cell(m.unit(l), label),
            ],
          ),
          for (final r in runs)
            () {
              final i = CompareFocus.indexIn(r.data, axis, x);
              return TableRow(
                children: [
                  Padding(padding: const EdgeInsets.only(right: 8), child: RunSwatch(r.mark, width: 26)),
                  Text(Fmt.date(r.run.startedAt, locale).toUpperCase(), style: label),
                  cell(
                    i == null
                        ? Fmt.noPace
                        : byDistance
                            ? Fmt.duration(r.data.points[i].movingMs)
                            : Fmt.km(r.data.points[i].distanceM, locale),
                    value,
                  ),
                  for (final m in metrics) cell(m.format(i == null ? null : r.data.value(m, i)), value),
                ],
              );
            }(),
        ],
      ),
    );
  }
}
