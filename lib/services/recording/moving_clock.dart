/// Cronometro del tempo in movimento, guidato da un orologio monotono
/// esterno (così è deterministico nei test).
class MovingClock {
  MovingClock({int initialMs = 0}) : _accMs = initialMs;

  int _accMs;
  int? _since;

  bool get isRunning => _since != null;

  void start(int nowMs) => _since ??= nowMs;

  void stop(int nowMs) {
    final since = _since;
    if (since == null) return;
    _accMs += nowMs - since;
    _since = null;
  }

  /// Corregge il tempo (es. togliere i secondi da fermo prima della
  /// pausa automatica).
  void adjust(int deltaMs) {
    _accMs += deltaMs;
    if (_accMs < 0) _accMs = 0;
  }

  int elapsedMs(int nowMs) {
    final since = _since;
    return _accMs + (since == null ? 0 : nowMs - since);
  }
}
