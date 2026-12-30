import 'dart:convert';

import '../../core/format/formatters.dart';
import '../../core/geo/elevation.dart';
import '../../core/stats/cadence.dart';
import '../../core/stats/heart_rate_stats.dart';
import '../../data/models/run.dart';
import '../../data/models/shoe.dart';
import '../../data/models/track_point.dart';
import '../../data/repositories/run_repository.dart';
import 'nocodb_client.dart';

/// Esito di una sincronizzazione.
class SyncReport {
  int created = 0;
  int updated = 0;
  int deleted = 0;

  /// Punti GPS inviati.
  int points = 0;
  int get total => created + updated;
}

/// Tipo di colonna NocoDB.
typedef NocoColumn = (String title, String uidt);

/// Invia tutti i dati delle corse al proprio NocoDB, in quattro tabelle
/// collegate dall'uuid della corsa (`uuid` nelle corse, `run_uuid` nelle
/// altre): corse, punti GPS, parziali per km, scarpe.
///
/// Solo dal telefono verso NocoDB, eliminazioni comprese. Rimandare una corsa aggiorna la sua
/// riga senza duplicarla; punti e parziali si inviano una volta sola e si
/// rifanno da capo solo se su NocoDB risultano incompleti.
class NocoDbSync {
  NocoDbSync(this._repo, this._client, {required this.baseId, required this.tableTitle, this.maxHr = 190});

  final RunRepository _repo;
  final NocoDbClient _client;
  final String baseId;

  /// Tabella delle corse (scelta dall'utente).
  final String tableTitle;
  final int maxHr;

  static const pointsTable = 'Orma punti';
  static const splitsTable = 'Orma parziali';
  static const shoesTable = 'Orma scarpe';

  /// Righe per richiesta (NocoDB ne accetta al massimo 100).
  static const batch = 100;

  static const runColumns = <NocoColumn>[
    ('uuid', 'SingleLineText'),
    ('started_at', 'DateTime'),
    ('ended_at', 'DateTime'),
    ('local_date', 'Date'),
    ('weekday', 'Number'),
    ('start_hour', 'Number'),
    ('distance_km', 'Decimal'),
    ('moving_time', 'SingleLineText'),
    ('moving_s', 'Number'),
    ('elapsed_s', 'Number'),
    ('paused_s', 'Number'),
    ('avg_pace', 'SingleLineText'),
    ('avg_pace_s', 'Number'),
    ('avg_speed_kmh', 'Decimal'),
    ('max_speed_kmh', 'Decimal'),
    ('avg_hr', 'Number'),
    ('max_hr', 'Number'),
    ('avg_cadence', 'Number'),
    ('max_cadence', 'Number'),
    ('hr_z1_s', 'Number'),
    ('hr_z2_s', 'Number'),
    ('hr_z3_s', 'Number'),
    ('hr_z4_s', 'Number'),
    ('hr_z5_s', 'Number'),
    ('elevation_gain_m', 'Number'),
    ('elevation_loss_m', 'Number'),
    ('altitude_min_m', 'Number'),
    ('altitude_max_m', 'Number'),
    ('rpe', 'Number'),
    ('note', 'LongText'),
    ('shoe', 'SingleLineText'),
    ('shoe_id', 'SingleLineText'),
    ('splits_count', 'Number'),
    ('laps_count', 'Number'),
    ('points_count', 'Number'),
    ('start_lat', 'Decimal'),
    ('start_lng', 'Decimal'),
    ('end_lat', 'Decimal'),
    ('end_lng', 'Decimal'),
    ('splits', 'LongText'),
    ('laps', 'LongText'),
    ('track_polyline', 'LongText'),
  ];

  static const pointColumns = <NocoColumn>[
    ('run_uuid', 'SingleLineText'),
    ('seq', 'Number'),
    ('time', 'DateTime'),
    ('moving_s', 'Decimal'),
    ('distance_m', 'Decimal'),
    ('lat', 'Decimal'),
    ('lng', 'Decimal'),
    ('altitude_m', 'Decimal'),
    ('speed_kmh', 'Decimal'),
    ('heart_rate', 'Number'),
    ('cadence', 'Number'),
    ('accuracy_m', 'Decimal'),
    ('segment', 'Number'),
  ];

