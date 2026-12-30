import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:material_ui/material_ui.dart';

import '../services/map/map_tile_source.dart';

/// Strade e acqua di una città, dai dati di OpenStreetMap: tracciati già in
/// coordinate di Mercatore, a riquadri, per disegnare solo quel che si vede.
class DemoCity {
  DemoCity._(this.origin, this._cells);

  factory DemoCity.fromJson(Map<String, Object?> j) {
    final o = (j['origin']! as List).cast<num>();
    final origin = mercator(o[0] / 1e5, o[1] / 1e5);
    final cells = <(int, int), _Cell>{};

    void add(List<num> flat, int kind, {Path? water}) {
      final path = water ?? Path();
      var (lat, lng) = (o[0].toInt(), o[1].toInt());
      Rect? box;
      for (var i = 0; i < flat.length; i += 2) {
        lat += flat[i].toInt();
        lng += flat[i + 1].toInt();
        final p = mercator(lat / 1e5, lng / 1e5) - origin;
        i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
        final dot = Rect.fromLTRB(p.dx, p.dy, p.dx, p.dy);
        box = box?.expandToInclude(dot) ?? dot;
      }
      if (box == null || water != null) return;
      final c = cells.putIfAbsent(((box.left / _cell).floor(), (box.top / _cell).floor()), _Cell.new);
      c.roads[kind].addPath(path, Offset.zero);
      c.box = c.box?.expandToInclude(box) ?? box;
    }

    // L'acqua è poca: un solo riquadro.
    final sea = cells[(1 << 20, 0)] = _Cell();
    for (final body in j['water']! as List) {
      final p = Path()..fillType = PathFillType.evenOdd;
      for (final ring in body as List) {
        add((ring as List).cast<num>(), 0, water: p);
      }
      sea.water.add(p);
      final b = p.getBounds();
      sea.box = sea.box?.expandToInclude(b) ?? b;
    }
    for (final r in j['roads']! as List) {
      add(((r as List)[1] as List).cast<num>(), r[0] as int);
    }
    return DemoCity._(origin, [sea, ...cells.values.where((c) => c != sea)]);
  }

  /// Lato di un riquadro, nelle unità di [mercator].
  static const _cell = 40.0;

  /// Mondo largo 256 * 2^12: alla scala dello zoom 12 un'unità è un pixel.
  static Offset mercator(double lat, double lng) {
    const world = 256.0 * 4096;
    final s = math.sin(lat * math.pi / 180);
    return Offset(
      (lng + 180) / 360 * world,
      (0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi)) * world,
    );
  }

  final Offset origin;
  final List<_Cell> _cells;

  /// Disegna la parte [view] (coordinate di [mercator]) a [scale] pixel per
  /// unità, con l'origine del disegno nell'angolo di [view].
  void paint(Canvas canvas, Rect view, double scale, double zoom) {
    final local = view.shift(-origin);
    final seen = [for (final c in _cells) if (c.box?.overlaps(local) ?? false) c];
    if (seen.isEmpty) return;
    canvas
      ..save()
      ..scale(scale)
      ..translate(-local.left, -local.top);
    for (final c in seen) {
      for (final w in c.water) {
        canvas.drawPath(w, Paint()..color = const Color(0xFF15181A));
      }
    }
    // I sentieri solo da vicino: da lontano sono rumore.
    for (var k = zoom < 13.5 ? 1 : 0; k < 3; k++) {
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _widths[k] / scale
        ..color = _colors[k];
      for (final c in seen) {
        canvas.drawPath(c.roads[k], paint);
      }
    }
    canvas.restore();
  }

  static const _widths = [0.7, 1.1, 2.0];
  static const _colors = [Color(0xFF222222), Color(0xFF2D2D2D), Color(0xFF3A3A3A)];
}

class _Cell {
  Rect? box;
  final water = <Path>[];
  final roads = [Path(), Path(), Path()];
}

/// Sfondo della demo, senza richieste a servizi di mappe.
class DemoMapSource implements MapTileSource {
  DemoMapSource(this.cities);

  /// Si riempie man mano che le città arrivano.
  final ValueListenable<List<DemoCity>> cities;

  @override
  String get attribution => '© OpenStreetMap contributors';

  @override
  double get maxZoom => 18;

  @override
  Widget buildLayer(BuildContext context) => _DemoLayer(cities);
}

/// Migliaia di strade sono troppe da ridisegnare a ogni movimento del mouse:
/// la mappa si disegna una volta in un'immagine, un po' più grande del
/// riquadro. Spostando o ingrandendo si muove quella; da fermi si rifà.
class _DemoLayer extends StatefulWidget {
  const _DemoLayer(this.cities);

  final ValueListenable<List<DemoCity>> cities;

  @override
  State<_DemoLayer> createState() => _DemoLayerState();
}

class _DemoLayerState extends State<_DemoLayer> {
  static const _settle = Duration(milliseconds: 140);
  static const _margin = 0.25;

  Timer? _timer;
  ui.Image? _image;
  Rect _area = Rect.zero;
  double _zoom = 0;

  @override
  void initState() {
    super.initState();
    widget.cities.addListener(_redraw);
  }

  @override
  void dispose() {
    widget.cities.removeListener(_redraw);
    _timer?.cancel();
    _image?.dispose();
    super.dispose();
  }

  void _redraw() {
    if (mounted) setState(_drop);
  }

  void _drop() {
    _image?.dispose();
    _image = null;
  }

  static Rect _view(MapCamera camera) {
    final scale = _scale(camera);
    return Rect.fromCenter(
      center: DemoCity.mercator(camera.center.latitude, camera.center.longitude),
      width: camera.nonRotatedSize.width / scale,
      height: camera.nonRotatedSize.height / scale,
    );
  }

  static double _scale(MapCamera camera) => math.pow(2, camera.zoom - 12).toDouble();

  void _render(MapCamera camera, double ratio) {
    _drop();
    final view = _view(camera);
    _area = view.inflate(view.longestSide * _margin);
    _zoom = camera.zoom;
    final scale = _scale(camera);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)..scale(ratio);
    for (final city in widget.cities.value) {
      city.paint(canvas, _area, scale, camera.zoom);
    }
    final picture = recorder.endRecording();
    _image = picture.toImageSync(
      (_area.width * scale * ratio).ceil(),
      (_area.height * scale * ratio).ceil(),
    );
    picture.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    final view = _view(camera);
    if (view.isEmpty) return const SizedBox.shrink();
    final ratio = MediaQuery.devicePixelRatioOf(context);
    _timer?.cancel();
    if (_image == null) {
      _render(camera, ratio);
    } else if ((_zoom - camera.zoom).abs() > 0.001 ||
        !_area.contains(view.topLeft) ||
        !_area.contains(view.bottomRight)) {
      _timer = Timer(_settle, _redraw);
    }
    final scale = _scale(camera);
    return SizedBox.expand(
      child: CustomPaint(
        painter: _ImagePainter(
          _image!,
          Rect.fromLTWH(
            (_area.left - view.left) * scale,
            (_area.top - view.top) * scale,
            _area.width * scale,
            _area.height * scale,
          ),
        ),
      ),
    );
  }
}

class _ImagePainter extends CustomPainter {
  _ImagePainter(this.image, this.to);

  final ui.Image image;
  final Rect to;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..clipRect(Offset.zero & size)
      ..drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        to,
        Paint()..filterQuality = FilterQuality.low,
      );
  }

  @override
  bool shouldRepaint(_ImagePainter old) => old.image != image || old.to != to;
}
