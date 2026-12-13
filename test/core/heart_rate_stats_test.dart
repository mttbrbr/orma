import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/stats/heart_rate_stats.dart';
import 'package:orma/data/models/track_point.dart';

TrackPoint _p(int s, int? hr) => TrackPoint(
      time: DateTime.utc(2026).add(Duration(seconds: s)),
      lat: 45,
      lng: 9,
      accuracy: 4,
      segment: 0,
      movingMs: s * 1000,
      distanceM: s * 3.0,
      heartRate: hr,
    );

void main() {
  test('zone in % della FC massima', () {
    expect(HeartRateStats.zoneOf(100, 200), 0);
    expect(HeartRateStats.zoneOf(120, 200), 1);
    expect(HeartRateStats.zoneOf(150, 200), 2);
    expect(HeartRateStats.zoneOf(170, 200), 3);
    expect(HeartRateStats.zoneOf(195, 200), 4);
  });

  test('medio pesato sul tempo, massimo e tempo nelle zone', () {
    final pts = [
      for (var s = 0; s < 60; s++) _p(s, 130), // 60 s in Z2 (FC max 200)
      for (var s = 60; s < 90; s++) _p(s, 170), // 30 s in Z4
      _p(90, 170),
    ];
    final h = HeartRateStats.compute(pts, maxHr: 200)!;
    expect(h.max, 170);
    expect(h.avg, ((130 * 60 + 170 * 30) / 90).round());
    expect(h.zoneMs, [0, 60000, 0, 30000, 0]);
  });

  test('senza battito non ci sono statistiche', () {
    expect(HeartRateStats.compute([_p(0, null), _p(1, null)], maxHr: 190), isNull);
  });
}
