import 'package:meta/meta.dart';

import 'interval_workout.dart';

/// Ogni quanto parlano gli avvisi vocali.
enum VoiceInterval { km05, km1, km2, min5, min10 }

extension VoiceIntervalX on VoiceInterval {
  /// Metri tra un avviso e l'altro (null se a tempo).
  double? get meters => switch (this) {
        VoiceInterval.km05 => 500,
        VoiceInterval.km1 => 1000,
        VoiceInterval.km2 => 2000,
        _ => null,
      };

  /// Millisecondi tra un avviso e l'altro (null se a distanza).
  int? get ms => switch (this) {
        VoiceInterval.min5 => 5 * 60000,
        VoiceInterval.min10 => 10 * 60000,
        _ => null,
      };
}

enum GoalKind { none, distance, time }

/// Obiettivo e ritmo bersaglio della corsa (si ricordano tra una corsa e
/// l'altra).
@immutable
class RunPlan {
  const RunPlan({
    this.goal = GoalKind.none,
    this.goalDistanceM = 5000,
    this.goalTimeMs = 30 * 60000,
    this.targetPace = false,
    this.paceMinSec = 320,
    this.paceMaxSec = 340,
    this.intervalsOn = false,
    this.workout = const IntervalWorkout(),
  });

  final GoalKind goal;
  final double goalDistanceM;
  final int goalTimeMs;

  /// Avvisa se il ritmo esce dalla fascia [paceMinSec]–[paceMaxSec] (s/km).
  final bool targetPace;
  final int paceMinSec;
  final int paceMaxSec;

  /// Allenamento a ripetute: se attivo, obiettivo, ritmo bersaglio e avvisi
  /// periodici tacciono.
  final bool intervalsOn;
  final IntervalWorkout workout;

  bool get isEmpty => goal == GoalKind.none && !targetPace && !intervalsOn;

  /// Avanzamento verso l'obiettivo (0–1), null se nessun obiettivo.
  double? progress(double distanceM, int movingMs) => intervalsOn ? null : switch (goal) {
        GoalKind.none => null,
        GoalKind.distance => (distanceM / goalDistanceM).clamp(0.0, 1.0),
        GoalKind.time => (movingMs / goalTimeMs).clamp(0.0, 1.0),
      };

  RunPlan copyWith({
    GoalKind? goal,
    double? goalDistanceM,
    int? goalTimeMs,
    bool? targetPace,
    int? paceMinSec,
    int? paceMaxSec,
    bool? intervalsOn,
    IntervalWorkout? workout,
  }) =>
      RunPlan(
        goal: goal ?? this.goal,
        goalDistanceM: goalDistanceM ?? this.goalDistanceM,
        goalTimeMs: goalTimeMs ?? this.goalTimeMs,
        targetPace: targetPace ?? this.targetPace,
        paceMinSec: paceMinSec ?? this.paceMinSec,
        paceMaxSec: paceMaxSec ?? this.paceMaxSec,
        intervalsOn: intervalsOn ?? this.intervalsOn,
        workout: workout ?? this.workout,
      );

  @override
  bool operator ==(Object other) =>
      other is RunPlan &&
      other.goal == goal &&
      other.goalDistanceM == goalDistanceM &&
      other.goalTimeMs == goalTimeMs &&
      other.targetPace == targetPace &&
      other.paceMinSec == paceMinSec &&
      other.paceMaxSec == paceMaxSec &&
      other.intervalsOn == intervalsOn &&
      other.workout == workout;

  @override
  int get hashCode =>
      Object.hash(goal, goalDistanceM, goalTimeMs, targetPace, paceMinSec, paceMaxSec, intervalsOn, workout);
}
