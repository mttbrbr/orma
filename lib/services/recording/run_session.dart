import 'dart:collection';
import 'dart:math' as math;

import '../../core/geo/geo_math.dart';
import '../../core/geo/speed_series.dart';
import '../../core/geo/speed_smoother.dart';
import '../../core/geo/split_calculator.dart';
import '../../data/models/run.dart';
import '../../data/models/split.dart';
import '../../data/models/track_point.dart';
import '../location/gps_sample.dart';
import 'auto_pause.dart';
import 'gps_filter.dart';
import 'moving_clock.dart';

enum RunStatus { running, paused, autoPaused }

/// Effetti di un fix GPS sulla sessione.
class SampleResult {
  const SampleResult({
    required this.verdict,
    this.pointAdded = false,
    this.newSplits = const [],
    this.autoPause,
  });

  final GpsVerdict verdict;
  final bool pointAdded;
  final List<RunSplit> newSplits;
  final AutoPauseEvent? autoPause;
}

/// Logica pura di una corsa in registrazione: nessun timer, nessun I/O.
///
/// Tutti i tempi `nowMs` arrivano dal chiamante (orologio di sistema in
/// produzione, valori sintetici nei test).
class RunSession {
  RunSession({
    required this.id,
    required this.startedAt,
    required int nowMs,
    this._autoPauseEnabled = true,
    GpsFilter? filter,
    AutoPauseDetector? detector,
  })  : _filter = filter ?? GpsFilter(),
        _detector = detector ?? AutoPauseDetector(),
        _clock = MovingClock() {
    _clock.start(nowMs);
  }

  /// Riprende una corsa salvata come "in corso" (app chiusa dal sistema).
  /// La sessione parte in pausa: la ripresa apre un nuovo tratto.
  RunSession.restore(Run run, {this._autoPauseEnabled = true})
      : id = run.id,
        startedAt = run.startedAt,
        _filter = GpsFilter(),
        _detector = AutoPauseDetector(),
        _clock = MovingClock(initialMs: run.movingMs),
        _status = RunStatus.paused,
        _distanceM = run.distanceM,
        _maxSpeed = run.maxSpeed {
    final pts = run.points ?? const <TrackPoint>[];
    _points.addAll(pts);
    _segment = pts.isEmpty ? 0 : pts.last.segment;
    for (final p in pts) {
      _splits.add(p.distanceM, p.movingMs);
    }
    _speedSeries.addAll(speedSeriesFromPoints(pts));
  }

  /// Sotto questa velocità Doppler (m/s) lo spostamento conta solo se
  /// supera l'incertezza del GPS: evita di accumulare "tremolio" da fermi.
  static const _movingSpeedMps = 0.8;
  static const _minStepWhenSlowM = 5.0;

  final String id;
  final DateTime startedAt;

  bool _autoPauseEnabled;
  final GpsFilter _filter;
  final AutoPauseDetector _detector;
  final MovingClock _clock;
  final _paceSmoother = SpeedSmoother();
  final _maxSmoother = SpeedSmoother(window: const Duration(seconds: 5));
  final _splits = SplitTracker()..add(0, 0);
  final _points = <TrackPoint>[];

  /// Battito attuale dalla fascia (aggiornato dal recorder), salvato nei punti.
  int? heartRate;

  /// Cadenza attuale in passi al minuto (come sopra).
  int? cadence;
  final _speedSeries = <SpeedSample>[];

  RunStatus _status = RunStatus.running;
  int _segment = 0;
  TrackPoint? _anchor;
  double _distanceM = 0;
  double _maxSpeed = 0;
  GpsSample? _prevAccepted;
  GpsSample? _lastGoodFix;

  RunStatus get status => _status;
  bool get autoPauseEnabled => _autoPauseEnabled;
  double get distanceM => _distanceM;
  double get maxSpeed => _maxSpeed;
  UnmodifiableListView<TrackPoint> get points => UnmodifiableListView(_points);
  UnmodifiableListView<SpeedSample> get speedSeries => UnmodifiableListView(_speedSeries);
  List<RunSplit> get completedSplits => _splits.splits;

  /// Ultimo fix accettato dal filtro (anche in pausa: "sei qui").
  GpsSample? get lastGoodFix => _lastGoodFix;

  int movingMs(int nowMs) => _clock.elapsedMs(nowMs);

  /// Velocità attuale: Doppler mediata sugli ultimi ~12 s.
  double? get currentSpeed => _status == RunStatus.running ? _paceSmoother.value : null;

  /// Ritmo medio in s/km, dalla distanza filtrata.
  double? avgPace(int nowMs) =>
      _distanceM < 10 ? null : movingMs(nowMs) / 1000 / (_distanceM / 1000);

