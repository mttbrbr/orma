import '../../data/models/track_point.dart';

/// Distanze dei record personali, in metri.
const recordDistancesM = [1000, 5000, 10000, 21097, 42195];

/// Miglior tempo su ogni distanza di [recordDistancesM] all'interno di una
/// corsa (anche a metà di una corsa più lunga), sul tempo in movimento.
///
/// Incrementale: si aggiunge un punto alla volta, così lo stesso codice
/// serve in corsa (avviso "nuovo record") e sulle corse salvate.
class BestEffortTracker {
  BestEffortTracker({this.distancesM = recordDistancesM}) : _start = List.filled(distancesM.length, 0);

  final List<int> distancesM;

  final _d = <double>[];
  final _t = <int>[];

  /// Per ogni distanza, indice dell'ultimo punto con d <= d(fine) - D.
  final List<int> _start;
  final best = <int, int>{};

  /// Aggiunge un punto (distanza filtrata cumulativa, tempo in movimento).
  /// Restituisce le distanze il cui miglior tempo è migliorato.
  List<int> add(double distanceM, int movingMs) {
    // Il GPS può "tornare indietro" di qualche millimetro tra due punti:
    // le serie devono restare monotone.
    final d = _d.isEmpty ? distanceM : (distanceM < _d.last ? _d.last : distanceM);
    final t = _t.isEmpty ? movingMs : (movingMs < _t.last ? _t.last : movingMs);
    _d.add(d);
    _t.add(t);
    final j = _d.length - 1;
    final improved = <int>[];
    for (var k = 0; k < distancesM.length; k++) {
      final target = d - distancesM[k];
      if (target < _d.first) continue;
      var i = _start[k];
      while (i + 1 < j && _d[i + 1] <= target) {
        i++;
      }
      _start[k] = i;
      // Tempo in cui si era esattamente a d(fine) - D (interpolazione lineare).
      final d0 = _d[i], d1 = _d[i + 1];
      final t0 = _t[i], t1 = _t[i + 1];
      final at = d1 > d0 ? t0 + (t1 - t0) * (target - d0) / (d1 - d0) : t0.toDouble();
      final ms = (t - at).round();
      final prev = best[distancesM[k]];
      if (ms > 0 && (prev == null || ms < prev)) {
        best[distancesM[k]] = ms;
        improved.add(distancesM[k]);
      }
    }
    return improved;
  }

  static Map<int, int> compute(Iterable<TrackPoint> points, {List<int> distancesM = recordDistancesM}) {
    final tracker = BestEffortTracker(distancesM: distancesM);
    for (final p in points) {
      tracker.add(p.distanceM, p.movingMs);
    }
    return tracker.best;
  }
}
