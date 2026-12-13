import 'run_plan.dart';

/// Cose da dire o segnalare durante la corsa.
sealed class CoachEvent {
  const CoachEvent();
}

/// Avviso periodico a distanza (es. ogni 500 m o 2 km, non ogni km:
/// quello lo dà il parziale).
class DistanceAlert extends CoachEvent {
  const DistanceAlert({required this.distanceM, required this.movingMs, required this.intervalPaceSecPerKm});
  final double distanceM;
  final int movingMs;
  final double intervalPaceSecPerKm;
}

/// Avviso periodico a tempo (ogni 5 o 10 minuti).
class TimeAlert extends CoachEvent {
  const TimeAlert({required this.distanceM, required this.movingMs, required this.avgPaceSecPerKm});
  final double distanceM;
  final int movingMs;
  final double? avgPaceSecPerKm;
}

class GoalHalfway extends CoachEvent {
  const GoalHalfway();
}

class GoalReached extends CoachEvent {
  const GoalReached();
}

/// Ritmo fuori dalla fascia bersaglio da un po'.
class PaceOutOfRange extends CoachEvent {
  const PaceOutOfRange({required this.tooSlow, required this.paceSecPerKm});
  final bool tooSlow;
  final double paceSecPerKm;
}

/// Decide quando parlare. Logica pura: riceve distanza, tempo in movimento
/// e velocità mediata, restituisce gli eventi.
class RunCoach {
  RunCoach({required this.plan, required this.interval, double distanceM = 0, int movingMs = 0}) {
    // Ripresa di una corsa recuperata: nessun avviso arretrato.
    _lastAlertD = _floorTo(distanceM, interval.meters);
    _lastAlertT = interval.ms == null ? 0 : movingMs - movingMs % interval.ms!;
    _lastAlertDT = movingMs;
    final p = plan.progress(distanceM, movingMs);
    _halfDone = p != null && p >= 0.5;
    _goalDone = p != null && p >= 1;
  }

  final RunPlan plan;
  final VoiceInterval interval;

  /// Fuori fascia per almeno questo tempo prima di avvisare.
  static const paceGraceMs = 20000;

  /// Dopo un avviso sul ritmo, silenzio per questo tempo.
  static const paceCooldownMs = 60000;

  /// Nei primi metri il ritmo non è ancora stabile.
  static const paceWarmupM = 200.0;

  late double _lastAlertD;
  int _lastAlertDT = 0;
  late int _lastAlertT;
  late bool _halfDone;
  late bool _goalDone;
  int? _outSince;
  bool? _outSlow;
  int _silentUntil = 0;

  static double _floorTo(double v, double? step) => step == null ? 0 : v - v % step;

  /// [speedMps] è la velocità mediata (null in pausa o senza dati).
  List<CoachEvent> update({required double distanceM, required int movingMs, double? speedMps}) {
    final out = <CoachEvent>[];

    final stepM = interval.meters;
    if (stepM != null && interval != VoiceInterval.km1 && distanceM >= _lastAlertD + stepM) {
      final dD = distanceM - _lastAlertD;
      final dT = movingMs - _lastAlertDT;
      _lastAlertD = _floorTo(distanceM, stepM);
      _lastAlertDT = movingMs;
      out.add(DistanceAlert(
        distanceM: _lastAlertD,
        movingMs: movingMs,
        intervalPaceSecPerKm: dD > 0 ? dT / dD : 0,
      ));
    }
    final stepT = interval.ms;
    if (stepT != null && movingMs >= _lastAlertT + stepT) {
      _lastAlertT = movingMs - movingMs % stepT;
      _lastAlertDT = movingMs;
      out.add(TimeAlert(
        distanceM: distanceM,
        movingMs: movingMs,
        avgPaceSecPerKm: distanceM >= 50 ? movingMs / distanceM : null,
      ));
    }

    final p = plan.progress(distanceM, movingMs);
    if (p != null) {
      if (!_halfDone && p >= 0.5 && p < 1) {
        _halfDone = true;
        out.add(const GoalHalfway());
      }
      if (!_goalDone && p >= 1) {
        _halfDone = _goalDone = true;
        out.add(const GoalReached());
      }
    }

    if (plan.targetPace) out.addAll(_checkPace(distanceM, movingMs, speedMps));
    return out;
  }

  List<CoachEvent> _checkPace(double distanceM, int movingMs, double? speedMps) {
    if (speedMps == null || speedMps < 0.5 || distanceM < paceWarmupM) {
      _outSince = null;
      return const [];
    }
    final pace = 1000 / speedMps;
    final slow = pace > plan.paceMaxSec;
    final fast = pace < plan.paceMinSec;
    if (!slow && !fast) {
      _outSince = null;
      return const [];
    }
    if (_outSince == null || _outSlow != slow) {
      _outSince = movingMs;
      _outSlow = slow;
    }
    if (movingMs - _outSince! < paceGraceMs || movingMs < _silentUntil) return const [];
    _silentUntil = movingMs + paceCooldownMs;
    _outSince = movingMs;
    return [PaceOutOfRange(tooSlow: slow, paceSecPerKm: pace)];
  }
}
