import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/stats/period_stats.dart';
import 'package:orma/data/models/run.dart';

Run _run(DateTime localStart, double km) => Run(
      id: '$localStart',
      startedAt: localStart.toUtc(),
      endedAt: localStart.toUtc().add(const Duration(minutes: 30)),
      movingMs: 1800000,
      elapsedMs: 1800000,
      distanceM: km * 1000,
      maxSpeed: 4,
      splits: const [],
      updatedAt: localStart.toUtc(),
    );

void main() {
  // Domenica 13 dicembre 2026, sera.
  final now = DateTime(2026, 12, 13, 21);

  test('la settimana inizia il lunedì a mezzanotte', () {
    expect(PeriodStats.weekStart(now), DateTime(2026, 12, 7));
    expect(PeriodStats.weekStart(DateTime(2026, 12, 7, 0, 0, 1)), DateTime(2026, 12, 7));
    expect(PeriodStats.weekStart(DateTime(2026, 12, 6, 23, 59)), DateTime(2026, 11, 30));
  });

  test('totali di settimana, settimana scorsa e mese', () {
    final runs = [
      _run(DateTime(2026, 12, 7, 6), 5), // lunedì, questa settimana
      _run(DateTime(2026, 12, 13, 8), 10), // domenica, questa settimana
      _run(DateTime(2026, 12, 6, 23), 8), // domenica scorsa
      _run(DateTime(2026, 11, 30, 7), 4), // lunedì scorso, novembre
    ];
    final w = PeriodStats.thisWeek(runs, now);
    expect(w.count, 2);
    expect(w.distanceM, 15000);
    expect(w.movingMs, 3600000);
    expect(PeriodStats.lastWeek(runs, now).distanceM, 12000);
    final m = PeriodStats.thisMonth(runs, now);
    expect(m.count, 3);
    expect(m.distanceM, 23000);
  });

  test('km delle ultime 12 settimane, dalla più vecchia', () {
    final runs = [
      _run(DateTime(2026, 12, 8, 7), 6),
      _run(DateTime(2026, 12, 1, 7), 3),
      _run(DateTime(2026, 12, 2, 7), 2),
      _run(DateTime(2026, 9, 21, 7), 7), // prima settimana del grafico (lun 21/9)
      _run(DateTime(2026, 9, 20, 7), 99), // fuori dal grafico
    ];
    final bars = PeriodStats.weeklyDistanceM(runs, now);
    expect(bars, hasLength(12));
    expect(bars.last, 6000);
    expect(bars[10], 5000);
    expect(bars.first, 7000);
    expect(bars.fold<double>(0, (a, b) => a + b), 18000);
  });
}
