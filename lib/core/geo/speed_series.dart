import '../../data/models/track_point.dart';
import 'speed_smoother.dart';

/// Campione per i grafici di velocità.
typedef SpeedSample = ({double distanceM, int movingMs, double speed});

/// Serie di velocità mediata (stessa media mobile usata in corsa) a
/// partire dai punti salvati. La media riparte a ogni nuovo tratto.
List<SpeedSample> speedSeriesFromPoints(
  List<TrackPoint> points, {
  Duration window = const Duration(seconds: 12),
}) {
  final smoother = SpeedSmoother(window: window);
  final out = <SpeedSample>[];
  int? segment;
  TrackPoint? prev;
  for (final p in points) {
    if (p.segment != segment) {
      smoother.reset();
      segment = p.segment;
      prev = null;
    }
    final v = p.speed ?? _derived(prev, p);
    if (v != null) smoother.add(p.time.millisecondsSinceEpoch, v);
    final avg = smoother.value;
    if (avg != null) {
      out.add((distanceM: p.distanceM, movingMs: p.movingMs, speed: avg));
    }
    prev = p;
  }
  return out;
}

double? _derived(TrackPoint? a, TrackPoint b) {
  if (a == null) return null;
  final dt = (b.movingMs - a.movingMs) / 1000;
  if (dt <= 0) return null;
  return (b.distanceM - a.distanceM) / dt;
}

/// Velocità massima: media su 5 s, per non farsi ingannare dai picchi.
double maxSpeedFromPoints(List<TrackPoint> points) {
  var max = 0.0;
  for (final s in speedSeriesFromPoints(points, window: const Duration(seconds: 5))) {
    if (s.speed > max) max = s.speed;
  }
  return max;
}
