import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/coach/run_coach.dart';
import 'package:orma/core/coach/run_plan.dart';

/// Corre a [mps] per [seconds] secondi, un aggiornamento al secondo.
List<CoachEvent> _run(RunCoach c, {required double mps, required int seconds, int fromS = 0, double fromM = 0}) {
  final out = <CoachEvent>[];
  for (var s = 1; s <= seconds; s++) {
    out.addAll(c.update(distanceM: fromM + mps * s, movingMs: (fromS + s) * 1000, speedMps: mps));
  }
  return out;
}

void main() {
  test('ogni 500 m con il ritmo dell\'ultimo tratto', () {
    final c = RunCoach(plan: const RunPlan(), interval: VoiceInterval.km05);
    final e = _run(c, mps: 2.5, seconds: 800).whereType<DistanceAlert>().toList();
    expect(e.map((a) => a.distanceM), [500, 1000, 1500, 2000]);
    expect(e.first.intervalPaceSecPerKm, closeTo(400, 1)); // 2,5 m/s = 6'40"/km
  });

  test('ogni km: nessun avviso dal coach (lo dà il parziale)', () {
    final c = RunCoach(plan: const RunPlan(), interval: VoiceInterval.km1);
    expect(_run(c, mps: 3, seconds: 1000), isEmpty);
  });

  test('ogni 5 minuti con distanza e ritmo medio', () {
    final c = RunCoach(plan: const RunPlan(), interval: VoiceInterval.min5);
    final e = _run(c, mps: 3, seconds: 900).whereType<TimeAlert>().toList();
    expect(e.map((a) => a.movingMs), [300000, 600000, 900000]);
    expect(e.first.distanceM, 900);
  });

  test('obiettivo a distanza: metà e traguardo una volta sola', () {
    final c = RunCoach(
      plan: const RunPlan(goal: GoalKind.distance, goalDistanceM: 3000),
      interval: VoiceInterval.km1,
    );
    final e = _run(c, mps: 3, seconds: 1200);
    expect(e.whereType<GoalHalfway>(), hasLength(1));
    expect(e.whereType<GoalReached>(), hasLength(1));
  });

  test('ripresa di una corsa recuperata: niente avvisi arretrati', () {
    final c = RunCoach(
      plan: const RunPlan(goal: GoalKind.time, goalTimeMs: 600000),
      interval: VoiceInterval.km05,
      distanceM: 2100,
      movingMs: 400000,
    );
    final e = c.update(distanceM: 2110, movingMs: 403000, speedMps: 3);
    expect(e, isEmpty);
  });

  group('ritmo bersaglio 5\'00"–5\'30"', () {
    const plan = RunPlan(targetPace: true, paceMinSec: 300, paceMaxSec: 330);

    test('dentro la fascia: silenzio', () {
      final c = RunCoach(plan: plan, interval: VoiceInterval.km1);
      expect(_run(c, mps: 1000 / 315, seconds: 600), isEmpty);
    });

    test('troppo lento per 20 s: un avviso, poi silenzio per un minuto', () {
      final c = RunCoach(plan: plan, interval: VoiceInterval.km1);
      final e = _run(c, mps: 1000 / 380, seconds: 200).whereType<PaceOutOfRange>().toList();
      // Riscaldamento 200 m (~76 s), poi 20 s di tolleranza, poi ogni 60 s.
      expect(e, hasLength(2));
      expect(e.first.tooSlow, isTrue);
    });

    test('troppo veloce', () {
      final c = RunCoach(plan: plan, interval: VoiceInterval.km1);
      final e = _run(c, mps: 1000 / 260, seconds: 120).whereType<PaceOutOfRange>().toList();
      expect(e.single.tooSlow, isFalse);
    });

    test('uscite brevi dalla fascia non contano', () {
      final c = RunCoach(plan: plan, interval: VoiceInterval.km1);
      final out = <CoachEvent>[];
      var d = 0.0;
      for (var s = 1; s <= 600; s++) {
        final mps = (s ~/ 15).isEven ? 1000 / 315 : 1000 / 380; // 15 s dentro, 15 s fuori
        d += mps;
        out.addAll(c.update(distanceM: d, movingMs: s * 1000, speedMps: mps));
      }
      expect(out, isEmpty);
    });
  });
}
