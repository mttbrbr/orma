import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/coach/interval_workout.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/services/heart_rate/heart_rate_monitor.dart';
import 'package:orma/services/heart_rate/heart_rate_source.dart';
import 'package:orma/services/recording/run_recorder.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fakes.dart';
import 'sim.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ProviderContainer c;
  late FakeHeartRateSource hr;
  late FakeRunRepository repo;
  late FakeLocationSource gps;
  late DateTime now;

  Future<void> setUpWith(Map<String, Object> prefsValues) async {
    SharedPreferences.setMockInitialValues({'voice_enabled': false, 'language': 'it', ...prefsValues});
    final prefs = await SharedPreferences.getInstance();
    hr = FakeHeartRateSource();
    repo = FakeRunRepository();
    gps = FakeLocationSource();
    now = DateTime.utc(2026, 12, 11, 7);
    c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        runRepositoryProvider.overrideWithValue(repo),
        locationSourceProvider.overrideWithValue(gps),
        clockProvider.overrideWithValue(() => now),
        heartRateClockProvider.overrideWithValue(() => now),
        heartRateSourceProvider.overrideWithValue(hr),
      ],
    );
    c.listen(heartRateProvider, (_, _) {});
    await pumpEventQueue();
  }

  tearDown(() => c.dispose());

  test('senza fascia associata non si collega', () async {
    await setUpWith({});
    expect(hr.connected, isEmpty);
    expect(c.read(heartRateProvider).paired, isFalse);
  });

  test('si collega alla fascia associata; letture fresche, vecchie o senza contatto', () async {
    await setUpWith({'hr_device_id': 'AA:BB', 'hr_device_name': 'Polar H10'});
    expect(hr.connected, ['AA:BB']);
    final m = c.read(heartRateProvider.notifier);

    hr.controller!.add(const HrConnectionChanged(connected: true));
    hr.emit(142);
    await pumpEventQueue();
    expect(c.read(heartRateProvider).connected, isTrue);
    expect(m.freshBpm, 142);

    hr.emit(0, contact: false);
    await pumpEventQueue();
    expect(m.freshBpm, 142);

    now = now.add(const Duration(seconds: 6));
    expect(m.freshBpm, isNull);
  });

  test('dimenticare la fascia la scollega', () async {
    await setUpWith({'hr_device_id': 'AA:BB', 'hr_device_name': 'Polar H10'});
    await c.read(settingsProvider.notifier).update((s) => s.copyWith(hrDeviceId: '', hrDeviceName: ''));
    await pumpEventQueue();
    expect(hr.connected, isEmpty);
    expect(c.read(heartRateProvider).paired, isFalse);
  });

  test('il battito finisce nei punti della corsa', () async {
    await setUpWith({'hr_device_id': 'AA:BB', 'hr_device_name': 'Coospo H6'});
    final rec = c.read(runRecorderProvider.notifier);
    await rec.start();
    hr.controller!.add(const HrConnectionChanged(connected: true));
    final sim = GpsSim(start: now);
    for (var i = 0; i < 10; i++) {
      final s = sim.step(3);
      now = s.time;
      hr.emit(130 + i);
      await pumpEventQueue();
      gps.controller.add(s);
      await pumpEventQueue();
    }
    final id = await rec.stop();
    final pts = repo.points[id]!;
    expect(pts.first.heartRate, 130);
    expect(pts.last.heartRate, 139);
  });

  test('ripetute: le ripetute di lavoro finiscono nella corsa salvata', () async {
    await setUpWith({
      'plan_intervals_on': true,
      'plan_workout': '{"n":2,"w":{"k":"distance","v":30.0},"r":{"k":"time","v":5000.0},"wu":0,"cd":0}',
    });
    final rec = c.read(runRecorderProvider.notifier);
    await rec.start();
    final sim = GpsSim(start: now);
    for (var i = 0; i < 40; i++) {
      final s = sim.step(3);
      now = s.time;
      gps.controller.add(s);
      await pumpEventQueue();
    }
    expect(c.read(runRecorderProvider).interval!.phase.type, PhaseType.done);
    final id = await rec.stop();
    final laps = repo.runs[id]!.laps;
    expect(laps, hasLength(2));
    expect(laps.first.index, 1);
    expect(laps.first.distanceM, greaterThanOrEqualTo(30));
  });
}
