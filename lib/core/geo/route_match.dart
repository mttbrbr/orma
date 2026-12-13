import 'dart:math' as math;

import '../../data/models/run.dart';
import '../../data/models/track_point.dart';
import 'geo_math.dart';

/// Riconosce le corse fatte sullo stesso percorso (stesso verso).
abstract final class RouteMatch {
  /// Partenza e arrivo devono essere entro questa distanza.
  static const endpointToleranceM = 200.0;

  /// Differenza di distanza ammessa (frazione).
  static const distanceTolerance = 0.15;

  /// Scarto medio massimo tra le due tracce ricampionate.
  static const meanDeviationM = 60.0;

  static const _samples = 50;

  /// Gradi di latitudine corrispondenti a [endpointToleranceM] (per il
  /// filtro grossolano nel database).
  static double get latDegTolerance => endpointToleranceM / 111195;

  static double lngDegTolerance(double lat) =>
      endpointToleranceM / (111195 * math.max(0.1, math.cos(lat * math.pi / 180)));

  /// Confronto sul riepilogo: partenza, arrivo e distanza.
  static bool summariesMatch(Run a, Run b) {
    if (a.startLat == null || b.startLat == null || a.endLat == null || b.endLat == null) {
      return false;
    }
    final longer = math.max(a.distanceM, b.distanceM);
    if (longer <= 0 || (a.distanceM - b.distanceM).abs() / longer > distanceTolerance) return false;
    return haversineM(a.startLat!, a.startLng!, b.startLat!, b.startLng!) <= endpointToleranceM &&
        haversineM(a.endLat!, a.endLng!, b.endLat!, b.endLng!) <= endpointToleranceM;
  }

  /// Confronto completo. Se una delle due corse non ha la traccia basta il
  /// riepilogo.
  static bool matches(Run a, Run b) {
    if (!summariesMatch(a, b)) return false;
    final pa = a.points ?? const [];
    final pb = b.points ?? const [];
    if (pa.length < 2 || pb.length < 2) return true;
    return meanDeviation(pa, pb) <= meanDeviationM;
  }

  /// Distanza media tra punti corrispondenti delle due tracce, ricampionate
  /// a uguali frazioni della distanza percorsa.
  static double meanDeviation(List<TrackPoint> a, List<TrackPoint> b) {
    final ra = resample(a, _samples);
    final rb = resample(b, _samples);
    var sum = 0.0;
    for (var i = 0; i < _samples; i++) {
      sum += haversineM(ra[i].$1, ra[i].$2, rb[i].$1, rb[i].$2);
    }
    return sum / _samples;
  }

  /// [n] posizioni (lat, lng) equidistanti lungo la traccia.
  static List<(double, double)> resample(List<TrackPoint> pts, int n) {
    final total = pts.last.distanceM - pts.first.distanceM;
    final out = <(double, double)>[];
    var j = 0;
    for (var k = 0; k < n; k++) {
      final target = pts.first.distanceM + total * k / (n - 1);
      while (j + 1 < pts.length - 1 && pts[j + 1].distanceM < target) {
        j++;
      }
      final p0 = pts[j];
      final p1 = pts[math.min(j + 1, pts.length - 1)];
      final span = p1.distanceM - p0.distanceM;
      final t = span > 0 ? ((target - p0.distanceM) / span).clamp(0.0, 1.0) : 0.0;
      out.add((p0.lat + (p1.lat - p0.lat) * t, p0.lng + (p1.lng - p0.lng) * t));
    }
    return out;
  }
}
