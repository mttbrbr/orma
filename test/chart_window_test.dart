import 'package:flutter_test/flutter_test.dart';
import 'package:orma/features/desktop/chart_window.dart';

const XWindow _full = (0, 2000);

XWindow? _zoom(XWindow? w, double anchor, double factor) =>
    zoomWindow(w, full: _full, anchor: anchor, factor: factor, minSpan: 100);

void main() {
  test('il punto sotto il mouse resta fermo', () {
    var w = _zoom(null, 500, 0.5)!;
    expect(w, (250.0, 1250.0));
    w = _zoom(w, 500, 0.4)!;
    // Stessa frazione della finestra di prima: un quarto.
    expect((500 - w.$1) / (w.$2 - w.$1), closeTo(0.25, 1e-9));
  });

  test('allargando non esce dalla corsa', () {
    expect(_zoom((0, 500), 400, 2), (0.0, 1000.0));
    expect(_zoom((1500, 2000), 1600, 2), (1000.0, 2000.0));
  });

  test('non scende sotto la finestra minima', () {
    final w = _zoom((900, 1100), 1000, 0.01)!;
    expect(w.$2 - w.$1, 100);
    expect(_zoom(w, 1000, 0.5), w);
  });

  test('tornata a tutta la corsa è null', () {
    expect(_zoom((500, 1500), 1000, 2), isNull);
    expect(_zoom(null, 1000, 1.5), isNull);
    // Corsa più corta del minimo: niente zoom.
    expect(zoomWindow(null, full: (0, 80), anchor: 40, factor: 0.5, minSpan: 100), isNull);
  });

  test('scorrimento fermato agli estremi', () {
    expect(panWindow((500, 1000), full: _full, delta: 100), (600.0, 1100.0));
    expect(panWindow((500, 1000), full: _full, delta: -900), (0.0, 500.0));
    expect(panWindow((500, 1000), full: _full, delta: 9000), (1500.0, 2000.0));
    expect(panWindow(null, full: _full, delta: 100), isNull);
  });
}
