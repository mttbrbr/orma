import 'dart:math' as math;

/// Raggio medio terrestre in metri.
const double earthRadiusM = 6371008.8;

double _rad(double deg) => deg * math.pi / 180;

/// Distanza in metri tra due coordinate (formula dell'emisenoverso).
double haversineM(double lat1, double lng1, double lat2, double lng2) {
  final dLat = _rad(lat2 - lat1);
  final dLng = _rad(lng2 - lng1);
  final a = math.pow(math.sin(dLat / 2), 2) +
      math.cos(_rad(lat1)) * math.cos(_rad(lat2)) * math.pow(math.sin(dLng / 2), 2);
  return 2 * earthRadiusM * math.asin(math.min(1, math.sqrt(a)));
}

/// Ritmo in secondi al km a partire da una velocità in m/s.
///
/// Restituisce null sotto ~1 km/h, dove il ritmo non ha senso.
double? paceFromSpeed(double? mps) {
  if (mps == null || mps.isNaN || mps < 0.3) return null;
  return 1000 / mps;
}
