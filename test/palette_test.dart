import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:orma/features/desktop/palette.dart';

/// Tinta che scende senza salti dall'azzurro, passando sotto lo zero.
double _hue(double t) {
  final h = HSVColor.fromColor(rainbowColor(t)).hue;
  return h > 240 ? h - 360 : h;
}

void main() {
  test('i colori chiave, dall’azzurro al viola', () {
    for (var i = 0; i < rainbowStops.length; i++) {
      expect(rainbowColor(i / (rainbowStops.length - 1)), rainbowStops[i]);
    }
    expect(rainbowColor(0), const Color(0xFF00B4FF));
    expect(rainbowColor(1), const Color(0xFFD500F9));
  });

  test('sempre nello stesso ordine', () {
    for (var i = 0; i < 100; i++) {
      expect(_hue((i + 1) / 100), lessThan(_hue(i / 100)), reason: '$i');
    }
  });

  test('oltre gli estremi si ferma', () {
    expect(rainbowColor(-3), rainbowColor(0));
    expect(rainbowColor(7), rainbowColor(1));
    expect(rainbowValue(10, 2, 4), rainbowColor(1));
    expect(rainbowValue(3, 2, 4), rainbowColor(0.5));
    // Senza escursione, come sulla mappa.
    expect(rainbowValue(3, 3, 3), rainbowColor(1));
  });
}
