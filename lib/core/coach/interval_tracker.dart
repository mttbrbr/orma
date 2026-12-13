import 'dart:math' as math;

import 'package:meta/meta.dart';

import 'interval_workout.dart';

/// Eventi delle ripetute.
sealed class IntervalEvent {
  const IntervalEvent();
}

/// Inizia una fase (riscaldamento, ripetuta, recupero, defaticamento) o
/// l'allenamento è finito ([phase] di tipo done).
class PhaseStarted extends IntervalEvent {
  const PhaseStarted(this.phase, {required this.repeats});
  final WorkoutPhase phase;
  final int repeats;
}

/// Finita una ripetuta di lavoro.
class LapCompleted extends IntervalEvent {
  const LapCompleted(this.lap);
  final IntervalLap lap;
}

/// Stato della fase in corso, per lo schermo.
@immutable
class IntervalStatus {
  const IntervalStatus({
    required this.phase,
    required this.repeats,
    required this.progress,
    required this.remaining,
  });

  final WorkoutPhase phase;
  final int repeats;

  /// Avanzamento della fase (0–1).
  final double progress;

  /// Metri o millisecondi che mancano alla fine della fase.
  final double remaining;
}

/// Segue l'allenamento a ripetute. Logica pura.
///
/// Le fasi a distanza usano la distanza filtrata; quelle a tempo il tempo
/// reale (non quello in movimento: durante il recupero spesso ci si ferma
/// e la pausa automatica fermerebbe il conteggio). Le pause manuali invece
/// fermano anche il tempo delle fasi.
class IntervalTracker {
  IntervalTracker(this.workout) : _phases = workout.phases;

  final IntervalWorkout workout;
  final List<WorkoutPhase> _phases;
  final laps = <IntervalLap>[];

  int _i = -1;
  int? _lastNowMs;
  int _activeMs = 0;
  double _phaseStartD = 0;
  int _phaseStartT = 0;
  double _lastD = 0;

  bool get isDone => _phases.isEmpty || _i >= _phases.length;

  /// Prima di start() vale la prima fase; dopo l'ultima, "finito".
  WorkoutPhase get _phase => isDone || _phases.isEmpty
      ? const WorkoutPhase(PhaseType.done, 0, WorkoutStep(StepKind.time, 0))
      : _phases[math.max(0, _i)];

  /// Da chiamare all'avvio della corsa.
  List<IntervalEvent> start(int nowMs) {
    _lastNowMs = nowMs;
    return _next(0);
  }

  /// [paused] = pausa manuale (il tempo delle fasi si ferma).
  List<IntervalEvent> update({required double distanceM, required int nowMs, required bool paused}) {
    if (_i < 0) return start(nowMs);
    final dt = nowMs - (_lastNowMs ?? nowMs);
    _lastNowMs = nowMs;
    if (!paused && dt > 0) _activeMs += math.min(dt, 10000);
    _lastD = math.max(_lastD, distanceM);
    if (isDone) return const [];
    final out = <IntervalEvent>[];
    // Più fasi possono chiudersi nello stesso aggiornamento solo in teoria
    // (fasi brevissime): si avanza finché la fase corrente non è finita.
    while (!isDone && _remaining() <= 0) {
      final p = _phase;
      if (p.type == PhaseType.work) {
        final lap = IntervalLap(
          index: p.index,
          distanceM: _lastD - _phaseStartD,
          durationMs: _activeMs - _phaseStartT,
        );
        laps.add(lap);
        out.add(LapCompleted(lap));
      }
      out.addAll(_next(_i + 1));
    }
    return out;
  }

  IntervalStatus get status {
    final p = _phase;
    final total = p.step.value;
    final remaining = isDone ? 0.0 : math.max(0.0, _remaining());
    return IntervalStatus(
      phase: p,
      repeats: workout.repeats,
      progress: total <= 0 ? 1 : (1 - remaining / total).clamp(0.0, 1.0),
      remaining: remaining,
    );
  }

  double _remaining() {
    final p = _phase;
    return switch (p.step.kind) {
      StepKind.distance => p.step.value - (_lastD - _phaseStartD),
      StepKind.time => p.step.value - (_activeMs - _phaseStartT),
    };
  }

  List<IntervalEvent> _next(int i) {
    _i = i;
    _phaseStartD = _lastD;
    _phaseStartT = _activeMs;
    return [PhaseStarted(_phase, repeats: workout.repeats)];
  }
}
