import 'dart:async';

import 'gps_sample.dart';
import 'location_source.dart';

enum GpsMode {
  /// GPS spento.
  off,

  /// Anteprima prima della corsa (solo con l'app aperta).
  preview,

  /// Registrazione, anche a schermo spento.
  recording,
}

/// Unico proprietario dello stream GPS.
///
/// geolocator su Android tiene in cache un solo stream con le impostazioni
/// della prima chiamata: per passare dall'anteprima alla registrazione
/// (con foreground service) bisogna chiudere lo stream e riaprirlo.
class GpsHub {
  GpsHub(this._source);

  final LocationSource _source;
  final _out = StreamController<GpsSample>.broadcast();
  final _errors = StreamController<Object>.broadcast();
  StreamSubscription<GpsSample>? _sub;
  GpsMode _mode = GpsMode.off;
  GpsSample? _last;
  Future<void> _pending = Future.value();

  Stream<GpsSample> get samples => _out.stream;
  Stream<Object> get errors => _errors.stream;
  GpsMode get mode => _mode;

  /// Ultimo fix ricevuto (qualsiasi accuratezza).
  GpsSample? get last => _last;

  /// Cambia modalità. Le chiamate sono serializzate.
  Future<void> setMode(GpsMode mode, {ForegroundTexts? texts}) {
    return _pending = _pending.then((_) async {
      if (mode == _mode) return;
      await _sub?.cancel();
      _sub = null;
      _mode = mode;
      if (mode == GpsMode.off) return;
      _sub = _source
          .samples(background: mode == GpsMode.recording, texts: texts)
          .listen(
        (s) {
          _last = s;
          _out.add(s);
        },
        onError: _errors.add,
      );
    });
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    await _out.close();
    await _errors.close();
  }
}
