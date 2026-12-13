import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/geo/route_match.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/track_point.dart';

const _mPerDegLat = 111195.0;

/// Corsa verso nord di [meters], con la traccia spostata di [eastM] a est
/// e opzionalmente una deviazione a metà.
Run _run(String id, {double meters = 3000, double eastM = 0, double detourM = 0, bool points = true}) {
  final pts = <TrackPoint>[];
  for (var i = 0; i <= 300; i++) {
    final d = meters * i / 300;
    final mid = (i > 100 && i < 200) ? detourM : 0.0;
    pts.add(TrackPoint(
      time: DateTime.utc(2026).add(Duration(seconds: i)),
      lat: 45 + d / _mPerDegLat,
      lng: 9 + (eastM + mid) / (_mPerDegLat * 0.7071),
      accuracy: 4,
      segment: 0,
      movingMs: i * 1000,
      distanceM: d,
    ));
  }
  return Run(
    id: id,
    startedAt: DateTime.utc(2026),
    endedAt: DateTime.utc(2026),
    movingMs: 900000,
    elapsedMs: 900000,
    distanceM: meters,
    maxSpeed: 4,
    splits: const [],
    startLat: pts.first.lat,
    startLng: pts.first.lng,
    endLat: pts.last.lat,
    endLng: pts.last.lng,
    updatedAt: DateTime.utc(2026),
    points: points ? pts : const [],
  );
}

void main() {
  test('stesso percorso con un piccolo scarto GPS', () {
    expect(RouteMatch.matches(_run('a'), _run('b', eastM: 15, meters: 3100)), isTrue);
  });

  test('partenza troppo lontana', () {
    expect(RouteMatch.matches(_run('a'), _run('b', eastM: 400)), isFalse);
  });

  test('distanza troppo diversa', () {
    expect(RouteMatch.matches(_run('a'), _run('b', meters: 4000)), isFalse);
  });

  test('stessi estremi ma giro diverso a metà', () {
    expect(RouteMatch.matches(_run('a'), _run('b', detourM: 600)), isFalse);
  });

  test('senza traccia basta il riepilogo', () {
    expect(RouteMatch.matches(_run('a'), _run('b', detourM: 600, points: false)), isTrue);
  });
}
