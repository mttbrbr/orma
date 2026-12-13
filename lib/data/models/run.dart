import 'package:meta/meta.dart';

import '../../core/coach/interval_workout.dart';
import 'split.dart';
import 'track_point.dart';

/// Riquadro geografico di una corsa (serve anche al futuro
/// riconoscimento dei percorsi simili).
@immutable
class GeoBounds {
  const GeoBounds({
    required this.minLat,
    required this.minLng,
    required this.maxLat,
    required this.maxLng,
  });

  static GeoBounds? of(Iterable<TrackPoint> points) {
    if (points.isEmpty) return null;
    var minLat = 90.0, minLng = 180.0, maxLat = -90.0, maxLng = -180.0;
    for (final p in points) {
      if (p.lat < minLat) minLat = p.lat;
      if (p.lat > maxLat) maxLat = p.lat;
      if (p.lng < minLng) minLng = p.lng;
      if (p.lng > maxLng) maxLng = p.lng;
    }
    return GeoBounds(minLat: minLat, minLng: minLng, maxLat: maxLat, maxLng: maxLng);
  }

  final double minLat;
  final double minLng;
  final double maxLat;
  final double maxLng;
}

/// Una corsa salvata. I [points] sono caricati solo quando servono
/// (dettaglio, confronto, esportazione).
@immutable
class Run {
  const Run({
    required this.id,
    required this.startedAt,
    required this.endedAt,
    required this.movingMs,
    required this.elapsedMs,
    required this.distanceM,
    required this.maxSpeed,
    required this.splits,
    required this.updatedAt,
    this.bounds,
    this.startLat,
    this.startLng,
    this.endLat,
    this.endLng,
    this.inProgress = false,
    this.syncedAt,
    this.remoteId,
    this.points,
    this.laps = const [],
    this.note,
    this.rpe,
    this.shoeId,
  });

  final String id;
  final DateTime startedAt;
  final DateTime endedAt;

  /// Tempo in movimento (pause escluse).
  final int movingMs;

  /// Tempo totale dall'avvio allo stop (pause incluse).
  final int elapsedMs;

  /// Distanza filtrata, in metri.
  final double distanceM;

  /// Velocità massima (Doppler mediata), in m/s.
  final double maxSpeed;

  final List<RunSplit> splits;

  final GeoBounds? bounds;
  final double? startLat;
  final double? startLng;
  final double? endLat;
  final double? endLng;

  /// true mentre la corsa è in registrazione (recupero dopo un crash).
  final bool inProgress;

  // --- Campi per la futura sincronizzazione (NocoDB) ---
  final DateTime updatedAt;
  final DateTime? syncedAt;
  final String? remoteId;

  final List<TrackPoint>? points;

  /// Ripetute di lavoro (allenamento a ripetute), vuoto per le corse normali.
  final List<IntervalLap> laps;

  /// Diario: nota libera, sforzo percepito (1–10) e scarpe usate.
  final String? note;
  final int? rpe;
  final String? shoeId;

  /// Ritmo medio in s/km, null se la distanza è troppo breve.
  double? get avgPaceSecPerKm =>
      distanceM < 10 ? null : movingMs / 1000 / (distanceM / 1000);

  /// Velocità media in m/s.
  double get avgSpeed => movingMs <= 0 ? 0 : distanceM / (movingMs / 1000);

  Run copyWith({
    DateTime? endedAt,
    int? movingMs,
    int? elapsedMs,
    double? distanceM,
    double? maxSpeed,
    List<RunSplit>? splits,
    GeoBounds? bounds,
    double? startLat,
    double? startLng,
    double? endLat,
    double? endLng,
    bool? inProgress,
    DateTime? updatedAt,
    List<TrackPoint>? points,
    List<IntervalLap>? laps,
    String? shoeId,
    String? remoteId,
    DateTime? syncedAt,
  }) =>
      Run(
        id: id,
        startedAt: startedAt,
        endedAt: endedAt ?? this.endedAt,
        movingMs: movingMs ?? this.movingMs,
        elapsedMs: elapsedMs ?? this.elapsedMs,
        distanceM: distanceM ?? this.distanceM,
        maxSpeed: maxSpeed ?? this.maxSpeed,
        splits: splits ?? this.splits,
        bounds: bounds ?? this.bounds,
        startLat: startLat ?? this.startLat,
        startLng: startLng ?? this.startLng,
        endLat: endLat ?? this.endLat,
        endLng: endLng ?? this.endLng,
        inProgress: inProgress ?? this.inProgress,
        updatedAt: updatedAt ?? this.updatedAt,
        syncedAt: syncedAt ?? this.syncedAt,
        remoteId: remoteId ?? this.remoteId,
        points: points ?? this.points,
        laps: laps ?? this.laps,
        note: note,
        rpe: rpe,
        shoeId: shoeId ?? this.shoeId,
      );
}
