import 'package:meta/meta.dart';

/// Un punto GPS accettato dal filtro e registrato nella traccia.
@immutable
class TrackPoint {
  const TrackPoint({
    required this.time,
    required this.lat,
    required this.lng,
    required this.accuracy,
    required this.segment,
    required this.movingMs,
    required this.distanceM,
    this.altitude,
    this.speed,
    this.heartRate,
    this.cadence,
  });

  factory TrackPoint.fromMap(Map<String, Object?> m) => TrackPoint(
        time: DateTime.fromMillisecondsSinceEpoch(m['t']! as int, isUtc: true),
        lat: (m['lat']! as num).toDouble(),
        lng: (m['lng']! as num).toDouble(),
        altitude: (m['alt'] as num?)?.toDouble(),
        speed: (m['spd'] as num?)?.toDouble(),
        accuracy: (m['acc']! as num).toDouble(),
        segment: m['seg']! as int,
        movingMs: m['mt']! as int,
        distanceM: (m['d']! as num).toDouble(),
        heartRate: m['hr'] as int?,
        cadence: m['cad'] as int?,
      );

  /// Ora del fix GPS (UTC).
  final DateTime time;
  final double lat;
  final double lng;

  /// Altitudine in metri (se disponibile).
  final double? altitude;

  /// Velocità Doppler del GPS in m/s (null se non disponibile).
  final double? speed;

  /// Accuratezza orizzontale stimata, in metri.
  final double accuracy;

  /// Indice del tratto: aumenta a ogni ripresa dopo una pausa.
  final int segment;

  /// Tempo in movimento (pause escluse) al momento del punto, in ms.
  final int movingMs;

  /// Distanza filtrata cumulativa al momento del punto, in metri.
  final double distanceM;

  /// Battito dalla fascia cardio (bpm), se collegata.
  final int? heartRate;

  /// Cadenza in passi al minuto (null da fermi o senza sensore).
  final int? cadence;

  Map<String, Object?> toMap(String runId, int seq) => {
        'run_id': runId,
        'seq': seq,
        't': time.millisecondsSinceEpoch,
        'lat': lat,
        'lng': lng,
        'alt': altitude,
        'spd': speed,
        'acc': accuracy,
        'seg': segment,
        'mt': movingMs,
        'd': distanceM,
        'hr': heartRate,
        'cad': cadence,
      };
}
