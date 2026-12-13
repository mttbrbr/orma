/// Evento della pausa automatica.
sealed class AutoPauseEvent {
  const AutoPauseEvent();
}

/// Fermo da [stillForMs]: il tempo da fermo va tolto dal tempo in movimento.
class AutoPaused extends AutoPauseEvent {
  const AutoPaused(this.stillForMs);
  final int stillForMs;
}

/// In movimento da [movingForMs]: il tempo va riaggiunto.
class AutoResumed extends AutoPauseEvent {
  const AutoResumed(this.movingForMs);
  final int movingForMs;
}

/// Pausa automatica con isteresi: lenta a scattare, rapida a ripartire.
class AutoPauseDetector {
  AutoPauseDetector({
    this.stillSpeedMps = 1.0,
    this.moveSpeedMps = 1.5,
    this.pauseAfter = const Duration(seconds: 6),
    this.resumeAfter = const Duration(seconds: 2),
  });

  /// Sotto questa velocità (3,6 km/h) si è "fermi".
  final double stillSpeedMps;

  /// Sopra questa velocità (5,4 km/h) si è "in movimento".
  final double moveSpeedMps;

  final Duration pauseAfter;
  final Duration resumeAfter;

  /// Tolleranza sul ritmo dei fix GPS (circa 1 al secondo).
  static const _slackMs = 250;

  bool _paused = false;
  int? _belowSince;
  int? _aboveSince;

  bool get isPaused => _paused;

  /// Aggiorna con un fix ([timeMs], [speed] in m/s).
  AutoPauseEvent? update(int timeMs, double speed) {
    if (!_paused) {
      if (speed < stillSpeedMps) {
        final since = _belowSince ??= timeMs;
        final still = timeMs - since;
        if (still >= pauseAfter.inMilliseconds - _slackMs) {
          _paused = true;
          _belowSince = _aboveSince = null;
          return AutoPaused(still);
        }
      } else {
        _belowSince = null;
      }
    } else {
      if (speed > moveSpeedMps) {
        final since = _aboveSince ??= timeMs;
        final moving = timeMs - since;
        if (moving >= resumeAfter.inMilliseconds - _slackMs) {
          _paused = false;
          _belowSince = _aboveSince = null;
          return AutoResumed(moving);
        }
      } else {
        _aboveSince = null;
      }
    }
    return null;
  }

  void reset() {
    _paused = false;
    _belowSince = _aboveSince = null;
  }
}
