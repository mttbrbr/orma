import 'package:meta/meta.dart';

import '../../data/models/track_point.dart';

/// Dislivello e profilo altimetrico dalla quota GPS.
@immutable
class Elevation {
  const Elevation({
    required this.gainM,
    required this.lossM,
    required this.minM,
    required this.maxM,
    required this.profile,
  });

  final double gainM;
  final double lossM;
  final double minM;
  final double maxM;

  /// (distanza m, quota smussata m), un punto per punto della traccia.
  final List<(double, double)> profile;

  /// La quota GPS oscilla di alcuni metri anche da fermi: si smussa sulla
  /// distanza (media nei ±[windowM] metri) e si conta una salita o discesa
  /// solo quando supera [thresholdM] (isteresi).
  static Elevation? compute(
    List<TrackPoint> points, {
    double windowM = 40,
    double thresholdM = 3,
  }) {
    final pts = [
      for (final p in points)
        if (p.altitude != null) (p.distanceM, p.altitude!),
    ];
    if (pts.length < 2) return null;

    // Media mobile centrata sulla distanza (finestra scorrevole O(n)).
    final smooth = <(double, double)>[];
    var lo = 0, hi = 0;
    var sum = 0.0;
    for (var i = 0; i < pts.length; i++) {
      final d = pts[i].$1;
      while (hi < pts.length && pts[hi].$1 <= d + windowM) {
        sum += pts[hi].$2;
        hi++;
      }
      while (pts[lo].$1 < d - windowM) {
        sum -= pts[lo].$2;
        lo++;
      }
      smooth.add((d, sum / (hi - lo)));
    }

    // Si segue la cima (in salita) o il fondo (in discesa): un tratto
    // si conta per intero quando la pendenza si inverte di almeno [thresholdM].
    var gain = 0.0, loss = 0.0;
    var base = smooth.first.$2;
    var peak = base, trough = base;
    var minA = base, maxA = base;
    var dir = 0;
    for (final (_, a) in smooth) {
      if (a < minA) minA = a;
      if (a > maxA) maxA = a;
      switch (dir) {
        case 0:
          if (a - base >= thresholdM) {
            dir = 1;
            peak = a;
          } else if (base - a >= thresholdM) {
            dir = -1;
            trough = a;
          }
        case 1:
          if (a > peak) {
            peak = a;
          } else if (peak - a >= thresholdM) {
            gain += peak - base;
            base = peak;
            dir = -1;
            trough = a;
          }
        default:
          if (a < trough) {
            trough = a;
          } else if (a - trough >= thresholdM) {
            loss += base - trough;
            base = trough;
            dir = 1;
            peak = a;
          }
      }
    }
    if (dir == 1) gain += peak - base;
    if (dir == -1) loss += base - trough;
    return Elevation(gainM: gain, lossM: loss, minM: minA, maxM: maxA, profile: smooth);
  }
}
