import 'dart:convert';
import 'dart:math' as math;

import 'package:meta/meta.dart';

/// Come si misura una fase: a distanza (metri) o a tempo (ms).
enum StepKind { distance, time }

@immutable
class WorkoutStep {
  const WorkoutStep(this.kind, this.value);

  final StepKind kind;

  /// Metri o millisecondi.
  final double value;

  Map<String, Object> toJson() => {'k': kind.name, 'v': value};

  static WorkoutStep fromJson(Map<String, Object?> m) => WorkoutStep(
        StepKind.values.firstWhere((k) => k.name == m['k'], orElse: () => StepKind.time),
        (m['v']! as num).toDouble(),
      );

  @override
  bool operator ==(Object other) => other is WorkoutStep && other.kind == kind && other.value == value;

  @override
  int get hashCode => Object.hash(kind, value);
}

/// Allenamento a ripetute: riscaldamento, N × (lavoro + recupero),
/// defaticamento. Riscaldamento e defaticamento sono a tempo (0 = niente).
@immutable
class IntervalWorkout {
  const IntervalWorkout({
    this.repeats = 6,
    this.work = const WorkoutStep(StepKind.distance, 400),
    this.recovery = const WorkoutStep(StepKind.time, 90000),
    this.warmupMs = 10 * 60000,
    this.cooldownMs = 5 * 60000,
  });

  final int repeats;
  final WorkoutStep work;
  final WorkoutStep recovery;
  final int warmupMs;
  final int cooldownMs;

  /// Fasi in ordine (l'ultimo recupero si salta).
  List<WorkoutPhase> get phases => [
        if (warmupMs > 0) WorkoutPhase(PhaseType.warmup, 0, WorkoutStep(StepKind.time, warmupMs.toDouble())),
        for (var i = 1; i <= repeats; i++) ...[
          WorkoutPhase(PhaseType.work, i, work),
          if (i < repeats) WorkoutPhase(PhaseType.recovery, i, recovery),
        ],
        if (cooldownMs > 0) WorkoutPhase(PhaseType.cooldown, 0, WorkoutStep(StepKind.time, cooldownMs.toDouble())),
      ];

  IntervalWorkout copyWith({
    int? repeats,
    WorkoutStep? work,
    WorkoutStep? recovery,
    int? warmupMs,
    int? cooldownMs,
  }) =>
      IntervalWorkout(
        repeats: repeats ?? this.repeats,
        work: work ?? this.work,
        recovery: recovery ?? this.recovery,
        warmupMs: warmupMs ?? this.warmupMs,
        cooldownMs: cooldownMs ?? this.cooldownMs,
      );

  String encode() => jsonEncode({
        'n': repeats,
        'w': work.toJson(),
        'r': recovery.toJson(),
        'wu': warmupMs,
        'cd': cooldownMs,
      });

  static IntervalWorkout decode(String? s) {
    if (s == null || s.isEmpty) return const IntervalWorkout();
    try {
      final m = (jsonDecode(s) as Map).cast<String, Object?>();
      return IntervalWorkout(
        repeats: math.max(1, m['n']! as int),
        work: WorkoutStep.fromJson((m['w']! as Map).cast()),
        recovery: WorkoutStep.fromJson((m['r']! as Map).cast()),
        warmupMs: m['wu']! as int,
        cooldownMs: m['cd']! as int,
      );
    } catch (_) {
      return const IntervalWorkout();
    }
  }

  @override
  bool operator ==(Object other) =>
      other is IntervalWorkout &&
      other.repeats == repeats &&
      other.work == work &&
      other.recovery == recovery &&
      other.warmupMs == warmupMs &&
      other.cooldownMs == cooldownMs;

  @override
  int get hashCode => Object.hash(repeats, work, recovery, warmupMs, cooldownMs);
}

enum PhaseType { warmup, work, recovery, cooldown, done }

@immutable
class WorkoutPhase {
  const WorkoutPhase(this.type, this.index, this.step);
  final PhaseType type;

  /// Numero della ripetuta (1…N) per lavoro e recupero.
  final int index;
  final WorkoutStep step;
}

/// Risultato di una ripetuta di lavoro.
@immutable
class IntervalLap {
  const IntervalLap({required this.index, required this.distanceM, required this.durationMs});

  final int index;
  final double distanceM;
  final int durationMs;

  double? get paceSecPerKm => distanceM < 20 ? null : durationMs / distanceM;

  Map<String, Object> toJson() => {'i': index, 'd': distanceM, 'ms': durationMs};

  static IntervalLap fromJson(Map<String, Object?> m) => IntervalLap(
        index: m['i']! as int,
        distanceM: (m['d']! as num).toDouble(),
        durationMs: m['ms']! as int,
      );

  @override
  bool operator ==(Object other) =>
      other is IntervalLap && other.index == index && other.distanceM == distanceM && other.durationMs == durationMs;

  @override
  int get hashCode => Object.hash(index, distanceM, durationMs);
}
