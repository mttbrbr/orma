import 'package:meta/meta.dart';

/// Un fix GPS grezzo, indipendente da geolocator (così la logica di
/// registrazione si può testare con dati sintetici).
@immutable
class GpsSample {
  const GpsSample({
    required this.time,
    required this.lat,
    required this.lng,
    required this.accuracy,
    this.altitude,
    this.speed,
    this.speedAccuracy,
  });

  final DateTime time;
  final double lat;
  final double lng;

  /// Accuratezza orizzontale in metri.
  final double accuracy;
  final double? altitude;

  /// Velocità Doppler in m/s; null o negativa se non disponibile.
  final double? speed;
  final double? speedAccuracy;

  int get timeMs => time.millisecondsSinceEpoch;

  bool get hasDopplerSpeed => speed != null && !speed!.isNaN && speed! >= 0;
}
