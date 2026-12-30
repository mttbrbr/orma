import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:orma/core/geo/route_match.dart';
import 'package:orma/core/stats/best_efforts.dart';
import 'package:orma/data/db/orma_backup.dart';
import 'package:orma/data/models/personal_record.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/shoe.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/data/repositories/run_repository.dart';
import 'package:orma/services/cadence/step_source.dart';
import 'package:orma/services/heart_rate/heart_rate_source.dart';
import 'package:orma/services/heart_rate/hr_measurement.dart';
import 'package:orma/services/location/gps_sample.dart';
import 'package:orma/services/location/location_source.dart';
import 'package:orma/services/map/map_tile_source.dart';

/// Archivio in memoria per i test dei widget.
class FakeRunRepository implements RunRepository {
  final runs = <String, Run>{};
  final points = <String, List<TrackPoint>>{};
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<List<Run>> listRuns() async =>
      runs.values.where((r) => !r.inProgress).toList()
        ..sort((a, b) => b.startedAt.compareTo(a.startedAt));

  @override
  Future<Run?> getRun(String id, {bool withPoints = true}) async {
    final r = runs[id];
    if (r == null || !withPoints) return r;
    return r.copyWith(points: List.of(points[id] ?? const []));
  }

  @override
  Future<void> upsertSummary(Run run) async {
    runs[run.id] = run.copyWith(points: const []);
    dirty.add(run.id);
    _changes.add(null);
  }

  @override
  Future<void> appendPoints(String runId, int firstSeq, List<TrackPoint> pts) async {
    final list = points.putIfAbsent(runId, () => []);
    list
      ..length = firstSeq
      ..addAll(pts);
  }

  @override
  Future<Run?> findInProgress() async {
    final r = runs.values.where((r) => r.inProgress).firstOrNull;
    return r == null ? null : getRun(r.id);
  }

  @override
  Future<void> deleteRun(String id) async {
    if (runs.remove(id)?.inProgress == false) deleted.add(id);
    points.remove(id);
    _changes.add(null);
  }

  final deleted = <String>{};

  @override
  Future<List<String>> listDeleted() async => [for (final id in deleted) if (!runs.containsKey(id)) id];

  @override
  Future<void> forgetDeleted(String id) async => deleted.remove(id);

  @override
  Future<void> importRun(Run run) async {
    points[run.id] = List.of(run.points ?? const []);
    runs[run.id] = run.copyWith(points: const []);
    _changes.add(null);
  }

  @override
  Future<void> setRemoteId(String id, String? remoteId) async {
    final r = runs[id]!;
    runs[id] = Run(
      id: r.id,
      startedAt: r.startedAt,
      endedAt: r.endedAt,
      movingMs: r.movingMs,
      elapsedMs: r.elapsedMs,
      distanceM: r.distanceM,
      maxSpeed: r.maxSpeed,
      splits: r.splits,
      bounds: r.bounds,
      updatedAt: r.updatedAt,
      laps: r.laps,
      note: r.note,
      rpe: r.rpe,
      shoeId: r.shoeId,
      remoteId: remoteId,
    );
  }

  /// Corse cambiate dopo l'ultima sincronizzazione.
  final dirty = <String>{};

  @override
  @override
  Future<List<Run>> listUnsynced() async => [
        for (final id in dirty)
          if (runs[id] != null && !runs[id]!.inProgress) runs[id]!,
      ];

  @override
  Future<void> markSynced(String id, {required String remoteId, required DateTime at}) async {
    runs[id] = runs[id]!.copyWith(remoteId: remoteId, syncedAt: at);
    dirty.remove(id);
  }

  /// Simula una reinstallazione: stato di sincronizzazione perso.
  void forgetSync(String id) {
    final r = runs[id]!;
    runs[id] = Run(
      id: r.id,
      startedAt: r.startedAt,
      endedAt: r.endedAt,
      movingMs: r.movingMs,
      elapsedMs: r.elapsedMs,
      distanceM: r.distanceM,
      maxSpeed: r.maxSpeed,
      splits: r.splits,
      updatedAt: r.updatedAt,
      laps: r.laps,
      note: r.note,
      rpe: r.rpe,
      shoeId: r.shoeId,
    );
    dirty.add(id);
  }

  @override
  Future<List<Run>> similarRuns(String runId) async {
    final run = await getRun(runId);
    if (run == null) return const [];
    return [
      for (final r in await listRuns())
        if (r.id != runId && RouteMatch.matches(run, (await getRun(r.id))!)) r,
    ];
  }

