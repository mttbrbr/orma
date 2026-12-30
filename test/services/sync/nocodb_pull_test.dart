import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/coach/interval_workout.dart';
import 'package:orma/data/db/orma_database.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/shoe.dart';
import 'package:orma/data/models/split.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/data/repositories/sqlite_run_repository.dart';
import 'package:orma/services/sync/file_token_store.dart';
import 'package:orma/services/sync/nocodb_client.dart';
import 'package:orma/services/sync/nocodb_controller.dart';
import 'package:orma/services/sync/nocodb_pull.dart';
import 'package:orma/services/sync/nocodb_sync.dart';
import 'package:path/path.dart' as p;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'nocodb_sync_test.dart' show FakeNoco, MemoryTokenStore;

final _t0 = DateTime.utc(2026, 12, 10, 7);

Run _run(String id, {int day = 0}) {
  final t = _t0.add(Duration(days: day));
  return Run(
    id: id,
    startedAt: t,
    endedAt: t.add(const Duration(milliseconds: 610000)),
    movingMs: 600321,
    elapsedMs: 610000,
    distanceM: 2000.4,
    maxSpeed: 4.5,
    splits: const [
      RunSplit(index: 1, distanceM: 1000, durationMs: 300100),
      RunSplit(index: 2, distanceM: 1000.4, durationMs: 300221),
    ],
    laps: const [IntervalLap(index: 1, distanceM: 400, durationMs: 90000)],
    startLat: 45.4,
    startLng: 9.2,
    updatedAt: t,
  );
}

List<TrackPoint> _track({int day = 0, int n = 250}) => [
      for (var i = 0; i < n; i++)
        TrackPoint(
          time: _t0.add(Duration(days: day, seconds: i)),
          lat: 45.4 + i * 1e-5,
          lng: 9.2,
          accuracy: 4,
          segment: i ~/ 100,
          movingMs: i * 1000,
          distanceM: i * 4.0,
          speed: 3.4,
          altitude: i == 0 ? null : 100 + i / 10,
          heartRate: 140 + i % 20,
          cadence: i < 5 ? null : 170,
        ),
    ];

