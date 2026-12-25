// Prova contro un NocoDB vero, solo se configurato:
// ORMA_NOCODB_URL=http://localhost:18080 ORMA_NOCODB_TOKEN=… flutter test test/services/sync
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/shoe.dart';
import 'package:orma/data/models/split.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/services/sync/nocodb_client.dart';
import 'package:orma/services/sync/nocodb_sync.dart';

import '../../fakes.dart';

void main() {
  final url = Platform.environment['ORMA_NOCODB_URL'];
  final token = Platform.environment['ORMA_NOCODB_TOKEN'];

  // flutter_test finge ogni richiesta HTTP (risponde 400): qui serve la rete vera.
  setUp(() => HttpOverrides.global = null);

  test('NocoDB vero: crea tabella, inserisce, aggiorna senza duplicare', () async {
    final client = NocoDbClient(url!, token!);
    final bases = await client.listBases();
    expect(bases, isNotEmpty);
    final base = bases.first;
    final title = 'Orma test ${DateTime.now().millisecondsSinceEpoch}';
    // Le tabelle di punti e parziali sono condivise: si parte puliti.
    for (final t in [NocoDbSync.pointsTable, NocoDbSync.splitsTable]) {
      final id = await client.findTable(base.id, t);
      if (id == null) continue;
      await client.deleteRecords(id, await client.listIds(id, 'run_uuid', 'c0ffee00-0000-4000-8000-000000000001'));
    }

    final repo = FakeRunRepository();
    final t0 = DateTime.utc(2026, 12, 13, 7, 30);
    final run = Run(
      id: 'c0ffee00-0000-4000-8000-000000000001',
      startedAt: t0,
      endedAt: t0.add(const Duration(minutes: 30)),
      movingMs: 1800000,
      elapsedMs: 1850000,
      distanceM: 6000,
      maxSpeed: 4.2,
      splits: const [
        RunSplit(index: 1, distanceM: 1000, durationMs: 300000),
        RunSplit(index: 2, distanceM: 1000, durationMs: 290000),
      ],
      updatedAt: t0,
    );
    await repo.upsertSummary(run);
    await repo.appendPoints(run.id, 0, [
      for (var i = 0; i < 1200; i++)
        TrackPoint(
          time: t0.add(Duration(seconds: i)),
          lat: 45.4 + i * 1e-4,
          lng: 9.2,
          accuracy: 4,
          segment: 0,
          movingMs: i * 1000,
          distanceM: i * 2.0,
          altitude: 120,
          heartRate: 150,
        ),
    ]);
    await repo.upsertShoe(Shoe(id: 's', name: 'Pegasus', createdAt: t0));
    await repo.updateRunMeta(run.id, note: 'Prova', rpe: 6, shoeId: 's');

    final sync = NocoDbSync(repo, client, baseId: base.id, tableTitle: title);
    final first = await sync.run();
    expect(first.created, 1);
    expect(first.points, 1200);
    final pts = (await client.findTable(base.id, NocoDbSync.pointsTable))!;
    expect(await client.count(pts, 'run_uuid', run.id), 1200);
    final spl = (await client.findTable(base.id, NocoDbSync.splitsTable))!;
    expect(await client.count(spl, 'run_uuid', run.id), 2);
    final shoesT = (await client.findTable(base.id, NocoDbSync.shoesTable))!;
    expect(await client.count(shoesT, 'shoe_id', 's'), 1);

    // Invio interrotto: si cancellano 700 punti, al giro dopo si rifanno.
    final ids = await client.listIds(pts, 'run_uuid', run.id);
    expect(ids, hasLength(1200));
    await client.deleteRecords(pts, ids.take(700).toList());
    expect((await sync.run(all: true)).points, 1200);
    expect(await client.count(pts, 'run_uuid', run.id), 1200);
    expect(repo.runs[run.id]!.remoteId, isNotNull);

    // Già sincronizzata: niente da fare.
    expect((await sync.run()).total, 0);

    // Nota cambiata: si aggiorna la stessa riga.
    await repo.updateRunMeta(run.id, note: 'Prova 2', rpe: 7, shoeId: 's');
    final second = await sync.run();
    expect(second.updated, 1);

    // Stato perso (reinstallazione): la ritrova con l'uuid.
    repo.forgetSync(run.id);
    final third = await sync.run();
    expect(third.updated, 1);
    expect(third.created, 0);

    final table = (await client.findTable(base.id, title))!;
    final id = await client.findRecordId(table, 'uuid', run.id);
    expect('$id', repo.runs[run.id]!.remoteId);
  }, skip: url == null || token == null ? 'ORMA_NOCODB_URL/TOKEN non impostati' : false);
}
