import 'dart:convert';
import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../data/models/run.dart';
import '../../data/repositories/run_repository.dart';
import '../location/gps_sample.dart';
import '../recording/run_session.dart';
import 'fit_parser.dart';
import 'imported_track.dart';
import 'xml_track_parser.dart';

/// Esito dell'importazione di più file.
class ImportReport {
  int added = 0;
  int duplicates = 0;
  int failed = 0;
}

/// Importa corse da GPX, TCX o FIT. I punti passano dalla stessa
/// [RunSession] usata in corsa: filtro GPS, pausa automatica, parziali e
/// tempo in movimento sono calcolati come per le corse registrate.
abstract final class RunImporter {
  /// Due corse che partono a meno di così sono la stessa (doppione).
  static const duplicateWindow = Duration(minutes: 2);

  /// Riconosce il formato dal contenuto (non dall'estensione).
  static ImportedTrack parse(Uint8List bytes) {
    if (FitParser.looksLikeFit(bytes)) return FitParser.parse(bytes);
    final String text;
    try {
      text = utf8.decode(bytes, allowMalformed: true);
    } catch (_) {
      throw const ImportFormatException('unreadable');
    }
    return XmlTrackParser.parse(text.replaceFirst('﻿', ''));
  }

  /// Ricostruisce la corsa dai punti del file.
  static Run build(ImportedTrack track, {String? id}) {
    final pts = track.points;
    if (pts.length < 2) throw const ImportFormatException('no track');
    final start = pts.first.time;
    final session = RunSession(
      id: id ?? const Uuid().v4(),
      startedAt: start,
      nowMs: start.millisecondsSinceEpoch,
    );
    for (final p in pts) {
      session.heartRate = p.heartRate;
      session.onSample(
        GpsSample(time: p.time, lat: p.lat, lng: p.lng, accuracy: 5, altitude: p.altitude),
        p.time.millisecondsSinceEpoch,
      );
    }
    final end = pts.last.time;
    session.pause(end.millisecondsSinceEpoch);
    final run = session.toRun(now: end, nowMs: end.millisecondsSinceEpoch, inProgress: false);
    return run.copyWith(points: session.points);
  }

  /// Importa i file in [files] (contenuti); salta doppioni e file illeggibili.
  static Future<ImportReport> importAll(RunRepository repo, Iterable<Uint8List> files) async {
    final report = ImportReport();
    final existing = (await repo.listRuns()).map((r) => r.startedAt).toList();
    for (final bytes in files) {
      try {
        final track = parse(bytes);
        if (track.isEmpty) throw const ImportFormatException('no track');
        final start = track.points.first.time;
        if (existing.any((t) => t.difference(start).abs() < duplicateWindow)) {
          report.duplicates++;
          continue;
        }
        final run = build(track);
        if ((run.points ?? const []).length < 2) throw const ImportFormatException('no track');
        await repo.upsertSummary(run.copyWith(inProgress: true));
        await repo.appendPoints(run.id, 0, run.points!);
        await repo.upsertSummary(run);
        existing.add(run.startedAt);
        report.added++;
      } catch (_) {
        report.failed++;
      }
    }
    return report;
  }
}
