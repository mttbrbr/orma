import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/coach/interval_tracker.dart';
import 'package:orma/core/coach/interval_workout.dart';

void main() {
  const workout = IntervalWorkout(
    repeats: 3,
    work: WorkoutStep(StepKind.distance, 400),
    recovery: WorkoutStep(StepKind.time, 60000),
    warmupMs: 120000,
    cooldownMs: 0,
  );

  test('le fasi in ordine, senza ultimo recupero', () {
    expect(
      workout.phases.map((p) => '${p.type.name}${p.index}'),
      ['warmup0', 'work1', 'recovery1', 'work2', 'recovery2', 'work3'],
    );
  });

  test('si salva e si rilegge', () {
    expect(IntervalWorkout.decode(workout.encode()), workout);
    expect(IntervalWorkout.decode('rotto'), const IntervalWorkout());
  });

  test('allenamento completo: fasi, ripetute con tempi e fine', () {
    final t = IntervalTracker(workout);
    final events = <IntervalEvent>[...t.start(0)];
    var d = 0.0;
    var now = 0;
    void go(double mps, int seconds, {bool paused = false}) {
      for (var s = 0; s < seconds; s++) {
        now += 1000;
        if (!paused) d += mps;
        events.addAll(t.update(distanceM: d, nowMs: now, paused: paused));
      }
    }

    go(2.5, 120); // riscaldamento 2'
    expect(t.status.phase.type, PhaseType.work);
    go(5, 80); // 400 m in 80 s
    expect(t.status.phase.type, PhaseType.recovery);
    go(0, 30); // fermo nel recupero: il tempo scorre lo stesso
    go(0, 20, paused: true); // pausa manuale: il tempo si ferma
    expect(t.status.phase.type, PhaseType.recovery);
    go(0, 30);
    expect(t.status.phase.type, PhaseType.work);
    go(4, 100);
    go(1, 60);
    go(5, 80);
    expect(t.isDone, isTrue);

    final started = events.whereType<PhaseStarted>().map((e) => e.phase.type).toList();
    expect(started, [
      PhaseType.warmup,
      PhaseType.work,
      PhaseType.recovery,
      PhaseType.work,
      PhaseType.recovery,
      PhaseType.work,
      PhaseType.done,
    ]);
    expect(t.laps.map((l) => l.durationMs), [80000, 100000, 80000]);
    expect(t.laps.first.paceSecPerKm, 200);
  });

  test('stato della fase: avanzamento e quanto manca', () {
    final t = IntervalTracker(const IntervalWorkout(repeats: 1, warmupMs: 0, cooldownMs: 0))..start(0);
    t.update(distanceM: 100, nowMs: 30000, paused: false);
    expect(t.status.phase.type, PhaseType.work);
    expect(t.status.remaining, 300);
    expect(t.status.progress, closeTo(0.25, 1e-9));
  });
}
