import 'dart:convert';

import 'package:meta/meta.dart';

import '../../core/coach/interval_workout.dart';
import '../../data/models/run.dart';
import '../../data/models/shoe.dart';
import '../../data/models/split.dart';
import '../../data/models/track_point.dart';
import '../../data/repositories/run_repository.dart';
import 'nocodb_client.dart';
import 'nocodb_sync.dart';

/// Esito di un download.
@immutable
class PullReport {
  const PullReport({this.added = 0, this.updated = 0, this.incomplete = 0, this.missing = const []});

  final int added;
  final int updated;

  /// Corse che il telefono non ha ancora finito di inviare: al prossimo giro.
  final int incomplete;

  /// Corse che erano su NocoDB e non ci sono più (cancellate sul telefono).
  /// Non vengono toccate: decide chi usa l'app.
  final List<String> missing;
}

/// Scarica le corse da NocoDB nell'archivio del PC. Fa solo letture: su
/// NocoDB non crea, non modifica e non cancella niente.
class NocoDbPull {
  NocoDbPull(this._repo, this._client, {required this.baseId, required this.tableTitle});

  final RunRepository _repo;
  final NocoDbClient _client;
  final String baseId;
  final String tableTitle;

  Future<PullReport> run({void Function(int done, int total)? onProgress}) async {
    final table = await _client.findTable(baseId, tableTitle);
    if (table == null) throw NocoDbException(NocoDbErrorKind.notFound, tableTitle);

    await _pullShoes();

    final remote = <String, Map<String, Object?>>{
      for (final row in await _client.listRecords(table, sort: 'Id'))
        if (row['uuid'] case final String id when id.isNotEmpty) id: row,
    };
    final local = {for (final r in await _repo.listRuns()) r.id: r};

    final full = <Run>[];
    var updated = 0;
    for (final MapEntry(key: id, value: row) in remote.entries) {
      final run = runFromRow(row);
      final mine = local[id];
      if (run == null) continue;
      if (mine == null || (mine.bounds == null && _int(row['points_count']) > 0)) {
        full.add(run);
      } else if (_metaChanged(mine, run) && !mine.updatedAt.isAfter(run.updatedAt)) {
        // Il tracciato non cambia mai: basta il diario.
        final points = (await _repo.getRun(id))?.points;
        await _repo.importRun(_withMeta(mine, run, points));
        updated++;
      } else if (mine.remoteId == null) {
        await _repo.setRemoteId(id, run.remoteId);
      }
    }

    // Dalla più recente, così si può già guardare mentre arrivano le altre.
    full.sort((a, b) => b.startedAt.compareTo(a.startedAt));
    var added = 0, incomplete = 0;
    final pointsTable = full.isEmpty ? null : await _client.findTable(baseId, NocoDbSync.pointsTable);
    for (final (i, run) in full.indexed) {
      onProgress?.call(i, full.length);
      final expected = _int(remote[run.id]!['points_count']);
      final points = expected == 0 || pointsTable == null
          ? const <TrackPoint>[]
          : [
              for (final r in await _client.listRecords(
                pointsTable,
                where: '(run_uuid,eq,${run.id})',
                sort: 'seq',
                fields: _pointFields,
              ))
                pointFromRow(r),
            ];
      if (points.length != expected) {
        incomplete++;
        continue;
      }
      await _repo.importRun(run.copyWith(points: points, bounds: GeoBounds.of(points)));
      local.containsKey(run.id) ? updated++ : added++;
    }

    return PullReport(
      added: added,
      updated: updated,
      incomplete: incomplete,
      missing: [
        for (final r in local.values)
          if (r.remoteId != null && !remote.containsKey(r.id)) r.id,
      ],
    );
  }

  Future<void> _pullShoes() async {
    final table = await _client.findTable(baseId, NocoDbSync.shoesTable);
    if (table == null) return;
    final mine = {for (final s in await _repo.listShoes()) s.shoe.id: s.shoe};
    for (final row in await _client.listRecords(table)) {
      final shoe = shoeFromRow(row);
      if (shoe == null || _same(shoe, mine[shoe.id])) continue;
      await _repo.upsertShoe(shoe);
    }
  }

  static bool _same(Shoe a, Shoe? b) =>
      b != null &&
      a.name == b.name &&
      a.limitKm == b.limitKm &&
      a.startKm == b.startKm &&
      a.retired == b.retired;

  static bool _metaChanged(Run a, Run b) => a.note != b.note || a.rpe != b.rpe || a.shoeId != b.shoeId;

  static Run _withMeta(Run mine, Run remote, List<TrackPoint>? points) => Run(
        id: mine.id,
        startedAt: mine.startedAt,
        endedAt: mine.endedAt,
        movingMs: mine.movingMs,
        elapsedMs: mine.elapsedMs,
        distanceM: mine.distanceM,
        maxSpeed: mine.maxSpeed,
        splits: mine.splits,
        bounds: mine.bounds,
        startLat: mine.startLat,
        startLng: mine.startLng,
        endLat: mine.endLat,
        endLng: mine.endLng,
        laps: mine.laps,
        points: points,
        updatedAt: remote.updatedAt,
        syncedAt: remote.syncedAt,
        remoteId: remote.remoteId,
        note: remote.note,
        rpe: remote.rpe,
        shoeId: remote.shoeId,
      );

