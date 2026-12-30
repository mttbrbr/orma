import 'dart:async';
import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../core/coach/interval_workout.dart';
import '../../core/geo/route_match.dart';
import '../../core/stats/best_efforts.dart';
import '../db/orma_backup.dart';
import '../models/personal_record.dart';
import '../models/run.dart';
import '../models/shoe.dart';
import '../models/split.dart';
import '../models/track_point.dart';
import 'run_repository.dart';

class SqliteRunRepository implements RunRepository {
  /// [factory] serve solo nei test (sqflite_common_ffi).
  SqliteRunRepository(this._db, {this._factory});

  final Database _db;
  final DatabaseFactory? _factory;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  void _notify() => _changes.add(null);

  Future<void> dispose() => _changes.close();

  @override
  Future<List<Run>> listRuns() async {
    final rows = await _db.query(
      'runs',
      where: 'in_progress = 0',
      orderBy: 'started_at DESC',
    );
    return rows.map(_runFromRow).toList();
  }

  @override
  Future<Run?> getRun(String id, {bool withPoints = true}) async {
    final rows = await _db.query('runs', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final run = _runFromRow(rows.first);
    if (!withPoints) return run;
    return run.copyWith(points: await _points(id));
  }

  Future<List<TrackPoint>> _points(String runId) async {
    final rows = await _db.query(
      'points',
      where: 'run_id = ?',
      whereArgs: [runId],
      orderBy: 'seq',
    );
    return rows.map(TrackPoint.fromMap).toList(growable: false);
  }

  @override
  Future<void> upsertSummary(Run run) async {
    // Niente INSERT OR REPLACE: il REPLACE cancella la riga e, con le
    // foreign key attive, porta via a cascata tutti i punti della corsa.
    final row = _runToRow(run);
    await _db.transaction((txn) async {
      final updated = await txn.update('runs', row, where: 'id = ?', whereArgs: [run.id]);
      if (updated == 0) await txn.insert('runs', row);
    });
    if (!run.inProgress) _notify();
  }

  @override
  Future<void> appendPoints(String runId, int firstSeq, List<TrackPoint> points) async {
    if (points.isEmpty) return;
    final batch = _db.batch();
    for (var i = 0; i < points.length; i++) {
      batch.insert(
        'points',
        points[i].toMap(runId, firstSeq + i),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  @override
  Future<Run?> findInProgress() async {
    final rows = await _db.query(
      'runs',
      where: 'in_progress = 1',
      orderBy: 'started_at DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final run = _runFromRow(rows.first);
    return run.copyWith(points: await _points(run.id));
  }

  @override
  Future<void> deleteRun(String id) async {
    await _db.transaction((txn) async {
      // Una registrazione scartata non è mai arrivata su NocoDB.
      await txn.rawInsert(
        'INSERT OR REPLACE INTO deletions (run_id, deleted_at) '
        'SELECT id, ? FROM runs WHERE id = ? AND in_progress = 0',
        [DateTime.now().millisecondsSinceEpoch, id],
      );
      await txn.delete('runs', where: 'id = ?', whereArgs: [id]);
    });
    _notify();
  }

  @override
  Future<List<String>> listDeleted() async {
    // Una corsa ripristinata da un backup non è più eliminata.
    final rows = await _db.rawQuery(
      'SELECT run_id FROM deletions WHERE run_id NOT IN (SELECT id FROM runs) ORDER BY deleted_at',
    );
    return [for (final r in rows) r['run_id']! as String];
  }

  @override
  Future<void> forgetDeleted(String id) => _db.delete('deletions', where: 'run_id = ?', whereArgs: [id]);

  @override
  Future<void> importRun(Run run) async {
    await _db.transaction((txn) async {
      await txn.delete('runs', where: 'id = ?', whereArgs: [run.id]);
      await txn.insert('runs', _runToRow(run));
      final batch = txn.batch();
      for (final (i, p) in (run.points ?? const <TrackPoint>[]).indexed) {
        batch.insert('points', p.toMap(run.id, i));
      }
      await batch.commit(noResult: true);
    });
    _notify();
  }

  @override
  Future<void> setRemoteId(String id, String? remoteId) =>
      _db.update('runs', {'remote_id': remoteId}, where: 'id = ?', whereArgs: [id]);

  @override
  Future<List<Run>> listUnsynced() async {
    final rows = await _db.query(
      'runs',
      where: 'in_progress = 0 AND (synced_at IS NULL OR synced_at < updated_at)',
      orderBy: 'started_at',
    );
    return rows.map(_runFromRow).toList();
  }

  @override
  Future<void> markSynced(String id, {required String remoteId, required DateTime at}) =>
      _db.update(
        'runs',
        {'remote_id': remoteId, 'synced_at': at.millisecondsSinceEpoch},
        where: 'id = ?',
        whereArgs: [id],
      );

  @override
  Future<List<Run>> similarRuns(String runId) async {
    final run = await getRun(runId);
    if (run == null || run.startLat == null) return const [];
    final dLat = RouteMatch.latDegTolerance;
    final dLng = RouteMatch.lngDegTolerance(run.startLat!);
    const tol = RouteMatch.distanceTolerance;
    final rows = await _db.query(
      'runs',
      where: 'in_progress = 0 AND id != ? '
          'AND start_lat BETWEEN ? AND ? AND start_lng BETWEEN ? AND ? '
          'AND distance_m BETWEEN ? AND ?',
      whereArgs: [
        runId,
        run.startLat! - dLat,
        run.startLat! + dLat,
        run.startLng! - dLng,
        run.startLng! + dLng,
        run.distanceM * (1 - tol),
        run.distanceM / (1 - tol),
      ],
      orderBy: 'started_at DESC',
    );
    final out = <Run>[];
    for (final row in rows) {
      final other = _runFromRow(row);
      if (!RouteMatch.summariesMatch(run, other)) continue;
      final full = other.copyWith(points: await _points(other.id));
      if (RouteMatch.matches(run, full)) out.add(other);
    }
    return out;
  }

  @override
  Future<PersonalRecords> personalRecords() async {
    await _computeMissingEfforts();
    final rows = await _db.rawQuery('''
      SELECT e.distance_m, e.ms, r.id, r.started_at
      FROM efforts e JOIN runs r ON r.id = e.run_id
      WHERE r.in_progress = 0
      ORDER BY e.distance_m, e.ms, r.started_at''');
    final efforts = <PersonalRecord>[];
    for (final m in rows) {
      final d = m['distance_m']! as int;
      if (efforts.isNotEmpty && efforts.last.distanceM == d) continue;
      efforts.add(PersonalRecord(
        distanceM: d,
        ms: m['ms']! as int,
        runId: m['id']! as String,
        startedAt: DateTime.fromMillisecondsSinceEpoch(m['started_at']! as int, isUtc: true),
      ));
    }
    final longest = await _db.query(
      'runs',
      where: 'in_progress = 0 AND distance_m > 0',
      orderBy: 'distance_m DESC',
      limit: 1,
    );
    return PersonalRecords(
      efforts: efforts,
      longest: longest.isEmpty ? null : _runFromRow(longest.first),
    );
  }

  /// Calcola i migliori tempi delle corse che non li hanno ancora (corse
  /// nuove, importate, ripristinate o aggiornate).
  Future<void> _computeMissingEfforts() async {
    final rows = await _db.query('runs', where: 'in_progress = 0 AND efforts_done = 0');
    for (final row in rows) {
      final run = _runFromRow(row);
      final pts = await _points(run.id);
      final best = pts.length >= 2 ? BestEffortTracker.compute(pts) : _effortsFromSplits(run);
      await _db.transaction((txn) async {
        await txn.delete('efforts', where: 'run_id = ?', whereArgs: [run.id]);
        for (final e in best.entries) {
          await txn.insert('efforts', {'run_id': run.id, 'distance_m': e.key, 'ms': e.value});
        }
        await txn.update('runs', {'efforts_done': 1}, where: 'id = ?', whereArgs: [run.id]);
      });
    }
  }

  /// Corse senza traccia: stima dai parziali per km.
  static Map<int, int> _effortsFromSplits(Run run) {
    if (run.splits.isEmpty) return const {};
    final t = BestEffortTracker()..add(0, 0);
    var d = 0.0;
    var ms = 0;
    for (final s in run.splits) {
      d += s.distanceM;
      ms += s.durationMs;
      t.add(d, ms);
    }
    return t.best;
  }

  @override
  Future<void> updateRunMeta(String id, {String? note, int? rpe, String? shoeId}) async {
    final text = note?.trim();
    await _db.update(
      'runs',
      {
        'note': (text == null || text.isEmpty) ? null : text,
        'rpe': rpe,
        'shoe_id': shoeId,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    _notify();
  }

  @override
  Future<List<ShoeUsage>> listShoes() async {
    final rows = await _db.rawQuery('''
      SELECT s.*, COALESCE(SUM(r.distance_m), 0) AS used_m, COUNT(r.id) AS runs
      FROM shoes s LEFT JOIN runs r ON r.shoe_id = s.id AND r.in_progress = 0
      GROUP BY s.id
      ORDER BY s.retired, s.created_at DESC''');
    return [
      for (final m in rows)
        ShoeUsage(
          Shoe.fromMap(m),
          runsDistanceM: (m['used_m']! as num).toDouble(),
          runs: m['runs']! as int,
        ),
    ];
  }

  @override
  Future<void> upsertShoe(Shoe shoe) async {
    final row = shoe.toMap();
    await _db.transaction((txn) async {
      final n = await txn.update('shoes', row, where: 'id = ?', whereArgs: [shoe.id]);
      if (n == 0) await txn.insert('shoes', row);
    });
    _notify();
  }

  @override
  Future<void> backupTo(String path) => OrmaBackup.writeTo(_db, path);

  @override
  Future<int> restoreFrom(String path) async {
    final added = await OrmaBackup.mergeFrom(_db, path, factory: _factory);
    if (added > 0) _notify();
    return added;
  }

  @override
  Future<BackupUpdate> updateFrom(String path) async {
    final result = await OrmaBackup.updateFrom(_db, path, factory: _factory);
    _notify();
    return result;
  }

  // --- mapping ---

  static Map<String, Object?> _runToRow(Run r) => {
        'id': r.id,
        'started_at': r.startedAt.millisecondsSinceEpoch,
        'ended_at': r.endedAt.millisecondsSinceEpoch,
        'moving_ms': r.movingMs,
        'elapsed_ms': r.elapsedMs,
        'distance_m': r.distanceM,
        'max_speed': r.maxSpeed,
        'splits': jsonEncode([for (final s in r.splits) s.toJson()]),
        'start_lat': r.startLat,
        'start_lng': r.startLng,
        'end_lat': r.endLat,
        'end_lng': r.endLng,
        'min_lat': r.bounds?.minLat,
        'min_lng': r.bounds?.minLng,
        'max_lat': r.bounds?.maxLat,
        'max_lng': r.bounds?.maxLng,
        'in_progress': r.inProgress ? 1 : 0,
        'updated_at': r.updatedAt.millisecondsSinceEpoch,
        'synced_at': r.syncedAt?.millisecondsSinceEpoch,
        'remote_id': r.remoteId,
        'laps': jsonEncode([for (final l in r.laps) l.toJson()]),
        'note': r.note,
        'rpe': r.rpe,
        'shoe_id': r.shoeId,
        // Ogni modifica del riepilogo invalida i migliori tempi.
        'efforts_done': 0,
      };

  static Run _runFromRow(Map<String, Object?> m) {
    DateTime ts(Object? v) => DateTime.fromMillisecondsSinceEpoch(v! as int, isUtc: true);
    double? dbl(Object? v) => (v as num?)?.toDouble();
    final splitsJson = jsonDecode(m['splits']! as String) as List<Object?>;
    final minLat = dbl(m['min_lat']);
    return Run(
      id: m['id']! as String,
      startedAt: ts(m['started_at']),
      endedAt: ts(m['ended_at']),
      movingMs: m['moving_ms']! as int,
      elapsedMs: m['elapsed_ms']! as int,
      distanceM: dbl(m['distance_m'])!,
      maxSpeed: dbl(m['max_speed'])!,
      splits: [
        for (final s in splitsJson) RunSplit.fromJson((s! as Map).cast<String, Object?>()),
      ],
      startLat: dbl(m['start_lat']),
      startLng: dbl(m['start_lng']),
      endLat: dbl(m['end_lat']),
      endLng: dbl(m['end_lng']),
      bounds: minLat == null
          ? null
          : GeoBounds(
              minLat: minLat,
              minLng: dbl(m['min_lng'])!,
              maxLat: dbl(m['max_lat'])!,
              maxLng: dbl(m['max_lng'])!,
            ),
      inProgress: m['in_progress'] == 1,
      updatedAt: ts(m['updated_at']),
      syncedAt: m['synced_at'] == null ? null : ts(m['synced_at']),
      remoteId: m['remote_id'] as String?,
      laps: [
        for (final l in jsonDecode(m['laps'] as String? ?? '[]') as List<Object?>)
          IntervalLap.fromJson((l! as Map).cast<String, Object?>()),
      ],
      note: m['note'] as String?,
      rpe: m['rpe'] as int?,
      shoeId: m['shoe_id'] as String?,
    );
  }
}
