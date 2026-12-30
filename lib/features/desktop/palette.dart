import 'dart:ui' show Color;

import '../../core/theme/orma_colors.dart';
import '../compare/compare_table.dart';

/// Come si colorano tracce e grafici sul PC.
enum DesktopPalette { greys, rainbow }

/// Dal valore basso (lento) a quello alto: colori accesi, leggibili sul nero.
const rainbowStops = [
  Color(0xFF00B4FF), // azzurro
  Color(0xFF00E676), // verde
  Color(0xFFFFEA00), // giallo
  Color(0xFFFF9100), // arancio
  Color(0xFFFF1744), // rosso
  Color(0xFFD500F9), // viola
];

/// Colore alla posizione [t] della scala, da 0 a 1 (oltre si ferma).
Color rainbowColor(double t) {
  final at = t.clamp(0.0, 1.0) * (rainbowStops.length - 1);
  final i = at.floor().clamp(0, rainbowStops.length - 2);
  return Color.lerp(rainbowStops[i], rainbowStops[i + 1], at - i)!;
}

/// Colore del valore [v] nella scala da [lo] a [hi]. Senza escursione vale
/// il massimo, come sulla mappa.
Color rainbowValue(double v, double lo, double hi) => rainbowColor(hi > lo ? (v - lo) / (hi - lo) : 1);

/// A colori ogni corsa del confronto ha il suo: con l'arcobaleno sul valore
/// due tracce sovrapposte non si distinguerebbero.
const _runColors = [
  Color(0xFF00B4FF),
  Color(0xFFFF9100),
  Color(0xFF00E676),
  Color(0xFFD500F9),
];

/// Segno della corsa numero [i] del confronto.
RunMark runMark(DesktopPalette palette, int i) => palette == DesktopPalette.greys
    ? greyMarks[i % greyMarks.length]
    : (color: _runColors[i % _runColors.length], dashed: false);

/// Segno di una corsa sola.
const RunMark singleMark = (color: OrmaColors.white, dashed: false);
