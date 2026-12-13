import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../../data/models/track_point.dart';

/// Battito di una corsa: medio, massimo e tempo in ciascuna zona.
@immutable
class HeartRateStats {
  const HeartRateStats({
    required this.avg,
    required this.max,
    required this.zoneMs,
    required this.profile,
  });

  final int avg;
  final int max;

  /// Tempo in movimento nelle zone 1–5 (indici 0–4).
  final List<int> zoneMs;

  /// (distanza m, bpm), per il grafico.
  final List<(double, double)> profile;

  /// Soglie delle zone in % della FC massima: Z1 <60, Z2 60–70, Z3 70–80,
  /// Z4 80–90, Z5 ≥90.
  static const zoneFloors = [0.0, 0.6, 0.7, 0.8, 0.9];

  static int zoneOf(int bpm, int maxHr) {
    final f = bpm / maxHr;
    for (var z = zoneFloors.length - 1; z > 0; z--) {
      if (f >= zoneFloors[z]) return z;
    }
    return 0;
  }

  /// null se la corsa non ha battito.
  static HeartRateStats? compute(List<TrackPoint> points, {required int maxHr}) {
    final pts = points.where((p) => p.heartRate != null).toList();
    if (pts.isEmpty) return null;
    final zones = List<int>.filled(5, 0);
    var weighted = 0.0;
    var totalMs = 0;
    var maxBpm = 0;
    for (var i = 0; i < pts.length; i++) {
      final hr = pts[i].heartRate!;
      maxBpm = math.max(maxBpm, hr);
      // Ogni lettura vale fino al punto successivo (tempo in movimento).
      final dt = i + 1 < pts.length ? pts[i + 1].movingMs - pts[i].movingMs : 0;
      if (dt <= 0 || dt > 30000) continue;
      zones[zoneOf(hr, maxHr)] += dt;
      weighted += hr * dt;
      totalMs += dt;
    }
    final avg = totalMs > 0
        ? (weighted / totalMs).round()
        : (pts.map((p) => p.heartRate!).reduce((a, b) => a + b) / pts.length).round();
    return HeartRateStats(
      avg: avg,
      max: maxBpm,
      zoneMs: zones,
      profile: [for (final p in pts) (p.distanceM, p.heartRate!.toDouble())],
    );
  }
}
