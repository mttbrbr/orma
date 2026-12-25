import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../../data/models/track_point.dart';

/// Cadenza attuale (passi al minuto) dai singoli passi, sugli ultimi ~10 s.
class CadenceMeter {
  static const windowMs = 10000;

  /// Senza passi da più di così si è fermi: la cadenza non vale più.
  static const staleMs = 4000;

  /// Sotto questo numero di passi la stima balla troppo.
  static const minSteps = 5;

  /// Istanti dei passi secondo il sensore (ms).
  final _steps = <int>[];
  int _lastArrivalMs = 0;

  /// [stepMs]: istante del passo per il sensore; [nowMs]: ora di arrivo.
  void add(int stepMs, int nowMs) {
    if (_steps.isNotEmpty && (stepMs < _steps.last || stepMs - _steps.last > staleMs)) {
      _steps.clear();
    }
    _steps
      ..add(stepMs)
      ..removeWhere((t) => stepMs - t > windowMs);
    _lastArrivalMs = nowMs;
  }

  int? value(int nowMs) {
    if (_steps.length < minSteps || nowMs - _lastArrivalMs > staleMs) return null;
    final span = _steps.last - _steps.first;
    return span <= 0 ? null : ((_steps.length - 1) * 60000 / span).round();
  }
}

/// Cadenza di una corsa salvata: media, massima e andamento.
@immutable
class CadenceStats {
  const CadenceStats({required this.avg, required this.max, required this.profile});

  final int avg;
  final int max;

  /// (distanza m, passi/min), per il grafico.
  final List<(double, double)> profile;

  /// null se la corsa non ha la cadenza.
  static CadenceStats? compute(List<TrackPoint> points) {
    final pts = points.where((p) => p.cadence != null).toList();
    if (pts.isEmpty) return null;
    var weighted = 0.0;
    var totalMs = 0;
    for (var i = 0; i + 1 < pts.length; i++) {
      // Ogni valore vale fino al punto successivo (tempo in movimento).
      final dt = pts[i + 1].movingMs - pts[i].movingMs;
      if (dt <= 0 || dt > 30000) continue;
      weighted += pts[i].cadence! * dt;
      totalMs += dt;
    }
    final values = pts.map((p) => p.cadence!);
    return CadenceStats(
      avg: (totalMs > 0 ? weighted / totalMs : values.reduce((a, b) => a + b) / pts.length).round(),
      max: values.reduce(math.max),
      profile: [for (final p in pts) (p.distanceM, p.cadence!.toDouble())],
    );
  }
}
