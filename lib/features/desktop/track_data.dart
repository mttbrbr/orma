import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:meta/meta.dart';

import '../../core/geo/elevation.dart';
import '../../core/geo/speed_series.dart';
import '../../core/stats/cadence.dart';
import '../../core/stats/heart_rate_stats.dart';
import '../../data/models/track_point.dart';

/// Grandezze che si possono leggere lungo la traccia.
enum TrackMetric { pace, heartRate, cadence, stepLength, altitude }

/// Cosa c'è sull'asse orizzontale dei grafici.
enum TrackAxis { distance, time }

/// Tratto della traccia, estremi inclusi (indici dei punti).
typedef TrackRange = (int from, int to);

/// Numeri di un tratto della corsa.
@immutable
class TrackSection {
  const TrackSection({
    required this.distanceM,
    required this.movingMs,
    this.avgHr,
    this.maxHr,
    this.avgCadence,
    this.gainM,
    this.lossM,
  });

  final double distanceM;
  final int movingMs;
  final int? avgHr;
  final int? maxHr;
  final int? avgCadence;
  final double? gainM;
  final double? lossM;

  double? get speed => movingMs <= 0 ? null : distanceM / (movingMs / 1000);
  double? get paceSecPerKm => distanceM < 10 ? null : movingMs / 1000 / (distanceM / 1000);

  /// Lunghezza media di un passo (da un piede all'altro), in cm.
  double? get stepCm => stepLengthCm(speed, avgCadence?.toDouble());
}

/// Lunghezza del passo in cm da velocità (m/s) e cadenza (passi/min), null
/// da fermi o quasi, dove il rapporto non ha senso.
double? stepLengthCm(double? speed, double? cadence) =>
    speed == null || cadence == null || speed < 0.5 || cadence < 60 ? null : speed * 60 / cadence * 100;

/// Cosa spiega il cambio di velocità tra le due metà: velocità = passi al
/// minuto × lunghezza del passo.
enum PaceShift { steady, step, cadence, both, unsure }

/// Prima e seconda metà della corsa a confronto, partenza esclusa.
@immutable
class TrackHalves {
  const TrackHalves({
    required this.firstRange,
    required this.secondRange,
    required this.first,
    required this.second,
    this.gpsSpeedChange,
  });

  final TrackRange firstRange;
  final TrackRange secondRange;
  final TrackSection first;
  final TrackSection second;

  /// Variazione secondo la velocità Doppler del GPS, misura indipendente
  /// dalla distanza (null se la traccia non la contiene).
  final double? gpsSpeedChange;

  /// Sotto questa variazione non si distingue dal rumore del GPS.
  static const _threshold = 0.02;

  /// Variazione di velocità della seconda metà (−0,03 = 3% più lenta).
  double get speedChange => second.speed! / first.speed! - 1;

  /// null se il ritmo cambia ma senza cadenza non si sa perché.
  ///
  /// Distanza e velocità Doppler possono differire di qualche punto: si
  /// afferma qualcosa solo se dicono la stessa cosa.
  PaceShift? get shift {
    final a = speedChange, b = gpsSpeedChange ?? speedChange;
    if (a.abs() < _threshold && b.abs() < _threshold) return PaceShift.steady;
    if (a.abs() < _threshold || b.abs() < _threshold || a.sign != b.sign) return PaceShift.unsure;
    final c1 = first.avgCadence, c2 = second.avgCadence;
    if (c1 == null || c2 == null || c1 == 0 || c2 == 0) return null;
    // Con i logaritmi i contributi di cadenza e passo si sommano.
    PaceShift cause(double change) => switch (math.log(c2 / c1) / math.log(1 + change)) {
          < 0.35 => PaceShift.step,
          > 0.65 => PaceShift.cadence,
          _ => PaceShift.both,
        };
    return cause(a) == cause(b) ? cause(a) : PaceShift.both;
  }
}

/// Traccia pronta per essere esplorata: valori già mediati, uno per punto.
class TrackData {
  TrackData(this.points)
      : _speed = smoothedSpeeds(points),
        _altitude = _smoothAltitude(points),
        _step = _stepLengths(points);

  final List<TrackPoint> points;
  final List<double?> _speed;
  final List<double?> _altitude;
  final List<double?> _step;
  final _sorted = <TrackMetric, List<double>>{};

  int get length => points.length;

  /// Valore della grandezza nel punto [i]. Per il ritmo è la velocità in
  /// m/s: così "più alto" vuol dire sempre "più forte".
  double? value(TrackMetric m, int i) => switch (m) {
        TrackMetric.pace => _speed[i],
        TrackMetric.heartRate => points[i].heartRate?.toDouble(),
        TrackMetric.cadence => points[i].cadence?.toDouble(),
        TrackMetric.stepLength => _step[i],
        TrackMetric.altitude => _altitude[i],
      };

  List<double> _values(TrackMetric m) => _sorted[m] ??= [
        for (var i = 0; i < length; i++) ?value(m, i),
      ]..sort();

  bool has(TrackMetric m) => _values(m).length > 1;

  List<TrackMetric> get metrics => TrackMetric.values.where(has).toList();

  /// Intervallo dei valori senza la frazione [tail] più bassa e più alta:
  /// un semaforo o un salto del GPS non schiacciano tutto il resto.
  (double, double) range(TrackMetric m, {double tail = 0}) {
    final v = _values(m);
    if (v.isEmpty) return (0, 0);
    final cut = ((v.length - 1) * tail).floor();
    return (v[cut], v[v.length - 1 - cut]);
  }

  double x(TrackAxis axis, int i) => switch (axis) {
        TrackAxis.distance => points[i].distanceM,
        TrackAxis.time => points[i].movingMs.toDouble(),
      };

