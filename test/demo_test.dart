import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:orma/demo/demo_map.dart';
import 'package:orma/demo/demo_repository.dart';

void main() {
  Object? read(String name) => jsonDecode(File('web/data/$name.json').readAsStringSync());

  test('le corse della demo sono coerenti e sempre recenti', () async {
    final now = DateTime.utc(2027, 8, 12);
    final repo = DemoRunRepository.fromJson(read('runs')! as List<Object?>, now);
    final runs = await repo.listRuns();
    expect(runs, hasLength(9));
    expect(now.difference(runs.first.endedAt).inDays, inInclusiveRange(0, 7));
    for (final r in runs) {
      expect(r.splits.fold(0.0, (d, s) => d + s.distanceM), closeTo(r.distanceM, 60));
      expect(r.points, isNotEmpty);
    }
    // Il confronto deve avere più corse sullo stesso percorso.
    expect(await repo.similarRuns(runs.first.id), hasLength(greaterThanOrEqualTo(3)));
    expect((await repo.personalRecords()).efforts, hasLength(3));
  });

  test('la mappa della demo si legge', () {
    DemoCity.fromJson((read('rome')! as Map).cast<String, Object?>());
  });
}
