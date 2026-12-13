import 'package:meta/meta.dart';

/// Un punto letto da un file (GPX, TCX, FIT).
@immutable
class ImportedPoint {
  const ImportedPoint({
    required this.time,
    required this.lat,
    required this.lng,
    this.altitude,
    this.heartRate,
  });

  final DateTime time;
  final double lat;
  final double lng;
  final double? altitude;
  final int? heartRate;
}

/// Traccia letta da un file, punti in ordine di tempo.
@immutable
class ImportedTrack {
  const ImportedTrack(this.points, {this.sport});

  final List<ImportedPoint> points;

  /// Sport dichiarato nel file, se c'è ("running", "cycling"…).
  final String? sport;

  bool get isEmpty => points.length < 2;
}

class ImportFormatException implements Exception {
  const ImportFormatException(this.message);
  final String message;
  @override
  String toString() => 'ImportFormatException: $message';
}
