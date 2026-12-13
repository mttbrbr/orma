import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/geo/elevation.dart';
import 'package:orma/data/models/track_point.dart';

TrackPoint _p(int i, double? alt) => TrackPoint(
      time: DateTime.utc(2026).add(Duration(seconds: i)),
      lat: 45,
      lng: 9,
      accuracy: 4,
      segment: 0,
      movingMs: i * 1000,
      distanceM: i * 3.0,
      altitude: alt,
    );

void main() {
  test('salita e discesa di 30 m', () {
    // 0-300 m piano a 100, 300-900 m sale a 130, 900-1500 m scende a 100.
    double alt(double d) => d < 300
        ? 100
        : d < 900
            ? 100 + (d - 300) / 20
            : math.max(100, 130 - (d - 900) / 20);
    final e = Elevation.compute([for (var i = 0; i <= 500; i++) _p(i, alt(i * 3.0))])!;
    expect(e.gainM, closeTo(30, 3));
    expect(e.lossM, closeTo(30, 3));
    expect(e.maxM, closeTo(130, 2));
    expect(e.profile, hasLength(501));
  });

  test('il rumore su un percorso piano non accumula dislivello', () {
    final rnd = math.Random(1);
    final pts = [for (var i = 0; i <= 1000; i++) _p(i, 50 + (rnd.nextDouble() - 0.5) * 8)];
    final e = Elevation.compute(pts)!;
    expect(e.gainM, lessThan(5));
    expect(e.lossM, lessThan(5));
  });

  test('senza quota non c\'è profilo', () {
    expect(Elevation.compute([for (var i = 0; i < 10; i++) _p(i, null)]), isNull);
  });
}
