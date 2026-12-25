import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/stats/cadence.dart';
import 'package:orma/data/models/track_point.dart';

TrackPoint _p(int s, int? cadence) => TrackPoint(
      time: DateTime.utc(2026).add(Duration(seconds: s)),
      lat: 45,
      lng: 9,
      accuracy: 5,
      segment: 0,
      movingMs: s * 1000,
      distanceM: s * 3.0,
      cadence: cadence,
    );

void main() {
  test('passi regolari: 180 al minuto', () {
    final m = CadenceMeter();
    var t = 0;
    for (var i = 0; i < 60; i++) {
      m.add(t = (i * 60000 / 180).round(), t);
    }
    expect(m.value(t), 180);
  });

  test('serve qualche passo prima di mostrare un valore', () {
    final m = CadenceMeter();
    for (var i = 0; i < CadenceMeter.minSteps - 1; i++) {
      m.add(i * 400, i * 400);
    }
    expect(m.value(1200), isNull);
    m.add(1600, 1600);
    expect(m.value(1600), 150);
  });

  test('segue il cambio di ritmo entro la finestra', () {
    final m = CadenceMeter();
    var t = 0;
    for (var i = 0; i < 40; i++) {
      m.add(t += 400, t);
    }
    for (var i = 0; i < 40; i++) {
      m.add(t += 300, t);
    }
    expect(m.value(t), 200);
  });

  test('da fermi sparisce e la sosta non abbassa la cadenza alla ripartenza', () {
    final m = CadenceMeter();
    var t = 0;
    for (var i = 0; i < 20; i++) {
      m.add(t += 350, t);
    }
    expect(m.value(t + CadenceMeter.staleMs + 1), isNull);
    t += 6000;
    for (var i = 0; i < 6; i++) {
      m.add(t += 400, t);
    }
    expect(m.value(t), 150);
  });

  test('statistiche: media pesata sul tempo, massima; null senza dati', () {
    final s = CadenceStats.compute([_p(0, 160), _p(10, null), _p(20, 180), _p(30, 172)])!;
    expect(s.avg, ((160 * 20 + 180 * 10) / 30).round());
    expect(s.max, 180);
    expect(s.profile, hasLength(3));
    expect(CadenceStats.compute([_p(0, null)]), isNull);
  });
}
