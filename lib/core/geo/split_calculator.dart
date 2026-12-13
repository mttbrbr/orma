import '../../data/models/split.dart';
import '../../data/models/track_point.dart';

/// Calcola i parziali per km dalla distanza filtrata e dal tempo in
/// movimento, interpolando l'istante esatto in cui si supera ogni km.
class SplitTracker {
  SplitTracker({this.splitLengthM = 1000});

  final double splitLengthM;
  final List<RunSplit> _splits = [];
  int _lastCrossMs = 0;
  double? _prevDist;
  int? _prevMs;

  List<RunSplit> get splits => List.unmodifiable(_splits);

  /// Tempo in movimento all'ultimo km completato.
  int get lastCrossMs => _lastCrossMs;

  /// Registra un nuovo stato (distanza cumulativa, tempo in movimento).
  /// Restituisce i parziali completati da questo aggiornamento.
  List<RunSplit> add(double distanceM, int movingMs) {
    final prevDist = _prevDist;
    final prevMs = _prevMs;
    _prevDist = distanceM;
    _prevMs = movingMs;
    if (prevDist == null || prevMs == null || distanceM <= prevDist) {
      return const [];
    }
    final completed = <RunSplit>[];
    var nextKm = _splits.length + 1;
    while (distanceM >= nextKm * splitLengthM) {
      final target = nextKm * splitLengthM;
      final f = (target - prevDist) / (distanceM - prevDist);
      final crossMs = (prevMs + f.clamp(0.0, 1.0) * (movingMs - prevMs)).round();
      final split = RunSplit(
        index: nextKm,
        distanceM: splitLengthM,
        durationMs: crossMs - _lastCrossMs,
      );
      _splits.add(split);
      completed.add(split);
      _lastCrossMs = crossMs;
      nextKm++;
    }
    return completed;
  }

  /// Parziali finali, con l'ultimo tratto incompleto se lungo almeno
  /// [minPartialM].
  List<RunSplit> finish(
    double totalDistanceM,
    int totalMovingMs, {
    double minPartialM = 50,
  }) {
    final rest = totalDistanceM - _splits.length * splitLengthM;
    return [
      ..._splits,
      if (rest >= minPartialM)
        RunSplit(
          index: _splits.length + 1,
          distanceM: rest,
          durationMs: totalMovingMs - _lastCrossMs,
        ),
    ];
  }

  /// Parziali di una traccia già registrata.
  static List<RunSplit> fromPoints(
    List<TrackPoint> points, {
    required double totalDistanceM,
    required int totalMovingMs,
    double splitLengthM = 1000,
  }) {
    final t = SplitTracker(splitLengthM: splitLengthM)..add(0, 0);
    for (final p in points) {
      t.add(p.distanceM, p.movingMs);
    }
    return t.finish(totalDistanceM, totalMovingMs);
  }
}
