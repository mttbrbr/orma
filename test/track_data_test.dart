import 'package:flutter_test/flutter_test.dart';
import 'package:orma/data/models/track_point.dart';
import 'package:orma/features/desktop/track_data.dart';

/// Andata e ritorno sulla stessa strada: 100 punti da 10 m, 3 s l'uno.
List<TrackPoint> _outAndBack({bool sensors = true}) => [
      for (var i = 0; i <= 100; i++)
        TrackPoint(
          time: DateTime.utc(2026, 12, 1, 7).add(Duration(seconds: i * 3)),
          lat: 45,
          lng: 9 + (i <= 50 ? i : 100 - i) * 1e-4,
          speed: i < 50 ? 3 : 4,
          altitude: sensors ? 100 + (i <= 50 ? i : 100 - i).toDouble() : null,
          accuracy: 4,
          segment: 0,
          movingMs: i * 3000,
          distanceM: i * 10.0,
          heartRate: sensors ? 120 + i ~/ 2 : null,
        ),
    ];

void main() {
  final data = TrackData(_outAndBack());

  test('grandezze disponibili: solo quelle registrate', () {
    expect(data.metrics, [TrackMetric.pace, TrackMetric.heartRate, TrackMetric.altitude]);
    expect(TrackData(_outAndBack(sensors: false)).metrics, [TrackMetric.pace]);
    expect(TrackData(const []).metrics, isEmpty);
  });

  test('punto più vicino su distanza e tempo, anche oltre gli estremi', () {
    expect(data.indexAt(TrackAxis.distance, 104), 10);
    expect(data.indexAt(TrackAxis.distance, 106), 11);
    expect(data.indexAt(TrackAxis.time, 30000), 10);
    expect(data.indexAt(TrackAxis.distance, -5), 0);
    expect(data.indexAt(TrackAxis.distance, 99999), 100);
  });

  test('mouse sulla strada fatta due volte: resta sul verso che si segue', () {
    Offset at(int i) => Offset((i <= 50 ? i : 100 - i) * 10.0, i <= 50 ? 0 : 1);
    const cursor = Offset(300, 2);
    expect(data.indexNear(cursor, at, near: 28), 30);
    expect(data.indexNear(cursor, at, near: 73), 70);
    expect(data.indexNear(const Offset(300, 200), at), isNull);
  });

  test('numeri di un tratto', () {
    final s = data.section(data.between(0, 500));
    expect(s.distanceM, 500);
    expect(s.movingMs, 150000);
    expect(s.paceSecPerKm, 300);
    expect(s.avgHr, 132);
    expect(s.avgCadence, isNull);
    expect(s.gainM! > 40 && s.lossM! < 3, isTrue);
  });

  test('intervallo senza gli estremi', () {
    expect(data.range(TrackMetric.heartRate), (120, 170));
    final (lo, hi) = data.range(TrackMetric.heartRate, tail: 0.1);
    expect(lo > 120 && hi < 170, isTrue);
  });

  group('passo e metà corsa', () {
    /// 20 minuti: i primi 2 lentissimi, poi due metà con velocità e cadenza date.
    TrackData run((double, int) first, (double, int) second, {bool cadence = true, double? gps}) {
      var d = 0.0;
      return TrackData([
        for (var i = 0; i <= 1200; i++)
          () {
            final (v, c) = i < 120 ? (1.5, 130) : (i <= 660 ? first : second);
            if (i > 0) d += v;
            return TrackPoint(
              time: DateTime.utc(2026, 12, 1, 7).add(Duration(seconds: i)),
              lat: 45,
              lng: 9 + i * 1e-5,
              speed: i > 660 ? gps ?? v : v,
              accuracy: 4,
              segment: 0,
              movingMs: i * 1000,
              distanceM: d,
              cadence: cadence ? c : null,
            );
          }(),
      ]);
    }

    test('lunghezza del passo da velocità e cadenza', () {
      final data = run((2.5, 150), (2.5, 150));
      expect(data.metrics, contains(TrackMetric.stepLength));
      expect(data.value(TrackMetric.stepLength, 600), closeTo(100, 0.01));
      // Grafico e media dicono la stessa cosa, anche a ritmo variabile.
      final varied = run((3, 160), (2.4, 150));
      final values = [for (var i = 0; i < varied.length; i++) varied.value(TrackMetric.stepLength, i)!];
      final mean = values.reduce((a, b) => a + b) / values.length;
      expect(varied.section((0, varied.length - 1)).stepCm, closeTo(mean, 1));
      expect(stepLengthCm(0.1, 160), isNull);
      expect(stepLengthCm(3, null), isNull);
      expect(run((3, 160), (3, 160), cadence: false).metrics, [TrackMetric.pace]);
    });

    test('perché cambia il ritmo; la partenza lenta non conta', () {
      expect(run((3, 160), (3, 160)).halves!.shift, PaceShift.steady);
      final shorter = run((3, 160), (2.7, 160)).halves!;
      expect(shorter.speedChange, closeTo(-0.1, 0.005));
      expect(shorter.shift, PaceShift.step);
      expect(shorter.first.stepCm, closeTo(112.5, 0.5));
      expect(run((3, 160), (2.7, 144)).halves!.shift, PaceShift.cadence);
      expect(run((3, 160), (2.7, 152)).halves!.shift, PaceShift.both);
      expect(run((3, 160), (3.3, 160)).halves!.shift, PaceShift.step);
    });

    test('le due misure del GPS non concordano: nessun giudizio', () {
      expect(run((3, 160), (2.88, 158), gps: 3.01).halves!.shift, PaceShift.unsure);
      expect(run((3, 160), (2.88, 158), gps: 3.2).halves!.shift, PaceShift.unsure);
      // D'accordo sul calo ma non sulla causa: si nominano entrambe.
      expect(run((3, 160), (2.88, 158), gps: 2.93).halves!.shift, PaceShift.both);
    });

    test('senza cadenza si sa solo di quanto; corse corte escluse', () {
      final h = run((3, 160), (2.7, 160), cadence: false).halves!;
      expect(h.shift, isNull);
      expect(h.first.stepCm, isNull);
      expect(TrackData(_outAndBack()).halves, isNull);
    });
  });
}
