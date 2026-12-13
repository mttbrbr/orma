import 'package:flutter_test/flutter_test.dart';
import 'package:orma/services/recording/auto_pause.dart';
import 'package:orma/services/recording/run_session.dart';

import 'sim.dart';

void main() {
  RunSession newSession(GpsSim sim, {bool autoPause = true}) => RunSession(
        id: 'r',
        startedAt: sim.t,
        nowMs: sim.ms,
        autoPauseEnabled: autoPause,
      );

  test('corsa regolare: distanza, ritmo, parziali', () {
    final sim = GpsSim();
    final s = newSession(sim);
    // 2,2 km a 4 m/s (4'10"/km).
    for (var i = 0; i < 550; i++) {
      s.onSample(sim.step(4), sim.ms);
    }
    expect(s.distanceM, closeTo(2196, 5));
    expect(s.movingMs(sim.ms), 550000);
    expect(s.currentSpeed, closeTo(4, 1e-9));
    expect(s.avgPace(sim.ms), closeTo(250, 1));
    expect(s.completedSplits.length, 2);
    for (final split in s.completedSplits) {
      expect(split.paceSecPerKm, closeTo(250, 1.5));
    }
    final run = s.toRun(now: sim.t, nowMs: sim.ms, inProgress: false);
    expect(run.splits.length, 3);
    expect(run.splits.last.isPartial, isTrue);
    expect(run.maxSpeed, closeTo(4, 1e-9));
    expect(run.bounds, isNotNull);
  });

  test('il ritmo attuale usa la media Doppler su ~12 s', () {
    final sim = GpsSim();
    final s = newSession(sim);
    for (var i = 0; i < 30; i++) {
      s.onSample(sim.step(3), sim.ms);
    }
    for (var i = 0; i < 6; i++) {
      s.onSample(sim.step(5), sim.ms);
    }
    // ~13 campioni nella finestra: 7 a 3 m/s e 6 a 5 m/s.
    expect(s.currentSpeed, closeTo((7 * 3 + 6 * 5) / 13, 0.05));
  });

  test('i punti con accuratezza scarsa non entrano nella media né nella distanza', () {
    final sim = GpsSim();
    final s = newSession(sim);
    for (var i = 0; i < 20; i++) {
      s.onSample(sim.step(3), sim.ms);
    }
    final before = s.distanceM;
    final r = s.onSample(sim.step(3, accuracy: 50, doppler: 20), sim.ms);
    expect(r.pointAdded, isFalse);
    expect(s.distanceM, before);
    expect(s.currentSpeed, closeTo(3, 1e-9));
  });

  test('da fermi il tremolio del GPS non accumula distanza', () {
    final sim = GpsSim();
    final s = newSession(sim, autoPause: false);
    s.onSample(sim.step(0), sim.ms);
    for (var i = 0; i < 60; i++) {
      // ±2 m di rumore, Doppler quasi nullo.
      final jitter = (i.isEven ? 2 : -2) / GpsSim.metersPerDegLat;
      sim.lat += jitter;
      s.onSample(sim.step(0, doppler: 0.1), sim.ms);
    }
    expect(s.distanceM, lessThan(1));
  });

  test('pausa automatica: toglie il tempo da fermo e riparte', () {
    final sim = GpsSim();
    final s = newSession(sim);
    for (var i = 0; i < 100; i++) {
      s.onSample(sim.step(3), sim.ms);
    }
    expect(s.movingMs(sim.ms), 100000);

    AutoPauseEvent? ev;
    for (var i = 0; i < 8 && ev == null; i++) {
      ev = s.onSample(sim.step(0, doppler: 0), sim.ms).autoPause;
    }
    expect(ev, isA<AutoPaused>());
    expect(s.status, RunStatus.autoPaused);
    // I secondi da fermo prima della pausa non contano (resta solo il
    // secondo in cui ha rallentato).
    expect(s.movingMs(sim.ms), 101000);

    // 30 s fermo.
    for (var i = 0; i < 30; i++) {
      s.onSample(sim.step(0, doppler: 0), sim.ms);
    }
    expect(s.movingMs(sim.ms), 101000);

    // Riparte.
    for (var i = 0; i < 3; i++) {
      s.onSample(sim.step(3), sim.ms);
    }
    expect(s.status, RunStatus.running);
    // I 2 s di ripartenza vengono riaggiunti...
    expect(s.movingMs(sim.ms), 103000);
    // ...e anche la loro distanza.
    // 99 intervalli da 3 m prima della pausa.
    expect(s.distanceM, closeTo(297 + 9, 1));
  });

  test('pausa manuale: nuovo tratto, la distanza in pausa non conta', () {
    final sim = GpsSim();
    final s = newSession(sim);
    for (var i = 0; i < 10; i++) {
      s.onSample(sim.step(3), sim.ms);
    }
    s.pause(sim.ms);
    for (var i = 0; i < 20; i++) {
      s.onSample(sim.step(1.2), sim.ms); // cammina 24 m in pausa
    }
    expect(s.movingMs(sim.ms), 10000);
    s.resume(sim.ms);
    for (var i = 0; i < 10; i++) {
      s.onSample(sim.step(3), sim.ms);
    }
    expect(s.distanceM, closeTo(27 + 27, 1));
    expect(s.points.map((p) => p.segment).toSet(), {0, 1});
    expect(s.movingMs(sim.ms), 20000);
  });

  test('disattivare la pausa automatica in pausa automatica fa ripartire', () {
    final sim = GpsSim();
    final s = newSession(sim);
    for (var i = 0; i < 10; i++) {
      s.onSample(sim.step(0, doppler: 0), sim.ms);
    }
    expect(s.status, RunStatus.autoPaused);
    s.setAutoPause(false, sim.ms);
    expect(s.status, RunStatus.running);
  });

  test('ripristino dopo la chiusura dell\'app', () {
    final sim = GpsSim();
    final s = newSession(sim);
    for (var i = 0; i < 300; i++) {
      s.onSample(sim.step(4), sim.ms);
    }
    final saved = s
        .toRun(now: sim.t, nowMs: sim.ms, inProgress: true)
        .copyWith(points: s.points.toList());

    final r = RunSession.restore(saved);
    expect(r.status, RunStatus.paused);
    expect(r.distanceM, s.distanceM);
    expect(r.completedSplits, s.completedSplits);
    r.resume(sim.ms);
    for (var i = 0; i < 100; i++) {
      r.onSample(sim.step(4), sim.ms);
    }
    expect(r.movingMs(sim.ms), 400000);
    expect(r.completedSplits.length, 1);
    expect(r.points.last.segment, 1);
  });
}