  /// Punto più vicino alla posizione [v] sull'asse.
  int indexAt(TrackAxis axis, double v) {
    var lo = 0, hi = length - 1;
    while (lo < hi) {
      final mid = (lo + hi) ~/ 2;
      if (x(axis, mid) < v) {
        lo = mid + 1;
      } else {
        hi = mid;
      }
    }
    return lo > 0 && v - x(axis, lo - 1) <= x(axis, lo) - v ? lo - 1 : lo;
  }

  /// Punto più vicino al mouse, null se è oltre [maxPx].
  ///
  /// Dove la traccia ripassa sulla stessa strada ci sono più punti alla
  /// stessa distanza: vince quello più vicino a [near], così muovendosi
  /// lungo il percorso non si salta dall'andata al ritorno.
  int? indexNear(Offset cursor, Offset Function(int i) at, {int? near, double maxPx = 48}) {
    final d = [for (var i = 0; i < length; i++) (at(i) - cursor).distance];
    if (d.isEmpty) return null;
    final best = d.reduce(math.min);
    if (best > maxPx) return null;
    if (near == null) return d.indexOf(best);
    int? found;
    for (var i = 0; i < length; i++) {
      if (d[i] > best + 6) continue;
      if (found == null || (i - near).abs() < (found - near).abs()) found = i;
    }
    // Dentro il gruppo scelto si prende il punto davvero più vicino.
    var i = found!;
    while (i + 1 < length && d[i + 1] < d[i]) {
      i++;
    }
    while (i > 0 && d[i - 1] < d[i]) {
      i--;
    }
    return i;
  }

  /// Tratto tra due distanze in metri.
  TrackRange between(double fromM, double toM) =>
      (indexAt(TrackAxis.distance, fromM), indexAt(TrackAxis.distance, toM));

  TrackSection section(TrackRange r) {
    final pts = points.sublist(r.$1, r.$2 + 1);
    final hr = HeartRateStats.compute(pts, maxHr: 190);
    final elevation = Elevation.compute(pts);
    return TrackSection(
      distanceM: pts.last.distanceM - pts.first.distanceM,
      movingMs: pts.last.movingMs - pts.first.movingMs,
      avgHr: hr?.avg,
      maxHr: hr?.max,
      avgCadence: CadenceStats.compute(pts)?.avg,
      gainM: elevation?.gainM,
      lossM: elevation?.lossM,
    );
  }

  /// Partenza esclusa dal confronto tra le due metà: si parte piano (e il
  /// GPS si assesta), e il calo nel finale resterebbe nascosto.
  static const warmupMs = 2 * 60000;

  /// null se la corsa è troppo corta per dire qualcosa.
  late final TrackHalves? halves = () {
    if (length < 2) return null;
    final end = points.last.movingMs;
    if (end - warmupMs < 6 * 60000) return null;
    final a = indexAt(TrackAxis.time, warmupMs.toDouble());
    final b = indexAt(TrackAxis.time, (warmupMs + end) / 2);
    final first = section((a, b)), second = section((b, length - 1));
    if ((first.speed ?? 0) <= 0 || (second.speed ?? 0) <= 0) return null;
    final v1 = _gpsSpeed((a, b)), v2 = _gpsSpeed((b, length - 1));
    return TrackHalves(
      firstRange: (a, b),
      secondRange: (b, length - 1),
      first: first,
      second: second,
      gpsSpeedChange: v1 == null || v2 == null || v1 <= 0 ? null : v2 / v1 - 1,
    );
  }();

  /// Velocità Doppler media di un tratto, pesata sul tempo.
  double? _gpsSpeed(TrackRange r) {
    var sum = 0.0, ms = 0;
    for (var i = r.$1; i < r.$2; i++) {
      final v = points[i].speed, dt = points[i + 1].movingMs - points[i].movingMs;
      if (v == null || dt <= 0 || dt > 10000) continue;
      sum += v * dt;
      ms += dt;
    }
    return ms == 0 ? null : sum / ms;
  }

  /// Lunghezza del passo nei ±[halfMs] attorno a ogni punto.
  ///
  /// Usa la distanza percorsa, come le medie, e non la velocità istantanea
  /// del GPS: le due differiscono di qualche punto percentuale e il grafico
  /// non tornerebbe con i numeri accanto.
  static List<double?> _stepLengths(List<TrackPoint> points, {int halfMs = 10000}) {
    final out = <double?>[];
    var lo = 0, hi = -1;
    var cadenceSum = 0, cadenceCount = 0;
    for (final p in points) {
      while (hi + 1 < points.length && points[hi + 1].movingMs <= p.movingMs + halfMs) {
        final c = points[++hi].cadence;
        if (c != null) {
          cadenceSum += c;
          cadenceCount++;
        }
      }
      while (points[lo].movingMs < p.movingMs - halfMs) {
        final c = points[lo++].cadence;
        if (c != null) {
          cadenceSum -= c;
          cadenceCount--;
        }
      }
      final seconds = (points[hi].movingMs - points[lo].movingMs) / 1000;
      out.add(
        p.cadence == null || cadenceCount == 0 || seconds < halfMs / 2000
            ? null
            : stepLengthCm((points[hi].distanceM - points[lo].distanceM) / seconds, cadenceSum / cadenceCount),
      );
    }
    return out;
  }

  static List<double?> _smoothAltitude(List<TrackPoint> points) {
    final profile = Elevation.compute(points)?.profile;
    if (profile == null) return List.filled(points.length, null);
    // Il profilo ha un valore per ogni punto con la quota, nello stesso ordine.
    var k = 0;
    return [for (final p in points) p.altitude == null ? null : profile[k++].$2];
  }
}
