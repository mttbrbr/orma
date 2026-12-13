import 'package:orma/services/location/gps_sample.dart';

/// Generatore di fix sintetici: si muove verso nord a velocità variabile.
class GpsSim {
  GpsSim({this.lat = 45.0, this.lng = 9.0, DateTime? start})
      : t = start ?? DateTime.utc(2026, 12, 11, 7);

  static const metersPerDegLat = 111195.08;

  double lat;
  double lng;
  DateTime t;

  /// Avanza di [seconds] secondi a [speed] m/s e restituisce il fix.
  GpsSample step(double speed, {double accuracy = 5, double seconds = 1, double? doppler}) {
    t = t.add(Duration(milliseconds: (seconds * 1000).round()));
    lat += speed * seconds / metersPerDegLat;
    return GpsSample(
      time: t,
      lat: lat,
      lng: lng,
      accuracy: accuracy,
      speed: doppler ?? speed,
    );
  }

  int get ms => t.millisecondsSinceEpoch;
}