  // --- righe → modelli ---

  static const _pointFields = [
    'seq', 'time', 'moving_s', 'distance_m', 'lat', 'lng', 'altitude_m', //
    'speed_kmh', 'heart_rate', 'cadence', 'accuracy_m', 'segment',
  ];

  /// I decimali arrivano come numeri o come testo, secondo il database.
  static double? _num(Object? v) => switch (v) {
        final num n => n.toDouble(),
        final String s => double.tryParse(s),
        _ => null,
      };

  static int _int(Object? v) => _num(v)?.round() ?? 0;

  /// Date di NocoDB: senza fuso orario s'intende UTC.
  static DateTime? _time(Object? v) {
    if (v is! String) return null;
    final t = DateTime.tryParse(v);
    if (t == null || t.isUtc) return t;
    return DateTime.utc(t.year, t.month, t.day, t.hour, t.minute, t.second, t.millisecond);
  }

  static String? _text(Object? v) => v is String && v.trim().isNotEmpty ? v : null;

  static List<Map<String, Object?>> _json(Object? v) {
    final data = v is String && v.isNotEmpty ? jsonDecode(v) : v;
    return [for (final e in data is List ? data : const <Object?>[]) (e! as Map).cast<String, Object?>()];
  }

  /// Corsa da una riga, senza punti; null se mancano i dati essenziali
  /// (per esempio una riga aggiunta a mano).
  static Run? runFromRow(Map<String, Object?> r) {
    final id = _text(r['uuid']);
    final start = _time(r['started_at']);
    final km = _num(r['distance_km']);
    final movingS = _num(r['moving_s']);
    if (id == null || start == null || km == null || movingS == null) return null;
    final splits = [for (final s in _json(r['splits'])) RunSplit.fromJson(s)];

    // Nella riga tempo e distanza sono arrotondati; i parziali no.
    var movingMs = (movingS * 1000).round();
    var distanceM = km * 1000;
    final splitMs = splits.fold(0, (a, s) => a + s.durationMs);
    final splitM = splits.fold(0.0, (a, s) => a + s.distanceM);
    if ((splitMs - movingMs).abs() <= 500 && (splitM - distanceM).abs() <= 0.51) {
      movingMs = splitMs;
      distanceM = splitM;
    }
    final elapsedMs = ((_num(r['elapsed_s']) ?? movingS) * 1000).round();
    final changed = _time(r['UpdatedAt']) ?? _time(r['CreatedAt']) ?? DateTime.now().toUtc();
    final rpe = _num(r['rpe'])?.round();
    return Run(
      id: id,
      startedAt: start,
      endedAt: _time(r['ended_at']) ?? start.add(Duration(milliseconds: elapsedMs)),
      movingMs: movingMs,
      elapsedMs: elapsedMs < movingMs ? movingMs : elapsedMs,
      distanceM: distanceM,
      maxSpeed: (_num(r['max_speed_kmh']) ?? 0) / 3.6,
      splits: splits,
      laps: [for (final l in _json(r['laps'])) IntervalLap.fromJson(l)],
      startLat: _num(r['start_lat']),
      startLng: _num(r['start_lng']),
      endLat: _num(r['end_lat']),
      endLng: _num(r['end_lng']),
      note: _text(r['note']),
      rpe: rpe,
      shoeId: _text(r['shoe_id']),
      updatedAt: changed,
      syncedAt: changed,
      remoteId: '${r['Id']}',
    );
  }

  static TrackPoint pointFromRow(Map<String, Object?> r) {
    final kmh = _num(r['speed_kmh']);
    return TrackPoint(
      time: _time(r['time'])!,
      lat: _num(r['lat'])!,
      lng: _num(r['lng'])!,
      altitude: _num(r['altitude_m']),
      speed: kmh == null ? null : kmh / 3.6,
      accuracy: _num(r['accuracy_m']) ?? 0,
      segment: _int(r['segment']),
      movingMs: ((_num(r['moving_s']) ?? 0) * 1000).round(),
      distanceM: _num(r['distance_m']) ?? 0,
      heartRate: _num(r['heart_rate'])?.round(),
      cadence: _num(r['cadence'])?.round(),
    );
  }

  static Shoe? shoeFromRow(Map<String, Object?> r) {
    final id = _text(r['shoe_id']);
    if (id == null) return null;
    final retired = r['retired'];
    return Shoe(
      id: id,
      name: _text(r['title']) ?? id,
      limitKm: _num(r['limit_km']) ?? 700,
      startKm: _num(r['start_km']) ?? 0,
      retired: retired == true || retired == 1 || retired == '1' || retired == 'true',
      createdAt: _time(r['created_at']) ?? DateTime.now().toUtc(),
    );
  }
}
