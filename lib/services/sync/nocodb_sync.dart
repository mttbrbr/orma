import 'dart:convert';

import '../../core/format/formatters.dart';
import '../../core/geo/elevation.dart';
import '../../core/stats/heart_rate_stats.dart';
import '../../data/models/run.dart';
import '../../data/models/track_point.dart';
import '../../data/repositories/run_repository.dart';
import 'nocodb_client.dart';

/// Esito di una sincronizzazione.
class SyncReport {
  int created = 0;
  int updated = 0;
  int get total => created + updated;
}

/// Invia le corse a una tabella di NocoDB (dal telefono verso NocoDB).
/// Ogni corsa è una riga, riconosciuta dal suo uuid: rimandarla la
/// aggiorna, non la duplica, anche dopo una reinstallazione.
class NocoDbSync {
  NocoDbSync(this._repo, this._client, {required this.baseId, required this.tableTitle, this.maxHr = 190});

  final RunRepository _repo;
  final NocoDbClient _client;
  final String baseId;
  final String tableTitle;
  final int maxHr;

  /// Colonne della tabella (titolo → tipo NocoDB).
  static const columns = <(String, String)>[
    ('uuid', 'SingleLineText'),
    ('started_at', 'DateTime'),
    ('distance_km', 'Decimal'),
    ('moving_time', 'SingleLineText'),
    ('moving_s', 'Number'),
    ('elapsed_s', 'Number'),
    ('avg_pace', 'SingleLineText'),
    ('max_speed_kmh', 'Decimal'),
    ('avg_hr', 'Number'),
    ('max_hr', 'Number'),
    ('elevation_gain_m', 'Number'),
    ('rpe', 'Number'),
    ('note', 'LongText'),
    ('shoe', 'SingleLineText'),
    ('splits', 'LongText'),
    ('laps', 'LongText'),
    ('track_polyline', 'LongText'),
  ];

  static Map<String, Object?> _column(String title, String uidt) =>
      {'column_name': title, 'title': title, 'uidt': uidt};

  /// Trova la tabella (o la crea) e aggiunge le colonne mancanti.
  Future<String> ensureTable() async {
    final existing = await _client.findTable(baseId, tableTitle);
    if (existing == null) {
      return _client.createTable(baseId, tableTitle, [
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

  Future<SyncReport> run({DateTime Function() now = DateTime.now}) async {
    final report = SyncReport();
    final pending = await _repo.listUnsynced();
    if (pending.isEmpty) return report;
    final table = await ensureTable();
    final shoes = {for (final s in await _repo.listShoes()) s.shoe.id: s.shoe.name};

    for (final summary in pending) {
      final run = await _repo.getRun(summary.id) ?? summary;
      final row = toRow(run, shoeName: shoes[run.shoeId], maxHr: maxHr);
      Object? id = summary.remoteId ?? await _client.findRecordId(table, 'uuid', run.id);
      if (id != null) {
        try {
          await _client.updateRecord(table, _id(id), row);
          report.updated++;
        } on NocoDbException catch (e) {
          // Riga cancellata su NocoDB: la si ricrea.
          if (e.kind != NocoDbErrorKind.notFound) rethrow;
          id = null;
        }
      }
      if (id == null) {
        id = await _client.createRecord(table, row);
        report.created++;
      }
      await _repo.markSynced(run.id, remoteId: '$id', at: now());
    }
    return report;
  }

  static Object _id(Object id) => id is String ? (int.tryParse(id) ?? id) : id;

  /// Riga di NocoDB per una corsa (punti inclusi, se presenti).
  static Map<String, Object?> toRow(Run r, {String? shoeName, int maxHr = 190}) {
    final points = r.points ?? const <TrackPoint>[];
    final hr = HeartRateStats.compute(points, maxHr: maxHr);
    final elevation = Elevation.compute(points);
    final local = r.startedAt.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final pace = r.avgPaceSecPerKm;
    return {
      'title': '${local.year}-${two(local.month)}-${two(local.day)} ${two(local.hour)}:${two(local.minute)}'
          ' · ${(r.distanceM / 1000).toStringAsFixed(2)} km',
      'uuid': r.id,
      'started_at': r.startedAt.toUtc().toIso8601String(),
      'distance_km': double.parse((r.distanceM / 1000).toStringAsFixed(3)),
      'moving_time': Fmt.duration(r.movingMs),
      'moving_s': (r.movingMs / 1000).round(),
      'elapsed_s': (r.elapsedMs / 1000).round(),
      'avg_pace': pace == null ? null : Fmt.pace(pace),
      'max_speed_kmh': double.parse((r.maxSpeed * 3.6).toStringAsFixed(2)),
      'avg_hr': hr?.avg,
      'max_hr': hr?.max,
      'elevation_gain_m': elevation?.gainM.round(),
      'rpe': r.rpe,
      'note': r.note,
      'shoe': shoeName,
      'splits': jsonEncode([for (final s in r.splits) s.toJson()]),
      'laps': r.laps.isEmpty ? null : jsonEncode([for (final l in r.laps) l.toJson()]),
      'track_polyline': points.length < 2 ? null : encodePolyline(points),
    };
  }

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