void main() {
  final f = databaseFactoryFfi;
  late Directory dir;
  final open = <Database>[];
  setUpAll(sqfliteFfiInit);
  setUp(() => dir = Directory.systemTemp.createTempSync('orma_pull'));
  tearDown(() async {
    for (final db in open) {
      await db.close();
    }
    open.clear();
    dir.deleteSync(recursive: true);
  });

  Future<SqliteRunRepository> repo(String name) async {
    final db = await OrmaDatabase.open(factory: f, path: p.join(dir.path, name));
    open.add(db);
    return SqliteRunRepository(db, factory: f);
  }

  /// Giro completo telefono → NocoDB → PC, uguale sul finto e sul vero.
  Future<void> roundTrip(NocoTransport? transport, String url, String token, String table) async {
    final phone = await repo('phone.db');
    final pc = await repo('pc.db');
    final writer = NocoDbClient(url, token, transport: transport);
    final baseId = (await writer.listBases()).first.id;
    final push = NocoDbSync(phone, writer, baseId: baseId, tableTitle: table);
    // Il PC deve solo leggere.
    final reader = NocoDbClient(
      url,
      token,
      transport: (method, uri, {body}) {
        expect(method, 'GET');
        return transport != null ? transport(method, uri, body: body) : _get(uri, token);
      },
    );
    final pull = NocoDbPull(pc, reader, baseId: baseId, tableTitle: table);

    await expectLater(
      pull.run(),
      throwsA(isA<NocoDbException>().having((e) => e.kind, 'kind', NocoDbErrorKind.notFound)),
    );

    final tag = DateTime.now().microsecondsSinceEpoch;
    final a = 'a-$tag', b = 'b-$tag', shoe = 's-$tag';
    await phone.upsertShoe(Shoe(id: shoe, name: 'Pegasus', createdAt: _t0, limitKm: 650, startKm: 12.5));
    for (final (id, day) in [(a, 0), (b, 1)]) {
      await phone.upsertSummary(_run(id, day: day));
      await phone.appendPoints(id, 0, _track(day: day));
    }
    await phone.updateRunMeta(a, note: 'vento, "forte"\nè dura', rpe: 7, shoeId: shoe);
    await push.run();

    final seen = <(int, int)>[];
    var r = await pull.run(onProgress: (d, t) => seen.add((d, t)));
    expect((r.added, r.updated, r.incomplete, r.missing.length), (2, 0, 0, 0));
    expect(seen, [(0, 2), (1, 2)]);

    final x = (await phone.getRun(a))!, y = (await pc.getRun(a))!;
    expect((y.startedAt, y.movingMs, y.elapsedMs), (x.startedAt, x.movingMs, x.elapsedMs));
    expect(y.distanceM, closeTo(x.distanceM, 0.001));
    expect(y.maxSpeed, closeTo(x.maxSpeed, 0.01));
    expect((y.splits.length, y.splits.last), (2, x.splits.last));
    expect((y.laps.single.durationMs, y.note, y.rpe, y.shoeId), (90000, x.note, 7, shoe));
    expect(y.bounds!.maxLat, closeTo(45.4 + 249e-5, 1e-6));
    expect(y.points, hasLength(250));
    for (final (i, q) in y.points!.indexed) {
      final o = x.points![i];
      expect((q.time, q.segment, q.movingMs, q.heartRate, q.cadence),
          (o.time, o.segment, o.movingMs, o.heartRate, o.cadence));
      expect(q.lat, closeTo(o.lat, 1e-6));
      expect(q.distanceM, closeTo(o.distanceM, 0.06));
      expect(q.speed, closeTo(o.speed!, 0.01));
      o.altitude == null ? expect(q.altitude, isNull) : expect(q.altitude, closeTo(o.altitude!, 0.06));
    }
    final s = (await pc.listShoes()).firstWhere((s) => s.shoe.id == shoe).shoe;
    expect((s.name, s.limitKm, s.startKm, s.retired), ('Pegasus', 650, 12.5, false));

    // Niente di nuovo.
    r = await pull.run();
    expect((r.added, r.updated, r.missing.length), (0, 0, 0));

    // Nota cambiata sul telefono.
    await phone.updateRunMeta(b, note: 'nuova', rpe: 3);
    await push.run();
    r = await pull.run();
    if (transport == null) expect((r.added, r.updated), (0, 1));
    if (transport == null) expect((await pc.getRun(b))!.note, 'nuova');
    expect((await pc.getRun(b))!.points, hasLength(250));

    // Eliminata sul telefono: sparisce da NocoDB, punti e parziali compresi.
    await phone.deleteRun(a);
    expect(await phone.listDeleted(), [a]);
    expect((await push.run()).deleted, 1);
    expect(await phone.listDeleted(), isEmpty);
    for (final (t, field) in [
      (table, 'uuid'),
      (NocoDbSync.pointsTable, 'run_uuid'),
      (NocoDbSync.splitsTable, 'run_uuid'),
    ]) {
      final id = (await writer.findTable(baseId, t))!;
      expect(await writer.count(id, field, a), 0);
      expect(await writer.count(id, field, b), greaterThan(0));
    }
    // Il PC lo segnala e non cancella da solo.
    r = await pull.run();
    expect(r.missing, [a]);
    expect(await pc.getRun(a), isNotNull);
    // "Tieni": non lo richiede più.
    await pc.setRemoteId(a, null);
    expect((await pull.run()).missing, isEmpty);
    // Il telefono ha ancora l'altra corsa, intatta.
    expect((await phone.getRun(b))!.points, hasLength(250));
  }

  test('telefono → NocoDB → PC', () => roundTrip(FakeNoco().call, 'https://x', 't', 'Orma corse'));

  test('NocoDB vero: telefono → NocoDB → PC', () async {
    HttpOverrides.global = null;
    await roundTrip(
      null,
      Platform.environment['ORMA_NOCODB_URL']!,
      Platform.environment['ORMA_NOCODB_TOKEN']!,
      'Orma pull ${DateTime.now().millisecondsSinceEpoch}',
    );
  }, skip: Platform.environment['ORMA_NOCODB_TOKEN'] == null ? 'ORMA_NOCODB_URL/TOKEN non impostati' : false);

  test('diario: vince la modifica più recente', () async {
    final noco = FakeNoco();
    final phone = await repo('phone.db');
    final pc = await repo('pc.db');
    final client = NocoDbClient('https://x', 't', transport: noco.call);
    final pull = NocoDbPull(pc, client, baseId: 'b1', tableTitle: 'Orma corse');
    await phone.upsertSummary(_run('a'));
    await NocoDbSync(phone, client, baseId: 'b1', tableTitle: 'Orma corse').run();
    final row = noco.tables['t1']!.single..['UpdatedAt'] = '2026-12-11 08:00:00+00:00';
    await pull.run();

    row
      ..['note'] = 'dopo'
      ..['UpdatedAt'] = '2026-12-12 08:00:00+00:00';
    expect((await pull.run()).updated, 1);
    expect((await pc.getRun('a'))!.note, 'dopo');

    // Un backup più recente di NocoDB non viene sovrascritto.
    await pc.updateRunMeta('a', note: 'dal backup');
    row['UpdatedAt'] = '2020-01-01 08:00:00+00:00';
    expect((await pull.run()).updated, 0);
    expect((await pc.getRun('a'))!.note, 'dal backup');
  });

  test('corsa inviata a metà: si aspetta che sia completa; righe estranee ignorate', () async {
    final noco = FakeNoco();
    final phone = await repo('phone.db');
    final pc = await repo('pc.db');
    final client = NocoDbClient('https://x', 't', transport: noco.call);
    final pull = NocoDbPull(pc, client, baseId: 'b1', tableTitle: 'Orma corse');
    await phone.upsertSummary(_run('a'));
    await phone.appendPoints('a', 0, _track());
    await NocoDbSync(phone, client, baseId: 'b1', tableTitle: 'Orma corse').run();
    noco.tables['t1']!.add({'Id': 999, 'title': 'riga mia', 'uuid': null});
    noco.tables['t1']!.add({'Id': 1000, 'title': 'incompleta', 'uuid': 'zz'});
    final last = noco.tables['t2']!.removeLast();

    var r = await pull.run();
    expect((r.added, r.incomplete), (0, 1));
    expect(await pc.listRuns(), isEmpty);
    noco.tables['t2']!.add(last);
    r = await pull.run();
    expect((r.added, r.incomplete), (1, 0));
  });

  test('numeri come testo e date senza fuso', () {
    final run = NocoDbPull.runFromRow({
      'Id': 4, 'uuid': 'a', 'started_at': '2026-12-10 07:00:00', 'distance_km': '5.120',
      'moving_s': '1500', 'rpe': '6', 'splits': null, 'note': '', //
    })!;
    expect((run.startedAt, run.distanceM, run.movingMs, run.rpe, run.note), (_t0, 5120, 1500000, 6, null));
  });

  test('eliminazioni: niente registrazioni scartate, ripristino annulla', () async {
    final phone = await repo('phone.db');
    await phone.upsertSummary(_run('live').copyWith(inProgress: true));
    await phone.deleteRun('live');
    expect(await phone.listDeleted(), isEmpty);

    await phone.upsertSummary(_run('a'));
    await phone.markSynced('a', remoteId: '1', at: DateTime.now());
    final backup = p.join(dir.path, 'b.db');
    await phone.backupTo(backup);
    await phone.deleteRun('a');
    expect(await phone.listDeleted(), ['a']);
    await phone.restoreFrom(backup);
    expect(await phone.listDeleted(), isEmpty);
    // Va rimandata: su NocoDB potrebbe non esserci più.
    expect((await phone.listUnsynced()).single.id, 'a');
  });

  test('migrazione da v6: corse e punti restano', () async {
    final path = p.join(dir.path, 'v6.db');
    var db = await OrmaDatabase.open(factory: f, path: path);
    var r = SqliteRunRepository(db, factory: f);
    await r.upsertSummary(_run('a'));
    await r.appendPoints('a', 0, _track());
    await db.execute('DROP TABLE deletions');
    await db.setVersion(6);
    await db.close();
    db = await OrmaDatabase.open(factory: f, path: path);
    open.add(db);
    r = SqliteRunRepository(db, factory: f);
    expect((await r.getRun('a'))!.points, hasLength(250));
    await r.deleteRun('a');
    expect(await r.listDeleted(), ['a']);
  });

  test('PC: scarica all\'avvio e non invia mai', () async {
    final noco = FakeNoco();
    final phone = await repo('phone.db');
    final pc = await repo('pc.db');
    final client = NocoDbClient('https://x', 't', transport: noco.call);
    await phone.upsertSummary(_run('a'));
    await NocoDbSync(phone, client, baseId: 'b1', tableTitle: 'Orma corse').run();
    await pc.upsertSummary(_run('solo-pc'));
    await pc.deleteRun('solo-pc');
    await pc.upsertSummary(_run('solo-pc-2'));

    SharedPreferences.setMockInitialValues({'nocodb_url': 'https://x', 'nocodb_base_id': 'b1'});
    final methods = <String>{};
    final c = ProviderContainer(
      overrides: [
        viewerModeProvider.overrideWithValue(true),
        sharedPreferencesProvider.overrideWithValue(await SharedPreferences.getInstance()),
        runRepositoryProvider.overrideWithValue(pc),
        tokenStoreProvider.overrideWithValue(MemoryTokenStore()..token = 'ok'),
        nocoDbClientFactoryProvider.overrideWithValue(
          (url, token) => NocoDbClient(url, token, transport: (m, u, {body}) {
            methods.add(m);
            return noco.call(m, u, body: body);
          }),
        ),
      ],
    );
    addTearDown(c.dispose);
    c.read(nocoDbProvider);
    await Future<void>.delayed(Duration.zero);
    await c.read(nocoDbProvider.notifier).syncNow();
    final s = c.read(nocoDbProvider);
    expect((s.pulled!.added, s.error, s.syncing, s.progress), (1, null, false, null));
    // Una corsa mai stata su NocoDB non è "eliminata".
    expect(s.pulled!.missing, isEmpty);
    expect(await pc.listRuns(), hasLength(2));
    expect(methods, {'GET'});
    expect(noco.tables['t1'], hasLength(1));
  });

  test('token su file leggibile solo dall\'utente', () async {
    final path = p.join(dir.path, 'token');
    final store = FileTokenStore(path);
    expect(await store.read(), isNull);
    await store.write('segreto');
    expect(await store.read(), 'segreto');
    expect(FileStat.statSync(path).modeString(), 'rw-------');
    await store.write(null);
    expect(File(path).existsSync(), isFalse);
  });
}

Future<NocoResponse> _get(Uri uri, String token) async {
  // Stesso trasporto del client, ma solo in lettura.
  final c = HttpClient();
  try {
    final req = await c.getUrl(uri);
    req.headers.set('xc-token', token);
    final res = await req.close();
    return (res.statusCode, jsonDecode(await res.transform(utf8.decoder).join()) as Object?);
  } finally {
    c.close();
  }
}
