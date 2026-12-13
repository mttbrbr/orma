import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orma/data/models/run.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/data/providers.dart';
import 'package:orma/services/sync/nocodb_client.dart';
import 'package:orma/services/sync/nocodb_controller.dart';
import 'package:orma/services/sync/nocodb_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../fakes.dart';

/// NocoDB in memoria: una base, tabelle e record, token fisso.
class FakeNoco {
  final tables = <String, List<Map<String, Object?>>>{};
  final columns = <String, Set<String>>{};
  final titles = <String, String>{};
  var nextId = 1;
  var calls = 0;

  Future<NocoResponse> call(String method, Uri uri, {Object? body}) async {
    calls++;
    final p = uri.path;
    if (p == '/api/v2/meta/bases') {
      return (200, {'list': [{'id': 'b1', 'title': 'Corsa'}]});
    }
    if (p == '/api/v2/meta/bases/b1/tables') {
      if (method == 'GET') {
        return (200, {'list': [for (final e in titles.entries) {'id': e.key, 'title': e.value}]});
      }
      final b = body! as Map;
      final id = 't${titles.length + 1}';
      titles[id] = b['title']! as String;
      tables[id] = [];
      columns[id] = {for (final c in b['columns']! as List) (c as Map)['title']! as String};
      return (200, {'id': id});
    }
    final meta = RegExp(r'^/api/v2/meta/tables/(\w+)(/columns)?$').firstMatch(p);
    if (meta != null) {
      final t = meta.group(1)!;
      if (meta.group(2) != null) {
        columns[t]!.add((body! as Map)['title']! as String);
        return (200, {});
      }
      return (200, {'columns': [for (final c in columns[t]!) {'title': c}]});
    }
    final rec = RegExp(r'^/api/v2/tables/(\w+)/records$').firstMatch(p);
    if (rec != null) {
      final rows = tables[rec.group(1)!];
      if (rows == null) return (404, {'msg': 'no table'});
      switch (method) {
        case 'GET':
          final m = RegExp(r'^\((\w+),eq,(.*)\)$').firstMatch(uri.queryParameters['where']!)!;
          return (200, {'list': [for (final r in rows) if (r[m.group(1)] == m.group(2)) {'Id': r['Id']}]});
        case 'POST':
          final row = {...(body! as Map).cast<String, Object?>(), 'Id': nextId++};
          rows.add(row);
          return (200, {'Id': row['Id']});
        case 'PATCH':
          final b = (body! as Map).cast<String, Object?>();
          final i = rows.indexWhere((r) => r['Id'] == b['Id']);
          if (i < 0) return (404, {'msg': 'record not found'});
          rows[i] = {...rows[i], ...b};
          return (200, {'Id': b['Id']});
      }
    }
    return (404, {'msg': 'unknown $p'});
  }
}

class MemoryTokenStore implements TokenStore {
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String? t) async => token = t;
}

Run _run(String id, {double km = 5}) {
  final t = DateTime.utc(2026, 12, 10, 7);
  return Run(
    id: id,
    startedAt: t,
    endedAt: t.add(const Duration(minutes: 25)),
    movingMs: 1500000,
    elapsedMs: 1500000,
    distanceM: km * 1000,
    maxSpeed: 4,
    splits: const [],
    updatedAt: t,
  );
}

void main() {
  test('polilinea: esempio ufficiale di Google', () {
    TrackPoint p(double lat, double lng) => TrackPoint(
          time: DateTime.utc(2026),
          lat: lat,
          lng: lng,
          accuracy: 1,
          segment: 0,
          movingMs: 0,
          distanceM: 0,
        );
    expect(
      NocoDbSync.encodePolyline([p(38.5, -120.2), p(40.7, -120.95), p(43.252, -126.453)]),
      '_p~iF~ps|U_ulLnnqC_mqNvxq`@',
    );
  });

  test('riga: campi principali', () {
    final row = NocoDbSync.toRow(_run('a', km: 10).copyWith(), shoeName: 'Pegasus');
    expect(row['uuid'], 'a');
    expect(row['distance_km'], 10.0);
    expect(row['moving_time'], '25:00');
    expect(row['avg_pace'], '2\'30"');
    expect(row['shoe'], 'Pegasus');
    expect(row['started_at'], '2026-12-10T07:00:00.000Z');
  });

  test('sync: crea la tabella, aggiunge colonne mancanti, non duplica', () async {
    final noco = FakeNoco();
    final repo = FakeRunRepository();
    final client = NocoDbClient('https://noco.example/', 'tok', transport: noco.call);
    await repo.upsertSummary(_run('a'));
    await repo.upsertSummary(_run('b'));
    final sync = NocoDbSync(repo, client, baseId: 'b1', tableTitle: 'Orma corse');
    expect((await sync.run()).created, 2);
    expect(noco.tables['t1'], hasLength(2));

    // Tabella vecchia senza una colonna: viene aggiunta.
    noco.columns['t1']!.remove('rpe');
    await repo.updateRunMeta('a', rpe: 8);
    final r = await sync.run();
    expect(r.updated, 1);
    expect(noco.columns['t1'], contains('rpe'));
    expect(noco.tables['t1']!.firstWhere((x) => x['uuid'] == 'a')['rpe'], 8);

    // Riga cancellata su NocoDB: viene ricreata.
    noco.tables['t1']!.removeWhere((x) => x['uuid'] == 'b');
    await repo.updateRunMeta('b', note: 'ciao');
    expect((await sync.run()).created, 1);
    expect(noco.tables['t1'], hasLength(2));

    // Niente da inviare: nessuna chiamata.
    final before = noco.calls;
    await sync.run();
    expect(noco.calls, before);
  });

  test('controller: collega, sincronizza, errori e scollega', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final noco = FakeNoco();
    final repo = FakeRunRepository();
    final tokens = MemoryTokenStore();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        runRepositoryProvider.overrideWithValue(repo),
        tokenStoreProvider.overrideWithValue(tokens),
        nocoDbClientFactoryProvider.overrideWithValue(
          (url, token) => NocoDbClient(
            url,
            token,
            transport: token == 'ok'
                ? noco.call
                : (m, u, {body}) async => (401, {'msg': 'Unauthorized'}),
          ),
        ),
      ],
    );
    addTearDown(c.dispose);
    final ctrl = c.read(nocoDbProvider.notifier);
    expect(c.read(nocoDbProvider).config.configured, isFalse);

    await expectLater(
      ctrl.probe('https://x', 'bad'),
      throwsA(isA<NocoDbException>().having((e) => e.kind, 'kind', NocoDbErrorKind.unauthorized)),
    );
    final bases = await ctrl.probe('https://x', 'ok');
    await ctrl.save(url: 'https://x', token: 'ok', base: bases.single, table: '');
    expect(tokens.token, 'ok');
    expect(prefs.getString('nocodb_url'), 'https://x');
    expect(c.read(nocoDbProvider).config.table, 'Orma corse');

    await repo.upsertSummary(_run('a'));
    final report = await ctrl.syncNow();
    expect(report!.created, 1);
    expect(c.read(nocoDbProvider).lastSync, isNotNull);
    expect(c.read(nocoDbProvider).error, isNull);

    tokens.token = 'bad';
    await repo.updateRunMeta('a', rpe: 3);
    expect(await ctrl.syncNow(), isNull);
    expect(c.read(nocoDbProvider).error, NocoDbErrorKind.unauthorized);

    await ctrl.disconnect();
    expect(tokens.token, isNull);
    expect(c.read(nocoDbProvider).config.configured, isFalse);
    expect(prefs.getString('nocodb_url'), isNull);
  });
}
