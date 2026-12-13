import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/stats/best_efforts.dart';

void main() {
  test('passo costante: tempo proporzionale alla distanza', () {
    final t = BestEffortTracker();
    // 3 m/s per 4000 s = 12 km, un punto al secondo.
    for (var i = 0; i <= 4000; i++) {
      t.add(i * 3.0, i * 1000);
    }
    expect(t.best[1000], closeTo(333333, 1));
    expect(t.best[5000], closeTo(1666667, 1));
    expect(t.best[10000], closeTo(3333333, 1));
    expect(t.best.containsKey(21097), isFalse);
  });

  test('trova il km più veloce a metà corsa', () {
    final t = BestEffortTracker(distancesM: const [1000]);
    var d = 0.0;
    var ms = 0;
    void run(double mps, int seconds) {
      for (var i = 0; i < seconds; i++) {
        d += mps;
        ms += 1000;
        t.add(d, ms);
      }
    }

    t.add(0, 0);
    run(2.5, 600); // 1,5 km lenti
    run(4, 300); // 1,2 km veloci
    run(2.5, 600);
    expect(t.best[1000], 250000);
  });

  test('segnala quando il record migliora', () {
    final t = BestEffortTracker(distancesM: const [1000]);
    expect(t.add(0, 0), isEmpty);
    expect(t.add(500, 200000), isEmpty);
    expect(t.add(1000, 400000), [1000]);
    expect(t.add(1500, 500000), [1000]); // 1000 m in 300 s (da 500 a 1500)
    expect(t.add(2000, 900000), isEmpty);
    expect(t.best[1000], 300000);
  });

  test('i tempi di pausa non contano (tempo in movimento)', () {
    final t = BestEffortTracker(distancesM: const [1000]);
    t.add(0, 0);
    t.add(500, 150000);
    t.add(500, 150000); // pausa: tempo in movimento fermo
    t.add(1000, 300000);
    expect(t.best[1000], 300000);
  });
}
