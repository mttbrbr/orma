import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/services/location/gps_hub.dart';
import 'package:orma/services/recording/run_recorder.dart';
import 'package:orma/services/recording/run_session.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes.dart';
import 'sim.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer c;
  late FakeRunRepository repo;
  late FakeLocationSource gps;
  late DateTime now;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'voice_enabled': false, 'language': 'it'});
    final prefs = await SharedPreferences.getInstance();
    repo = FakeRunRepository();
    gps = FakeLocationSource();
    now = DateTime.utc(2026, 12, 11, 7);
    c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        runRepositoryProvider.overrideWithValue(repo),
        locationSourceProvider.overrideWithValue(gps),
        clockProvider.overrideWithValue(() => now),
      ],
    );
  });

  tearDown(() => c.dispose());

  Future<void> feed(GpsSim sim, int n, double speed) async {
    for (var i = 0; i < n; i++) {
      final s = sim.step(speed);
      now = s.time;
      gps.controller.add(s);
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('start → campioni → pausa → stop salva la corsa e spegne il GPS', () async {
    final rec = c.read(runRecorderProvider.notifier);
    await rec.start();
    expect(c.read(gpsHubProvider).mode, GpsMode.recording);
    expect(repo.runs.values.single.inProgress, isTrue);

    await feed(GpsSim(start: now), 30, 3);
    expect(c.read(runRecorderProvider).points.length, 30);

    rec.pause();
    expect(c.read(runRecorderProvider).status, RunStatus.paused);

    final id = await rec.stop();
    expect(id, isNotNull);
    expect(c.read(runRecorderProvider).isActive, isFalse);
    expect(c.read(gpsHubProvider).mode, GpsMode.off);
    final run = repo.runs[id]!;
    expect(run.inProgress, isFalse);
    expect(run.movingMs, 30000);
    expect(repo.points[id]!.length, 30);
  });

  test('stop senza punti non salva nulla', () async {
    final rec = c.read(runRecorderProvider.notifier);
    await rec.start();
    expect(await rec.stop(), isNull);
    expect(repo.runs, isEmpty);
  });

  test('corsa recuperata salvata senza riaccendere il GPS', () async {
    final rec = c.read(runRecorderProvider.notifier);
    await rec.start();
    await feed(GpsSim(start: now), 10, 3);
    // Simula la chiusura: salvataggio periodico, poi il processo muore.
    rec.pause();
    await Future<void>.delayed(Duration.zero);
    final saved = (await repo.findInProgress())!;
    expect(saved.points!.length, 10);

    final c2 = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(c.read(sharedPreferencesProvider)),
        runRepositoryProvider.overrideWithValue(repo),
        locationSourceProvider.overrideWithValue(FakeLocationSource()),
      ],
    );
    addTearDown(c2.dispose);
    final id = await c2.read(runRecorderProvider.notifier).finalizeRecovered(saved);
    expect(id, saved.id);
    expect(repo.runs[id]!.inProgress, isFalse);
    expect(c2.read(gpsHubProvider).mode, GpsMode.off);
  });
}
