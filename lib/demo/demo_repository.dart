import '../core/geo/route_match.dart';
import '../core/stats/best_efforts.dart';
import '../data/models/personal_record.dart';
import '../data/models/run.dart';
import '../data/models/shoe.dart';
import '../data/models/split.dart';
import '../data/models/track_point.dart';
import '../data/repositories/run_repository.dart';

/// Corse inventate, in memoria e in sola lettura, per la demo nel browser.
class DemoRunRepository implements RunRepository {
  DemoRunRepository(List<Run> runs)
      : _runs = [...runs]..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  /// Legge `web/data/runs.json`. Le date slittano di settimane intere, così
  /// l'ultima corsa è sempre recente e i giorni della settimana restano.
  factory DemoRunRepository.fromJson(List<Object?> json, DateTime now) {
    final runs = [for (final r in json) (r! as Map).cast<String, Object?>()];
    var last = 0;
    for (final r in runs) {
      final end = (r['start']! as int) + (r['step']! as int) * (r['spd']! as List).length;
      if (end > last) last = end;
    }
    final weeks = now.difference(DateTime.fromMillisecondsSinceEpoch(last)).inDays ~/ 7;
    return DemoRunRepository([for (final r in runs) _run(r, Duration(days: 7 * weeks))]);
  }

  static Run _run(Map<String, Object?> j, Duration shift) {
    List<num> col(String k) => (j[k]! as List).cast<num>();
    final start = DateTime.fromMillisecondsSinceEpoch(j['start']! as int).add(shift);
    final step = j['step']! as int;
    final (lat, lng, dist) = (col('lat'), col('lng'), col('d'));
    final (alt, spd, hr, cad) = (col('alt'), col('spd'), col('hr'), col('cad'));
    var (y, x, m) = (0, 0, 0);
    final points = [
      for (var i = 0; i < lat.length; i++)
        TrackPoint(
          time: start.add(Duration(milliseconds: i * step)).toUtc(),
          lat: (y += lat[i].toInt()) / 1e6,
          lng: (x += lng[i].toInt()) / 1e6,
          distanceM: (m += dist[i].toInt()) / 100,
          altitude: alt[i] / 10,
          speed: spd[i] / 100,
          heartRate: hr[i].toInt(),
          cadence: cad[i] == 0 ? null : cad[i].toInt(),
          accuracy: 4,
          segment: 0,
          movingMs: i * step,
        ),
    ];
    final end = points.last;
    return Run(
      id: j['id']! as String,
      startedAt: start,
      endedAt: end.time,
      movingMs: end.movingMs,
      elapsedMs: end.movingMs,
      distanceM: end.distanceM,
      maxSpeed: (j['max']! as num).toDouble(),
      splits: [
        for (final s in j['splits']! as List) RunSplit.fromJson((s as Map).cast<String, Object?>()),
      ],
      updatedAt: end.time,
      bounds: GeoBounds.of(points),
      startLat: points.first.lat,
      startLng: points.first.lng,
      endLat: end.lat,
      endLng: end.lng,
      rpe: j['rpe'] as int?,
      points: points,
    );
  }

  final List<Run> _runs;

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<List<Run>> listRuns() async => _runs;

  @override
  Future<Run?> getRun(String id, {bool withPoints = true}) async =>
      _runs.where((r) => r.id == id).firstOrNull;

  @override
  Future<List<Run>> similarRuns(String runId) async {
    final run = await getRun(runId);
    if (run == null) return const [];
    return [
      for (final r in _runs)
        if (r.id != runId && RouteMatch.matches(run, r)) r,
    ];
  }

  late final PersonalRecords _records = _computeRecords();

  PersonalRecords _computeRecords() {
    final best = <int, PersonalRecord>{};
    for (final r in _runs) {
      BestEffortTracker.compute(r.points!).forEach((distance, ms) {
        final old = best[distance];
        if (old != null && old.ms <= ms) return;
        best[distance] = PersonalRecord(distanceM: distance, ms: ms, runId: r.id, startedAt: r.startedAt);
      });
    }
    return PersonalRecords(
      efforts: [for (final d in recordDistancesM) ?best[d]],
      longest: _runs.isEmpty ? null : _runs.reduce((a, b) => a.distanceM >= b.distanceM ? a : b),
    );
  }

  @override
  Future<PersonalRecords> personalRecords() async => _records;

  @override
  Future<List<ShoeUsage>> listShoes() async => const [];

  // Il resto scrive, o serve al telefono: nella demo non si raggiunge.
  @override
  Object? noSuchMethod(Invocation invocation) => throw UnsupportedError('${invocation.memberName} nella demo');
}
