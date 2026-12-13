import 'dart:collection';

/// Media mobile della velocità Doppler su una finestra temporale.
///
/// Il chiamante aggiunge solo campioni con accuratezza buona: i punti
/// scartati dal filtro non entrano nella media.
class SpeedSmoother {
  SpeedSmoother({this.window = const Duration(seconds: 12)});

  final Duration window;
  final _samples = ListQueue<(int, double)>();
  double _sum = 0;

  /// Aggiunge un campione ([timeMs] in ms, [speed] in m/s).
  void add(int timeMs, double speed) {
    if (speed.isNaN || speed < 0) return;
    _samples.addLast((timeMs, speed));
    _sum += speed;
    final cutoff = timeMs - window.inMilliseconds;
    while (_samples.isNotEmpty && _samples.first.$1 < cutoff) {
      _sum -= _samples.removeFirst().$2;
    }
  }

  /// Velocità media nella finestra, null se non ci sono campioni.
  double? get value => _samples.isEmpty ? null : _sum / _samples.length;

  bool get isEmpty => _samples.isEmpty;

  void reset() {
    _samples.clear();
    _sum = 0;
  }
}