  SampleResult onSample(GpsSample s, int nowMs) {
    final verdict = _filter.check(s);
    if (verdict != GpsVerdict.accepted) return SampleResult(verdict: verdict);

    final v = s.hasDopplerSpeed ? s.speed! : _derivedSpeed(_prevAccepted, s);
    _prevAccepted = s;
    _lastGoodFix = s;

    if (_status == RunStatus.paused) return SampleResult(verdict: verdict);

    AutoPauseEvent? event;
    if (_autoPauseEnabled && v != null) {
      event = _detector.update(s.timeMs, v);
      switch (event) {
        case AutoPaused(:final stillForMs):
          _status = RunStatus.autoPaused;
          _clock
            ..stop(nowMs)
            ..adjust(-stillForMs);
          _paceSmoother.reset();
          _maxSmoother.reset();
          return SampleResult(verdict: verdict, autoPause: event);
        case AutoResumed(:final movingForMs):
          _status = RunStatus.running;
          _clock
            ..start(nowMs)
            ..adjust(movingForMs);
        case null:
          break;
      }
    }
    if (_status != RunStatus.running) return SampleResult(verdict: verdict);

    if (v != null) {
      _paceSmoother.add(s.timeMs, v);
      _maxSmoother.add(s.timeMs, v);
      _maxSpeed = math.max(_maxSpeed, _maxSmoother.value ?? 0);
    }

    // Il tempo dei punti resta monotono anche dopo la correzione della
    // pausa automatica.
    final mt = math.max(_clock.elapsedMs(nowMs), _points.lastOrNull?.movingMs ?? 0);
    final added = _addIfMoved(s, v, mt);
    final newSplits = added ? _splits.add(_distanceM, mt) : const <RunSplit>[];

    final avg = _paceSmoother.value;
    if (avg != null) {
      _speedSeries.add((distanceM: _distanceM, movingMs: mt, speed: avg));
    }
    return SampleResult(
      verdict: verdict,
      pointAdded: added,
      newSplits: newSplits,
      autoPause: event,
    );
  }

  bool _addIfMoved(GpsSample s, double? v, int mt) {
    final anchor = _anchor;
    if (anchor != null) {
      final d = haversineM(anchor.lat, anchor.lng, s.lat, s.lng);
      final moving = (v ?? 0) >= _movingSpeedMps;
      if (!moving && d < math.max(_minStepWhenSlowM, s.accuracy)) return false;
      _distanceM += d;
    }
    final p = TrackPoint(
      time: s.time,
      lat: s.lat,
      lng: s.lng,
      altitude: s.altitude,
      speed: s.hasDopplerSpeed ? s.speed : v,
      accuracy: s.accuracy,
      segment: _segment,
      movingMs: mt,
      distanceM: _distanceM,
      heartRate: heartRate,
      cadence: cadence,
    );
    _points.add(p);
    _anchor = p;
    return true;
  }

  static double? _derivedSpeed(GpsSample? a, GpsSample b) {
    if (a == null) return null;
    final dt = (b.timeMs - a.timeMs) / 1000;
    if (dt <= 0) return null;
    return haversineM(a.lat, a.lng, b.lat, b.lng) / dt;
  }

  /// Pausa manuale.
  void pause(int nowMs) {
    if (_status == RunStatus.paused) return;
    _clock.stop(nowMs);
    _status = RunStatus.paused;
    _detector.reset();
    _paceSmoother.reset();
    _maxSmoother.reset();
  }

  /// Ripresa dopo una pausa manuale: inizia un nuovo tratto, la distanza
  /// percorsa durante la pausa non conta.
  void resume(int nowMs) {
    if (_status != RunStatus.paused) return;
    _status = RunStatus.running;
    _clock.start(nowMs);
    _detector.reset();
    if (_points.isNotEmpty) _segment = _points.last.segment + 1;
    _anchor = null;
  }

  /// Attiva o disattiva la pausa automatica durante la corsa.
  void setAutoPause(bool enabled, int nowMs) {
    _autoPauseEnabled = enabled;
    _detector.reset();
    if (!enabled && _status == RunStatus.autoPaused) {
      _status = RunStatus.running;
      _clock.start(nowMs);
    }
  }

  /// Fotografia della corsa per il salvataggio.
  Run toRun({required DateTime now, required int nowMs, required bool inProgress}) {
    final mt = movingMs(nowMs);
    final first = _points.firstOrNull;
    final last = _points.lastOrNull;
    return Run(
      id: id,
      startedAt: startedAt,
      endedAt: now,
      movingMs: mt,
      elapsedMs: now.difference(startedAt).inMilliseconds,
      distanceM: _distanceM,
      maxSpeed: _maxSpeed,
      splits: inProgress ? _splits.splits : _splits.finish(_distanceM, mt),
      bounds: GeoBounds.of(_points),
      startLat: first?.lat,
      startLng: first?.lng,
      endLat: last?.lat,
      endLng: last?.lng,
      inProgress: inProgress,
      updatedAt: now,
    );
  }
}