  static const splitColumns = <NocoColumn>[
    ('run_uuid', 'SingleLineText'),
    ('started_at', 'DateTime'),
    ('km', 'Number'),
    ('distance_m', 'Decimal'),
    ('duration_s', 'Decimal'),
    ('pace', 'SingleLineText'),
    ('pace_s', 'Number'),
    ('avg_hr', 'Number'),
    ('elevation_delta_m', 'Decimal'),
  ];

  static const shoeColumns = <NocoColumn>[
    ('shoe_id', 'SingleLineText'),
    ('limit_km', 'Decimal'),
    ('start_km', 'Decimal'),
    ('total_km', 'Decimal'),
    ('runs', 'Number'),
    ('retired', 'Checkbox'),
    ('worn', 'Checkbox'),
    ('created_at', 'DateTime'),
  ];

  static Map<String, Object?> _column(String title, String uidt) =>
      {'column_name': title, 'title': title, 'uidt': uidt};

  /// Trova la tabella (o la crea, con `title` come campo principale) e
  /// aggiunge le colonne mancanti.
  Future<String> ensureTable(String title, List<NocoColumn> columns) async {
    final existing = await _client.findTable(baseId, title);
    if (existing == null) {
      return _client.createTable(baseId, title, [
        {..._column('title', 'SingleLineText'), 'pv': true},
        for (final (t, u) in columns) _column(t, u),
      ]);
    }
    final have = await _client.columnTitles(existing);
    for (final (t, u) in columns) {
      if (!have.contains(t)) await _client.addColumn(existing, _column(t, u));
    }
    return existing;
  }

  /// Invia le corse cambiate; con [all] ricontrolla tutte le corse (serve
  /// la prima volta e dopo un aggiornamento che aggiunge dati).
  Future<SyncReport> run({bool all = false, DateTime Function() now = DateTime.now}) async {
    final report = SyncReport();
    await _pushDeletions(report);
    final pending = all ? (await _repo.listRuns()).where((r) => !r.inProgress).toList() : await _repo.listUnsynced();
    if (pending.isEmpty) return report;

    final runs = await ensureTable(tableTitle, runColumns);
    final points = await ensureTable(pointsTable, pointColumns);
    final splits = await ensureTable(splitsTable, splitColumns);
    final shoes = await _repo.listShoes();
    await _syncShoes(await ensureTable(shoesTable, shoeColumns), shoes);
    final shoeNames = {for (final s in shoes) s.shoe.id: s.shoe.name};

    for (final summary in pending) {
      final run = await _repo.getRun(summary.id) ?? summary;
      final row = toRow(run, shoeName: shoeNames[run.shoeId], maxHr: maxHr);
      Object? id = summary.remoteId ?? await _client.findRecordId(runs, 'uuid', run.id);
      if (id != null) {
        try {
          await _client.updateRecord(runs, _id(id), row);
          report.updated++;
        } on NocoDbException catch (e) {
          // Riga cancellata su NocoDB: la si ricrea.
          if (e.kind != NocoDbErrorKind.notFound) rethrow;
          id = null;
        }
      }
      if (id == null) {
        id = await _client.createRecord(runs, row);
        report.created++;
      }
      final pts = run.points ?? const <TrackPoint>[];
      report.points += await _syncChildren(points, run.id, pointRows(run));
      await _syncChildren(splits, run.id, splitRows(run, pts));
      await _repo.markSynced(run.id, remoteId: '$id', at: now());
    }
    return report;
  }

  /// Elimina da NocoDB le corse eliminate nell'app, con punti e parziali.
  Future<void> _pushDeletions(SyncReport report) async {
    final deleted = await _repo.listDeleted();
    if (deleted.isEmpty) return;
    // Prima la riga della corsa: se ci si interrompe, chi legge non trova
    // una corsa a metà. Al giro dopo si riprende da capo.
    final tables = [
      (await _client.findTable(baseId, tableTitle), 'uuid'),
      (await _client.findTable(baseId, pointsTable), 'run_uuid'),
      (await _client.findTable(baseId, splitsTable), 'run_uuid'),
    ];
    for (final id in deleted) {
      for (final (i, (table, field)) in tables.indexed) {
        if (table == null) continue;
        final rows = await _client.listIds(table, field, id);
        if (rows.isEmpty) continue;
        await _client.deleteRecords(table, rows);
        if (i == 0) report.deleted++;
      }
      await _repo.forgetDeleted(id);
    }
  }

