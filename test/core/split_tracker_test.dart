import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/geo/split_calculator.dart';
import 'package:orma/data/models/split.dart';
import 'package:orma/data/models/track_point.dart';

void main() {
  test('interpola il passaggio del km', () {
    final t = SplitTracker()..add(0, 0);
    expect(t.add(900, 270000), isEmpty);
    // da 900 a 1100 m in 60 s: il km cade a metà → 300 s.
    final done = t.add(1100, 330000);
    expect(done, [const RunSplit(index: 1, distanceM: 1000, durationMs: 300000)]);
  });

  test('più km in un solo aggiornamento', () {
    final t = SplitTracker()..add(0, 0);
    final done = t.add(2500, 750000);
    expect(done.map((s) => s.durationMs), [300000, 300000]);
  });

  test('parziale finale', () {
    final t = SplitTracker()..add(0, 0);
    t.add(1500, 450000);
    final all = t.finish(1500, 460000);
    expect(all.length, 2);
    expect(all.last.distanceM, closeTo(500, 1e-9));
    expect(all.last.durationMs, 160000);
    expect(all.last.isPartial, isTrue);
    // Sotto i 50 m l'ultimo tratto non viene mostrato.
    expect(SplitTracker().finish(30, 10000), isEmpty);
  });

  test('ritmo del parziale', () {
    const s = RunSplit(index: 1, distanceM: 1000, durationMs: 307000);
    expect(s.paceSecPerKm, closeTo(307, 1e-9));
  });

  test('da una traccia registrata', () {
    final pts = [
      for (var i = 0; i <= 25; i++)
        TrackPoint(
          time: DateTime.utc(2026).add(Duration(seconds: i * 30)),
          lat: 45,
          lng: 9,
          accuracy: 5,
          segment: 0,
          movingMs: i * 30000,
          distanceM: i * 100.0,
        ),
    ];
    final splits = SplitTracker.fromPoints(pts, totalDistanceM: 2500, totalMovingMs: 750000);
    expect(splits.map((s) => s.durationMs), [300000, 300000, 150000]);
  });
}
