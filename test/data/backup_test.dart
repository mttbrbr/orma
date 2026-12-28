import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orma/data/db/orma_backup.dart';
import 'package:orma/data/db/orma_database.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/shoe.dart';
import 'package:orma/data/models/split.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/data/repositories/sqlite_run_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

Run _run(String id, {bool inProgress = false, int day = 1}) {
  final s = DateTime.utc(2026, 12, day, 7);
  return Run(
    id: id,
    startedAt: s,
    endedAt: s.add(const Duration(minutes: 30)),
    movingMs: 1800000,
    elapsedMs: 1850000,
    distanceM: 6000,
    maxSpeed: 4.2,
    splits: const [RunSplit(index: 1, distanceM: 1000, durationMs: 300000)],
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
  late Directory dir;
  final f = databaseFactoryFfi;

  setUpAll(sqfliteFfiInit);
  setUp(() => dir = Directory.systemTemp.createTempSync('orma_backup_test'));
  tearDown(() => dir.deleteSync(recursive: true));

  Future<(Database, SqliteRunRepository)> open(String name) async {
    final db = await OrmaDatabase.open(factory: f, path: p.join(dir.path, name));
    return (db, SqliteRunRepository(db, factory: f));
  }

  test('backup e ripristino su un telefono vuoto riportano tutte le corse con i punti', () async {
    final (db1, repo1) = await open('a.db');
    await repo1.upsertSummary(_run('r1'));
    await repo1.appendPoints('r1', 0, [_pt(0), _pt(1), _pt(2)]);
    await repo1.upsertSummary(_run('r2', day: 2));
    await repo1.upsertShoe(Shoe(id: 's1', name: 'Pegasus', createdAt: DateTime.utc(2026)));
    await repo1.updateRunMeta('r1', shoeId: 's1', rpe: 5);
    final backup = p.join(dir.path, 'backup.db');
    await repo1.backupTo(backup);
    await db1.close();

    final (db2, repo2) = await open('b.db');
    expect(await repo2.restoreFrom(backup), 2);
    expect((await repo2.listShoes()).single.shoe.name, 'Pegasus');
    expect((await repo2.getRun('r1'))!.shoeId, 's1');
    final r1 = await repo2.getRun('r1');
    expect(r1!.points, hasLength(3));
    expect(r1.distanceM, 6000);
    expect((await repo2.listRuns()).map((r) => r.id), ['r2', 'r1']);
    await db2.close();
  });

  test('il ripristino unisce: non duplica né modifica le corse già presenti', () async {
    final (db1, repo1) = await open('a.db');
    await repo1.upsertSummary(_run('r1'));
    await repo1.upsertSummary(_run('r2', day: 2));
    await repo1.upsertSummary(_run('live', inProgress: true, day: 3));
    final backup = p.join(dir.path, 'backup.db');
    await repo1.backupTo(backup);
    await db1.close();

    final (db2, repo2) = await open('b.db');
    await repo2.upsertSummary(_run('r1').copyWith(distanceM: 7777));
    await repo2.upsertSummary(_run('r3', day: 4));
    expect(await repo2.restoreFrom(backup), 1);
    expect(await repo2.restoreFrom(backup), 0);
    final runs = await repo2.listRuns();
    expect(runs.map((r) => r.id).toSet(), {'r1', 'r2', 'r3'});
    expect(runs.firstWhere((r) => r.id == 'r1').distanceM, 7777);
    expect(await repo2.findInProgress(), isNull);
    await db2.close();
  });

  test('aggiornamento del PC: aggiunge le nuove, porta le modifiche, non cancella', () async {
    final (phone, repo1) = await open('phone.db');
    await repo1.upsertSummary(_run('r1'));
    await repo1.appendPoints('r1', 0, [_pt(0), _pt(1), _pt(2)]);
    await repo1.upsertSummary(_run('r2', day: 2));
    await repo1.appendPoints('r2', 0, [_pt(0), _pt(1)]);
    await repo1.upsertShoe(Shoe(id: 's1', name: 'Pegasus', createdAt: DateTime.utc(2026)));
    final backup = p.join(dir.path, 'backup.db');
    await repo1.backupTo(backup);

    final (pc, repo2) = await open('pc.db');
    var u = await repo2.updateFrom(backup);
    expect((u.added, u.updated, u.missing.join(',')), (2, 0, ''));
    u = await repo2.updateFrom(backup);
    expect((u.added, u.updated, u.missing.join(',')), (0, 0, ''));

    // Sul telefono: una nota, una scarpa rinominata, una corsa in più, una
    // cancellata e una ancora in registrazione.
    await repo1.updateRunMeta('r1', note: 'vento', rpe: 7, shoeId: 's1');
    await repo1.upsertShoe(Shoe(id: 's1', name: 'Pegasus 41', createdAt: DateTime.utc(2026)));
    await repo1.upsertSummary(_run('r3', day: 3));
    await repo1.upsertSummary(_run('live', inProgress: true, day: 4));
    await repo1.deleteRun('r2');
    await repo1.backupTo(backup);
    await phone.close();

    u = await repo2.updateFrom(backup);
    expect((u.added, u.updated, u.missing.join(',')), (1, 1, 'r2'));
    final r1 = (await repo2.getRun('r1'))!;
    expect((r1.note, r1.rpe, r1.shoeId), ('vento', 7, 's1'));
    expect(r1.points, hasLength(3));
    expect((await repo2.listShoes()).single.shoe.name, 'Pegasus 41');
    expect((await repo2.getRun('r2'))!.points, hasLength(2));
    expect((await repo2.listRuns()).map((r) => r.id), ['r3', 'r2', 'r1']);
    expect(await repo2.findInProgress(), isNull);
    await pc.close();
  });

  test('aggiornamento del PC: un backup più vecchio non riporta indietro le corse', () async {
    final (phone, repo1) = await open('phone.db');
    await repo1.upsertSummary(_run('r1'));
    final old = p.join(dir.path, 'old.db');
    await repo1.backupTo(old);
    await repo1.updateRunMeta('r1', note: 'nuova');
    final recent = p.join(dir.path, 'recent.db');
    await repo1.backupTo(recent);
    await phone.close();

    final (pc, repo2) = await open('pc.db');
    await repo2.updateFrom(recent);
    final u = await repo2.updateFrom(old);
    expect((u.added, u.updated), (0, 0));
    expect((await repo2.getRun('r1'))!.note, 'nuova');
    await pc.close();
  });

  test('il file di backup non viene modificato dal ripristino', () async {
    final (db1, repo1) = await open('a.db');
    await repo1.upsertSummary(_run('r1'));
    final backup = p.join(dir.path, 'backup.db');
    await repo1.backupTo(backup);
    await db1.close();
    final bytes = File(backup).readAsBytesSync();

    final (db2, repo2) = await open('b.db');
    await repo2.restoreFrom(backup);
    await db2.close();
    expect(File(backup).readAsBytesSync(), bytes);
  });

  test('un file che non è un backup di Orma viene rifiutato', () async {
    final junk = File(p.join(dir.path, 'junk.db'))..writeAsStringSync('ciao');
    final other = p.join(dir.path, 'other.db');
    final odb = await f.openDatabase(other);
    await odb.execute('CREATE TABLE x (a)');
    await odb.close();

    final (db, repo) = await open('b.db');
    await expectLater(repo.restoreFrom(junk.path), throwsA(isA<BackupFormatException>()));
    await expectLater(repo.restoreFrom(other), throwsA(isA<BackupFormatException>()));
    expect(await repo.listRuns(), isEmpty);
    await db.close();
  });

  test('riaprire il database (aggiornamento app) conserva le corse', () async {
    final path = p.join(dir.path, 'orma.db');
    var db = await OrmaDatabase.open(factory: f, path: path);
    var repo = SqliteRunRepository(db);
    await repo.upsertSummary(_run('r1'));
    await repo.appendPoints('r1', 0, [_pt(0), _pt(1)]);
    await db.close();

    db = await OrmaDatabase.open(factory: f, path: path);
    repo = SqliteRunRepository(db);
    expect(await db.getVersion(), OrmaDatabase.version);
    expect((await repo.getRun('r1'))!.points, hasLength(2));
    await db.close();
  });
}
