import 'package:flutter_test/flutter_test.dart';
import 'package:orma/services/recording/auto_pause.dart';

void main() {
  test('pausa dopo ~6 s da fermo, ripresa dopo ~2 s in movimento', () {
    final d = AutoPauseDetector();
    var t = 0;
    AutoPauseEvent? last;
    // Corre.
    for (; t < 10; t++) {
      expect(d.update(t * 1000, 3), isNull);
    }
    // Si ferma: nessuna pausa per i primi 5 s.
    final stopAt = t;
    for (; t < stopAt + 6; t++) {
      last = d.update(t * 1000, 0.2);
      expect(last, isNull, reason: 'troppo presto a ${t - stopAt} s');
    }
    last = d.update(t * 1000, 0.2);
    expect(last, isA<AutoPaused>());
    expect((last! as AutoPaused).stillForMs, 6000);
    expect(d.isPaused, isTrue);

    // Riparte: ripresa al secondo 2.
    t++;
    final goAt = t;
    expect(d.update(t * 1000, 3), isNull);
    t++;
    expect(d.update(t * 1000, 3), isNull);
    t++;
    last = d.update(t * 1000, 3);
    expect(last, isA<AutoResumed>());
    expect((last! as AutoResumed).movingForMs, (t - goAt) * 1000);
  });

  test('camminata lenta in pausa non fa ripartire (isteresi)', () {
    final d = AutoPauseDetector();
    for (var t = 0; t <= 6; t++) {
      d.update(t * 1000, 0);
    }
    expect(d.isPaused, isTrue);
    for (var t = 7; t < 20; t++) {
      expect(d.update(t * 1000, 1.2), isNull);
    }
    expect(d.isPaused, isTrue);
  });

  test('un rallentamento breve non mette in pausa', () {
    final d = AutoPauseDetector();
    for (var t = 0; t < 4; t++) {
      d.update(t * 1000, 0.5);
    }
    d.update(4000, 3);
    for (var t = 5; t < 9; t++) {
      expect(d.update(t * 1000, 0.5), isNull);
    }
    expect(d.isPaused, isFalse);
  });
}