  /// Invia le righe figlie di una corsa se su NocoDB non ci sono tutte;
  /// se ce ne sono solo alcune (invio interrotto) le rifà da capo.
  /// Restituisce quante righe ha inviato.
  Future<int> _syncChildren(String table, String runId, List<Map<String, Object?>> rows) async {
    final have = await _client.count(table, 'run_uuid', runId);
    if (have == rows.length) return 0;
    if (have > 0) await _client.deleteRecords(table, await _client.listIds(table, 'run_uuid', runId));
    for (var i = 0; i < rows.length; i += batch) {
      await _client.createRecords(table, rows.sublist(i, (i + batch).clamp(0, rows.length)));
    }
    return rows.length;
  }

  Future<void> _syncShoes(String table, List<ShoeUsage> shoes) async {
    for (final s in shoes) {
      final row = shoeRow(s);
      final id = await _client.findRecordId(table, 'shoe_id', s.shoe.id);
      if (id == null) {
        await _client.createRecord(table, row);
      } else {
        await _client.updateRecord(table, _id(id), row);
      }
    }
  }

  static Object _id(Object id) => id is String ? (int.tryParse(id) ?? id) : id;

  static String _short(String id) => id.length > 8 ? id.substring(0, 8) : id;

  static double _r(double v, int decimals) => double.parse(v.toStringAsFixed(decimals));

  static String _iso(DateTime t) => t.toUtc().toIso8601String();

  /// Riga di NocoDB per una corsa (punti inclusi, se presenti).
  static Map<String, Object?> toRow(Run r, {String? shoeName, int maxHr = 190}) {
    final points = r.points ?? const <TrackPoint>[];
    final hr = HeartRateStats.compute(points, maxHr: maxHr);
    final cadence = CadenceStats.compute(points);
    final elevation = Elevation.compute(points);
    final local = r.startedAt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final pace = r.avgPaceSecPerKm;
    return {
      'title': '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}'
          ' · ${(r.distanceM / 1000).toStringAsFixed(2)} km',
      'uuid': r.id,
      'started_at': _iso(r.startedAt),
      'ended_at': _iso(r.endedAt),
      'local_date': '${local.year}-${two(local.month)}-${two(local.day)}',
      'weekday': local.weekday,
      'start_hour': local.hour,
      'distance_km': _r(r.distanceM / 1000, 3),
      'moving_time': Fmt.duration(r.movingMs),
      'moving_s': (r.movingMs / 1000).round(),
      'elapsed_s': (r.elapsedMs / 1000).round(),
      'paused_s': ((r.elapsedMs - r.movingMs) / 1000).round().clamp(0, 1 << 31),
      'avg_pace': pace == null ? null : Fmt.pace(pace),
      'avg_pace_s': pace?.round(),
      'avg_speed_kmh': _r(r.avgSpeed * 3.6, 2),
      'max_speed_kmh': _r(r.maxSpeed * 3.6, 2),
      'avg_hr': hr?.avg,
      'max_hr': hr?.max,
      'avg_cadence': cadence?.avg,
      'max_cadence': cadence?.max,
      for (var z = 0; z < 5; z++) 'hr_z${z + 1}_s': hr == null ? null : (hr.zoneMs[z] / 1000).round(),
      'elevation_gain_m': elevation?.gainM.round(),
      'elevation_loss_m': elevation?.lossM.round(),
      'altitude_min_m': elevation?.minM.round(),
      'altitude_max_m': elevation?.maxM.round(),
      'rpe': r.rpe,
      'note': r.note,
      'shoe': shoeName,
      'shoe_id': r.shoeId,
      'splits_count': r.splits.length,
      'laps_count': r.laps.length,
      'points_count': points.length,
      'start_lat': r.startLat,
      'start_lng': r.startLng,
      'end_lat': r.endLat,
      'end_lng': r.endLng,
      'splits': jsonEncode([for (final s in r.splits) s.toJson()]),
      'laps': r.laps.isEmpty ? null : jsonEncode([for (final l in r.laps) l.toJson()]),
      'track_polyline': points.length < 2 ? null : encodePolyline(points),
    };
  }