  @override
  Future<PersonalRecords> personalRecords() async {
    final done = await listRuns();
    final efforts = <PersonalRecord>[];
    for (final d in recordDistancesM) {
      PersonalRecord? best;
      for (final r in done) {
        final ms = BestEffortTracker.compute(points[r.id] ?? const [], distancesM: [d])[d];
        if (ms != null && (best == null || ms < best.ms)) {
          best = PersonalRecord(distanceM: d, ms: ms, runId: r.id, startedAt: r.startedAt);
        }
      }
      if (best != null) efforts.add(best);
    }
    final longest = done.isEmpty ? null : done.reduce((a, b) => a.distanceM >= b.distanceM ? a : b);
    return PersonalRecords(efforts: efforts, longest: longest);
  }

  final shoes = <String, Shoe>{};

  @override
  Future<void> updateRunMeta(String id, {String? note, int? rpe, String? shoeId}) async {
    final r = runs[id]!;
    runs[id] = Run(
      id: r.id,
      startedAt: r.startedAt,
      endedAt: r.endedAt,
      movingMs: r.movingMs,
      elapsedMs: r.elapsedMs,
      distanceM: r.distanceM,
      maxSpeed: r.maxSpeed,
      splits: r.splits,
      bounds: r.bounds,
      startLat: r.startLat,
      startLng: r.startLng,
      endLat: r.endLat,
      endLng: r.endLng,
      updatedAt: r.updatedAt,
      laps: r.laps,
      note: (note == null || note.trim().isEmpty) ? null : note.trim(),
      rpe: rpe,
      shoeId: shoeId,
      remoteId: r.remoteId,
      syncedAt: r.syncedAt,
    );
    dirty.add(id);
    _changes.add(null);
  }

  @override
  Future<List<ShoeUsage>> listShoes() async => [
        for (final s in shoes.values)
          ShoeUsage(
            s,
            runsDistanceM: runs.values
                .where((r) => r.shoeId == s.id && !r.inProgress)
                .fold(0.0, (a, r) => a + r.distanceM),
            runs: runs.values.where((r) => r.shoeId == s.id && !r.inProgress).length,
          ),
      ];

  @override
  Future<void> upsertShoe(Shoe shoe) async {
    shoes[shoe.id] = shoe;
    _changes.add(null);
  }

  @override
  Future<void> backupTo(String path) async {}

  @override
  Future<int> restoreFrom(String path) async => 0;

  /// Esito simulato di [updateFrom].
  BackupUpdate update = const BackupUpdate(added: 0, updated: 0, missing: []);

  @override
  Future<BackupUpdate> updateFrom(String path) async => update;
}

/// Sorgente GPS pilotata dal test.
class FakeLocationSource implements LocationSource {
  // ignore: close_sinks
  final controller = StreamController<GpsSample>.broadcast();
  bool? lastBackground;

  @override
  Stream<GpsSample> samples({required bool background, ForegroundTexts? texts}) {
    lastBackground = background;
    return controller.stream;
  }
}

/// Mappa senza rete per i test.
class FakeTileSource implements MapTileSource {
  @override
  String get attribution => '© test';

  @override
  double get maxZoom => 19;

  @override
  Widget buildLayer(BuildContext context) => const SizedBox.shrink();
}

/// Fascia cardio pilotata dal test.
class FakeHeartRateSource implements HeartRateSource {
  final connected = <String>[];
  // Chiuso quando il monitor annulla l'iscrizione.
  // ignore: close_sinks
  StreamController<HrEvent>? controller;
  List<HrDevice> devices = const [];
  bool permissions = true;

  @override
  Future<bool> ensurePermissions() async => permissions;

  @override
  Stream<List<HrDevice>> scan({Duration timeout = const Duration(seconds: 15)}) =>
      Stream.value(devices);

  @override
  Future<void> stopScan() async {}

  @override
  Stream<HrEvent> connect(String deviceId) {
    connected.add(deviceId);
    late final StreamController<HrEvent> c;
    c = controller = StreamController<HrEvent>(
      onCancel: () async {
        connected.remove(deviceId);
        await c.close();
      },
    );
    return c.stream;
  }

  void emit(int bpm, {bool? contact}) =>
      controller!.add(HrReading(HrMeasurement(bpm: bpm, contact: contact)));
}

/// Contapassi pilotato dal test.
class FakeStepSource implements StepSource {
  // ignore: close_sinks
  final controller = StreamController<int>.broadcast();

  @override
  bool get available => true;

  @override
  Future<void> ensurePermission() async {}

  @override
  Stream<int> steps() => controller.stream;
}
