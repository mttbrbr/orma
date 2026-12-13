import 'package:flutter_test/flutter_test.dart';
import 'package:orma/core/geo/speed_smoother.dart';

void main() {
  test('media sugli ultimi 12 secondi', () {
    final s = SpeedSmoother();
    expect(s.value, isNull);
    for (var t = 0; t <= 12; t++) {
      s.add(t * 1000, 3);
    }
    expect(s.value, 3);
    // 12 s dopo, i vecchi campioni sono usciti dalla finestra.
    for (var t = 13; t <= 25; t++) {
      s.add(t * 1000, 4);
    }
    expect(s.value, 4);
  });

  test('ignora velocità non valide', () {
    final s = SpeedSmoother()
      ..add(0, -1)
      ..add(1000, double.nan);
    expect(s.value, isNull);
    s.add(2000, 2);
    expect(s.value, 2);
  });

  test('reset', () {
    final s = SpeedSmoother()..add(0, 3);
    s.reset();
    expect(s.isEmpty, isTrue);
  });
}