  /// Una riga per punto GPS.
  static List<Map<String, Object?>> pointRows(Run r) => [
        for (final (i, p) in (r.points ?? const <TrackPoint>[]).indexed)
          {
            'title': '${_short(r.id)} #$i',
            'run_uuid': r.id,
            'seq': i,
            'time': _iso(p.time),
            'moving_s': _r(p.movingMs / 1000, 1),
            'distance_m': _r(p.distanceM, 1),
            'lat': _r(p.lat, 7),
            'lng': _r(p.lng, 7),
            'altitude_m': p.altitude == null ? null : _r(p.altitude!, 1),
            'speed_kmh': p.speed == null || p.speed! < 0 ? null : _r(p.speed! * 3.6, 2),
            'heart_rate': p.heartRate,
            'cadence': p.cadence,
            'accuracy_m': _r(p.accuracy, 1),
            'segment': p.segment,
          },
      ];

  /// Una riga per parziale (km), con battito medio e dislivello del tratto
  /// ricavati dai punti.
  static List<Map<String, Object?>> splitRows(Run r, List<TrackPoint> points) {
    final rows = <Map<String, Object?>>[];
    var from = 0.0;
    for (final s in r.splits) {
      final to = from + s.distanceM;
      final inSplit = [for (final p in points) if (p.distanceM >= from && p.distanceM <= to) p];
      final hrs = [for (final p in inSplit) ?p.heartRate];
      final alts = [for (final p in inSplit) ?p.altitude];
      final paceS = s.distanceM <= 0 ? null : s.durationMs / 1000 / (s.distanceM / 1000);
      rows.add({
        'title': '${_short(r.id)} km ${s.index}',
        'run_uuid': r.id,
        'started_at': _iso(r.startedAt),
        'km': s.index,
        'distance_m': _r(s.distanceM, 1),
        'duration_s': _r(s.durationMs / 1000, 1),
        'pace': paceS == null ? null : Fmt.pace(paceS),
        'pace_s': paceS?.round(),
        'avg_hr': hrs.isEmpty ? null : (hrs.reduce((a, b) => a + b) / hrs.length).round(),
        'elevation_delta_m': alts.length < 2 ? null : _r(alts.last - alts.first, 1),
      });
      from = to;
    }
    return rows;
  }

  static Map<String, Object?> shoeRow(ShoeUsage s) => {
        'title': s.shoe.name,
        'shoe_id': s.shoe.id,
        'limit_km': s.shoe.limitKm,
        'start_km': s.shoe.startKm,
        'total_km': _r(s.totalKm, 2),
        'runs': s.runs,
        'retired': s.shoe.retired,
        'worn': s.worn,
        'created_at': _iso(s.shoe.createdAt),
      };

  /// Polilinea codificata (algoritmo Google, 5 decimali): compatta e
  /// leggibile da quasi tutti gli strumenti di mappe.
  static String encodePolyline(List<TrackPoint> points) {
    final out = StringBuffer();
    var lastLat = 0, lastLng = 0;
    void enc(int v) {
      var x = v < 0 ? ~(v << 1) : v << 1;
      while (x >= 0x20) {
        out.writeCharCode((0x20 | (x & 0x1f)) + 63);
        x >>= 5;
      }
      out.writeCharCode(x + 63);
    }

    for (final p in points) {
      final lat = (p.lat * 1e5).round();
      final lng = (p.lng * 1e5).round();
      if (lat == lastLat && lng == lastLng && out.isNotEmpty) continue;
      enc(lat - lastLat);
      enc(lng - lastLng);
      lastLat = lat;
      lastLng = lng;
    }
    return out.toString();
  }
}
