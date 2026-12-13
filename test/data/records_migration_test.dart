import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orma/data/db/orma_database.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/split.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/data/repositories/sqlite_run_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Schema della versione 1, com'era sui telefoni prima della migrazione.
Future<void> _createV1(DatabaseFactory f, String path) async {
  final db = await f.openDatabase(path, options: OpenDatabaseOptions(version: 1, onCreate: (db, _) async {
    await db.execute('''
      CREATE TABLE runs (
        id TEXT PRIMARY KEY, started_at INTEGER NOT NULL, ended_at INTEGER NOT NULL,
        moving_ms INTEGER NOT NULL, elapsed_ms INTEGER NOT NULL, distance_m REAL NOT NULL,
        max_speed REAL NOT NULL, splits TEXT NOT NULL,
        start_lat REAL, start_lng REAL, end_lat REAL, end_lng REAL,
        min_lat REAL, min_lng REAL, max_lat REAL, max_lng REAL,
        in_progress INTEGER NOT NULL DEFAULT 0, updated_at INTEGER NOT NULL,
        synced_at INTEGER, remote_id TEXT)''');
    await db.execute('CREATE INDEX runs_started_at ON runs (started_at DESC)');
    await db.execute('''
      CREATE TABLE points (
        run_id TEXT NOT NULL REFERENCES runs (id) ON DELETE CASCADE,
        seq INTEGER NOT NULL, t INTEGER NOT NULL, lat REAL NOT NULL, lng REAL NOT NULL,
        alt REAL, spd REAL, acc REAL NOT NULL, seg INTEGER NOT NULL, mt INTEGER NOT NULL,
        d REAL NOT NULL, PRIMARY KEY (run_id, seq))''');
  }));
  // Corsa senza traccia (bug del REPLACE) con 6 parziali: 5:00, 4:40, 4:50, 5:10, 4:30, 5:00.
  const splits = '[{"i":1,"d":1000,"ms":300000},{"i":2,"d":1000,"ms":280000},'
      '{"i":3,"d":1000,"ms":290000},{"i":4,"d":1000,"ms":310000},'
      '{"i":5,"d":1000,"ms":270000},{"i":6,"d":1000,"ms":300000}]';
  await db.insert('runs', {
    'id': 'old', 'started_at': 0, 'ended_at': 1, 'moving_ms': 1750000, 'elapsed_ms': 1750000,
    'distance_m': 6000.0, 'max_speed': 4.0, 'splits': splits, 'updated_at': 0,
  });
  await db.close();
}

Run _run(String id, double distanceM) => Run(
      id: id,
      startedAt: DateTime.utc(2026, 12, 10),
      endedAt: DateTime.utc(2026, 12, 10, 1),
      movingMs: 1000,
      elapsedMs: 1000,
      distanceM: distanceM,
      maxSpeed: 4,
      splits: const [],
      updatedAt: DateTime.utc(2026, 12, 10),
    );

void main() {
  late Directory dir;
  final f = databaseFactoryFfi;
  setUpAll(sqfliteFfiInit);
  setUp(() => dir = Directory.systemTemp.createTempSync('orma_mig'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('il formato dei parziali nel test corrisponde a quello dell\'app', () {
    expect(
      const RunSplit(index: 1, distanceM: 1000, durationMs: 300000).toJson(),
      {'i': 1, 'd': 1000.0, 'ms': 300000},
    );
  });

  test('migrazione v1 → attuale: le corse restano e si salva una copia prima', () async {
    await f.setDatabasesPath(dir.path);
    await _createV1(f, p.join(dir.path, OrmaDatabase.fileName));

    final db = await OrmaDatabase.open(factory: f);
    expect(await db.getVersion(), OrmaDatabase.version);
    expect(File(p.join(dir.path, 'orma-pre-v1.db')).existsSync(), isTrue);
    final repo = SqliteRunRepository(db, factory: f);
    final runs = await repo.listRuns();
    expect(runs.single.distanceM, 6000);
    expect(runs.single.splits, hasLength(6));

    // Senza traccia, i record vengono dai parziali.
    final rec = await repo.personalRecords();
    expect(rec.bestMs[1000], 270000);
    expect(rec.bestMs[5000], 280000 + 290000 + 310000 + 270000 + 300000);
    expect(rec.longest!.id, 'old');
    await db.close();
  });

  test('record dalla traccia; aggiornare o eliminare una corsa li ricalcola', () async {
    final db = await OrmaDatabase.open(factory: f, path: p.join(dir.path, 'x.db'));
    final repo = SqliteRunRepository(db, factory: f);
    final pts = [
      for (var i = 0; i <= 400; i++)
        TrackPoint(
          time: DateTime.utc(2026, 12, 10).add(Duration(seconds: i)),
          lat: 45, lng: 9, accuracy: 4, segment: 0,
          movingMs: i * 1000, distanceM: i * 4.0, // 4 m/s → 1 km in 250 s
        ),
    ];
    await repo.upsertSummary(_run('a', 1600));
    await repo.appendPoints('a', 0, pts);
    await repo.upsertSummary(_run('a', 1600));
    expect((await repo.personalRecords()).bestMs, {1000: 250000});

    // Una corsa più lenta non cambia il record.
    await repo.upsertSummary(_run('b', 2000));
    await repo.appendPoints('b', 0, [
      for (final p in pts) TrackPoint(time: p.time, lat: 45, lng: 9, accuracy: 4, segment: 0,
          movingMs: p.movingMs * 2, distanceM: p.distanceM),
    ]);
    await repo.upsertSummary(_run('b', 2000));
    var rec = await repo.personalRecords();
    expect(rec.efforts.single.runId, 'a');
    expect(rec.longest!.id, 'b');

    await repo.deleteRun('a');
    rec = await repo.personalRecords();
    expect(rec.efforts.single.runId, 'b');
    expect(rec.bestMs[1000], 500000);
    await db.close();
  });
}
