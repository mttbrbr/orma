import 'package:flutter_test/flutter_test.dart';
import 'package:orma/services/location/gps_sample.dart';
import 'package:orma/services/recording/gps_filter.dart';

import 'sim.dart';

void main() {
  test('scarta accuratezza scarsa', () {
    final f = GpsFilter();
    final sim = GpsSim();
    expect(f.check(sim.step(3, accuracy: 35)), GpsVerdict.poorAccuracy);
    expect(f.check(sim.step(3, accuracy: 8)), GpsVerdict.accepted);
  });

  test('scarta fix fuori ordine', () {
    final f = GpsFilter();
    final sim = GpsSim();
    final a = sim.step(3);
    expect(f.check(a), GpsVerdict.accepted);
    expect(f.check(a), GpsVerdict.stale);
  });

  test('scarta i salti e si riallinea dopo salti consecutivi', () {
    final f = GpsFilter();
    final sim = GpsSim();
    expect(f.check(sim.step(3)), GpsVerdict.accepted);
    // Salto di 200 m in 1 s.
    final jump = sim.step(200);
    expect(f.check(jump), GpsVerdict.jump);
    // Il percorso prosegue dalla nuova posizione: dopo 5 "salti" la
    // posizione nuova viene accettata come riferimento.
    var verdict = GpsVerdict.jump;
    for (var i = 0; i < 4; i++) {
      verdict = f.check(sim.step(3));
    }
    expect(verdict, GpsVerdict.accepted);
  });

  test('tollera piccoli spostamenti dentro l\'incertezza', () {
    final f = GpsFilter();
    final t = DateTime.utc(2026);
    expect(
      f.check(GpsSample(time: t, lat: 45, lng: 9, accuracy: 15)),
      GpsVerdict.accepted,
    );
    // 20 m in 1 s, ma con 15 m di incertezza: non è un salto.
    expect(
      f.check(
        GpsSample(
          time: t.add(const Duration(seconds: 1)),
          lat: 45 + 20 / GpsSim.metersPerDegLat,
          lng: 9,
          accuracy: 15,
        ),
      ),
      GpsVerdict.accepted,
    );
  });
}
