import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/coach/interval_workout.dart';
import 'package:orma/data/db/orma_database.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/shoe.dart';
import 'package:orma/data/models/split.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/data/repositories/sqlite_run_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Run _run(String id, {bool inProgress = false, DateTime? start}) {
  final s = start ?? DateTime.utc(2026, 12, 1, 7);
  return Run(
    id: id,
    startedAt: s,
    endedAt: s.add(const Duration(minutes: 30)),
    movingMs: 1800000,
    elapsedMs: 1850000,
    distanceM: 6000,
    maxSpeed: 4.2,
    splits: const [RunSplit(index: 1, distanceM: 1000, durationMs: 300000)],
    bounds: const GeoBounds(minLat: 45, minLng: 9, maxLat: 45.1, maxLng: 9.1),
    startLat: 45,
    startLng: 9,
    inProgress: inProgress,
    updatedAt: s,
  );
}

TrackPoint _pt(int i) => TrackPoint(
      time: DateTime.utc(2026, 12, 1, 7).add(Duration(seconds: i)),
      lat: 45 + i * 1e-4,
      lng: 9,
      altitude: 120,
      speed: 3,
      accuracy: 4,
      segment: 0,
      movingMs: i * 1000,
      distanceM: i * 3.0,
    );

void main() {
  late SqliteRunRepository repo;
  late Database db;

  setUp(() async {
    sqfliteFfiInit();
    db = await OrmaDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
    repo = SqliteRunRepository(db);
  });

  tearDown(() async {
    await repo.dispose();
    await db.close();
  });

  test('salva e rilegge riepilogo e punti', () async {
    await repo.upsertSummary(_run('a'));
    await repo.appendPoints('a', 0, [_pt(0), _pt(1)]);
    await repo.appendPoints('a', 2, [_pt(2)]);

    final r = (await repo.getRun('a'))!;
    expect(r.distanceM, 6000);
    expect(r.splits.single.durationMs, 300000);
    expect(r.bounds!.maxLat, 45.1);
    expect(r.points!.length, 3);
    expect(r.points![2].distanceM, 6);
    expect(r.points![1].speed, 3);
  });

  test('lista esclude le corse in corso, ordinate dalla più recente', () async {
    await repo.upsertSummary(_run('old', start: DateTime.utc(2026, 1, 1)));
    await repo.upsertSummary(_run('new', start: DateTime.utc(2026, 6, 1)));
    await repo.upsertSummary(_run('live', inProgress: true));
    expect((await repo.listRuns()).map((r) => r.id), ['new', 'old']);
    expect((await repo.findInProgress())!.id, 'live');
  });

  test('elimina anche i punti (cascade) e notifica', () async {
    await repo.upsertSummary(_run('a'));
    await repo.appendPoints('a', 0, [_pt(0)]);
    final notified = expectLater(repo.changes, emits(null));
    await repo.deleteRun('a');
    await notified;
    expect(await repo.getRun('a'), isNull);
    await repo.upsertSummary(_run('a'));
    expect((await repo.getRun('a'))!.points, isEmpty);
  });

  test('corse da sincronizzare', () async {
    await repo.upsertSummary(_run('a'));
    expect((await repo.listUnsynced()).length, 1);
    await repo.markSynced('a', remoteId: '42', at: DateTime.utc(2027));
    expect(await repo.listUnsynced(), isEmpty);
  });

  test('aggiornare il riepilogo (salvataggio ogni 10 s) non cancella i punti', () async {
    await repo.upsertSummary(_run('a', inProgress: true));
    await repo.appendPoints('a', 0, [_pt(0), _pt(1)]);
    await repo.upsertSummary(_run('a', inProgress: true));
    await repo.appendPoints('a', 2, [_pt(2)]);
    await repo.upsertSummary(_run('a'));
    final run = await repo.getRun('a');
    expect(run!.inProgress, isFalse);
    expect(run.points, hasLength(3));
  });

  test('battito e cadenza dei punti vengono salvati e riletti', () async {
    await repo.upsertSummary(_run('a'));
    await repo.appendPoints('a', 0, [_pt(0).copyWithSensors(hr: 150, cadence: 176)]);
    final p = (await repo.getRun('a'))!.points!.single;
    expect(p.heartRate, 150);
    expect(p.cadence, 176);
  });

  test('corse simili: stesso percorso sì, altro percorso no', () async {
    Run at(String id, double lat, double distanceM, int day) => _run(id, start: DateTime.utc(2026, 12, day, 7))
        .copyWith(startLat: lat, startLng: 9, endLat: lat, endLng: 9, distanceM: distanceM);
    await repo.upsertSummary(at('a', 45, 6000, 1));
    await repo.upsertSummary(at('b', 45.0005, 6200, 2)); // 55 m più a nord
    await repo.upsertSummary(at('c', 45.01, 6000, 3)); // 1 km più a nord
    await repo.upsertSummary(at('d', 45, 9000, 4)); // più lunga
    expect((await repo.similarRuns('a')).map((r) => r.id), ['b']);
    expect((await repo.similarRuns('c')), isEmpty);
  });


  test('le ripetute vengono salvate e rilette', () async {
    const laps = [
      IntervalLap(index: 1, distanceM: 400, durationMs: 88000),
      IntervalLap(index: 2, distanceM: 402.5, durationMs: 86000),
    ];
    await repo.upsertSummary(_run('a').copyWith(laps: laps));
    expect((await repo.getRun('a'))!.laps, laps);
    expect((await repo.listRuns()).single.laps, laps);
  });


  test('diario e scarpe: km per paio, il riepilogo resta intatto', () async {
    await repo.upsertSummary(_run('a'));
    await repo.upsertSummary(_run('b', start: DateTime.utc(2026, 12, 2, 7)));
    await repo.upsertShoe(Shoe(id: 's1', name: 'Pegasus', startKm: 100, limitKm: 110, createdAt: DateTime.utc(2026)));
    await repo.updateRunMeta('a', note: '  gambe pesanti ', rpe: 7, shoeId: 's1');
    await repo.updateRunMeta('b', shoeId: 's1');
    final a = (await repo.getRun('a'))!;
    expect(a.note, 'gambe pesanti');
    expect(a.rpe, 7);
    expect(a.distanceM, 6000);
    final shoes = await repo.listShoes();
    expect(shoes.single.runs, 2);
    expect(shoes.single.totalKm, 112);
    expect(shoes.single.worn, isTrue);

    // Togliere nota e scarpe.
    await repo.updateRunMeta('a');
    expect((await repo.getRun('a'))!.note, isNull);
    expect((await repo.listShoes()).single.runs, 1);
  });

}

extension on TrackPoint {
  TrackPoint copyWithSensors({int? hr, int? cadence}) => TrackPoint(
        time: time,
        lat: lat,
        lng: lng,
        accuracy: accuracy,
        segment: segment,
        movingMs: movingMs,
        distanceM: distanceM,
        heartRate: hr,
        cadence: cadence,
      );
}
