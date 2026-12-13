import '../../core/geo/geo_math.dart';
import '../location/gps_sample.dart';

enum GpsVerdict { accepted, poorAccuracy, stale, jump }

/// Scarta i fix con accuratezza scarsa, quelli fuori ordine e i salti
/// fisicamente impossibili per un corridore.
class GpsFilter {
  GpsFilter({
    this.maxAccuracyM = 20,
    this.maxSpeedMps = 12,
    this.maxConsecutiveJumps = 5,
  });

  /// Oltre questa accuratezza (in metri) il punto è scartato.
  final double maxAccuracyM;

  /// Velocità oltre la quale uno spostamento è considerato un salto (~43 km/h).
  final double maxSpeedMps;

  /// Dopo N salti consecutivi si presume che l'errato fosse il punto di
  /// riferimento, e si riparte dal nuovo.
  final int maxConsecutiveJumps;

  GpsSample? _last;
  int _jumps = 0;

  GpsSample? get lastAccepted => _last;

  GpsVerdict check(GpsSample s) {
    if (s.accuracy.isNaN || s.accuracy > maxAccuracyM) {
      return GpsVerdict.poorAccuracy;
    }
    final last = _last;
    if (last != null) {
      final dtMs = s.timeMs - last.timeMs;
      if (dtMs <= 0) return GpsVerdict.stale;
      final d = haversineM(last.lat, last.lng, s.lat, s.lng);
      // Tolleranza: le due incertezze sommate non contano come movimento.
      final effective = d - (s.accuracy + last.accuracy) / 2;
      if (effective > 0 && effective / (dtMs / 1000) > maxSpeedMps) {
        _jumps++;
        if (_jumps < maxConsecutiveJumps) return GpsVerdict.jump;
      }
    }
    _jumps = 0;
    _last = s;
    return GpsVerdict.accepted;
  }

  void reset() {
    _last = null;
    _jumps = 0;
  }
}
