import 'dart:math' as math;

/// Parte dell'asse orizzontale visibile nei grafici, in unità dell'asse
/// (metri o millisecondi). Null vuol dire tutta la corsa.
typedef XWindow = (double from, double to);

/// Ingrandisce ([factor] < 1) o allarga la finestra lasciando fermo
/// [anchor], il punto sotto il mouse. Non esce da [full] e non scende sotto
/// [minSpan]; tornata larga quanto tutta la corsa è null.
XWindow? zoomWindow(
  XWindow? window, {
  required XWindow full,
  required double anchor,
  required double factor,
  required double minSpan,
}) {
  final (from, to) = window ?? full;
  final whole = full.$2 - full.$1;
  if (to <= from || whole <= 0) return null;
  final span = ((to - from) * factor).clamp(math.min(minSpan, whole), whole).toDouble();
  // Gli arrotondamenti non devono lasciare uno zoom invisibile.
  if (span >= whole * 0.999) return null;
  return _inside(anchor - (anchor - from) / (to - from) * span, span, full);
}

/// Sposta la finestra di [delta] unità dell'asse, fermandosi agli estremi.
XWindow? panWindow(XWindow? window, {required XWindow full, required double delta}) =>
    window == null ? null : _inside(window.$1 + delta, window.$2 - window.$1, full);

XWindow _inside(double from, double span, XWindow full) {
  final start = math.max(full.$1, math.min(from, full.$2 - span));
  return (start, start + span);
}
