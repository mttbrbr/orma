import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/app_locale.dart';
import '../../core/coach/interval_tracker.dart';
import '../../core/coach/interval_workout.dart';
import '../../core/coach/run_coach.dart';
import '../../core/coach/run_plan.dart';
import '../../core/geo/speed_series.dart';
import '../../core/haptics.dart';
import '../../core/stats/best_efforts.dart';
import '../../core/stats/cadence.dart';
import '../../data/models/run.dart';
import '../../data/models/split.dart';
import '../../data/models/track_point.dart';
import '../../data/providers.dart';
import '../../data/repositories/run_repository.dart';
import '../../l10n/gen/app_localizations.dart';
import '../cadence/step_source.dart';
import '../heart_rate/heart_rate_monitor.dart';
import '../location/gps_hub.dart';
import '../location/gps_sample.dart';
import '../location/location_source.dart';
import '../voice/voice_coach.dart';
import 'run_session.dart';

final locationSourceProvider = Provider<LocationSource>((ref) => const GeolocatorLocationSource());

final gpsHubProvider = Provider<GpsHub>((ref) {
  final hub = GpsHub(ref.watch(locationSourceProvider));
  ref.onDispose(hub.dispose);
  return hub;
});

final voiceCoachProvider = Provider<VoiceCoach>((ref) => VoiceCoach());

/// Orologio di sistema in ms (sostituibile nei test).
final clockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final runRecorderProvider =
    NotifierProvider<RunRecorder, RecorderState>(RunRecorder.new);

/// Stato osservabile della registrazione.
@immutable
class RecorderState {
  const RecorderState({
    this.status,
    this.runId,
    this.movingMs = 0,
    this.distanceM = 0,
    this.currentSpeed,
    this.avgPace,
    this.cadence,
    this.points = const [],
    this.speedSeries = const [],
    this.splits = const [],
    this.lastSplit,
    this.fix,
    this.gpsWeak = false,
    this.revision = 0,
    this.plan = const RunPlan(),
    this.interval,
  });

  /// null = nessuna corsa in registrazione.
  final RunStatus? status;
  final String? runId;
  final int movingMs;
  final double distanceM;

  /// m/s, Doppler mediata ~12 s; null in pausa o senza dati.
  final double? currentSpeed;

  /// s/km dalla distanza filtrata.
  final double? avgPace;

  /// Passi al minuto; null in pausa, da fermi o senza sensore.
  final int? cadence;
  final List<TrackPoint> points;
  final List<SpeedSample> speedSeries;
  final List<RunSplit> splits;

  /// Ultimo km completato (per il breve avviso a schermo).
  final RunSplit? lastSplit;
  final GpsSample? fix;

  /// Nessun fix buono da più di 10 s.
  final bool gpsWeak;

  /// Cambia a ogni aggiornamento dei dati (per ridisegnare mappa e grafico).
  final int revision;

  /// Obiettivo e ritmo bersaglio della corsa in corso.
  final RunPlan plan;

  /// Fase delle ripetute in corso (null se non è un allenamento a ripetute).
  final IntervalStatus? interval;

  /// Avanzamento verso l'obiettivo (0–1), null se nessun obiettivo.
  double? get goalProgress => plan.progress(distanceM, movingMs);

  bool get isActive => status != null;
  bool get isPaused => status == RunStatus.paused || status == RunStatus.autoPaused;
}

class RunRecorder extends Notifier<RecorderState> {
  static const _persistEvery = Duration(seconds: 10);
  static const _gpsWeakAfterMs = 10000;

  RunSession? _session;
  GpsHub? _attachedHub;
  StreamSubscription<GpsSample>? _sub;
  StreamSubscription<int>? _stepSub;
  CadenceMeter _cadence = CadenceMeter();
  Timer? _ticker;
  Timer? _persistTimer;
  int _persistedCount = 0;
  int _revision = 0;
  Future<void> _ioChain = Future.value();

  /// Migliori tempi della corsa in corso e record da battere (avviso vocale).
  BestEffortTracker _efforts = BestEffortTracker();
  Map<int, int> _recordMs = const {};
  final _recordsAnnounced = <int>{};

  /// Avvisi periodici, obiettivo e ritmo bersaglio.
  RunCoach? _coach;
  RunPlan _plan = const RunPlan();

  /// Allenamento a ripetute (solo per le corse avviate con le ripetute).
  IntervalTracker? _intervals;

  /// Ripetute già salvate di una corsa recuperata.
  List<IntervalLap> _baseLaps = const [];

  List<IntervalLap> get _laps => [..._baseLaps, ...?_intervals?.laps];

  /// Scarpe della corsa in corso (quelle predefinite all'avvio).
  String? _shoeId;

  /// [recovered]: corsa ripresa dopo un crash, le ripetute non ripartono.
  void _resetCoach(double distanceM, int movingMs, {bool recovered = false}) {
    final settings = ref.read(settingsProvider);
    final plan = _plan = recovered ? settings.plan.copyWith(intervalsOn: false) : settings.plan;
    _intervals = plan.intervalsOn ? IntervalTracker(plan.workout) : null;
    _coach = plan.intervalsOn
        ? null
        : RunCoach(
            plan: plan,
            interval: settings.voiceInterval,
            distanceM: distanceM,
            movingMs: movingMs,
          );
  }

  void _tickIntervals() {
    final session = _session;
    final tracker = _intervals;
    if (session == null || tracker == null) return;
    final events = tracker.update(
      distanceM: session.distanceM,
      nowMs: _now().millisecondsSinceEpoch,
      paused: session.status == RunStatus.paused,
    );
    if (events.isEmpty) return;
    unawaited(Haptics.strong());
    final settings = ref.read(settingsProvider);
    if (settings.voiceEnabled) {
      final locale = resolveAppLocale(settings.language);
      final l = lookupAppLocalizations(locale);
      unawaited(
        ref.read(voiceCoachProvider).say(events.map((e) => intervalAnnouncement(l, e)).join(' '), locale),
      );
    }
    _emit(changed: true);
  }

  RunRepository get _repo => ref.read(runRepositoryProvider);
  DateTime _now() => ref.read(clockProvider)();

  @override
  RecorderState build() {
    ref.onDispose(() => unawaited(_detach()));
    ref.listen(settingsProvider.select((s) => s.autoPauseEnabled), (_, enabled) {
      final session = _session;
      if (session == null) return;
      session.setAutoPause(enabled, _now().millisecondsSinceEpoch);
      _emit(changed: true);
    });
    return const RecorderState();
  }

  /// Avvia una nuova corsa.
  Future<void> start() async {
    if (_session != null) return;
    final now = _now();
    final session = _session = RunSession(
      id: const Uuid().v4(),
      startedAt: now.toUtc(),
      nowMs: now.millisecondsSinceEpoch,
      autoPauseEnabled: ref.read(settingsProvider).autoPauseEnabled,
    );
    _persistedCount = 0;
    _resetEfforts(const []);
    _resetCoach(0, 0);
    _baseLaps = const [];
    final shoe = ref.read(settingsProvider).defaultShoeId;
    _shoeId = shoe.isEmpty ? null : shoe;
    _emit(changed: true);
    await _repo.upsertSummary(
      session.toRun(now: now, nowMs: now.millisecondsSinceEpoch, inProgress: true).copyWith(laps: _laps, shoeId: _shoeId),
    );
    await _attach();
  }

  /// Riprende una corsa rimasta in sospeso (app chiusa dal sistema).
  /// Parte in pausa.
  Future<void> restore(Run run) async {
    if (_session != null) return;
    _session = RunSession.restore(
      run,
      autoPauseEnabled: ref.read(settingsProvider).autoPauseEnabled,
    );
    _persistedCount = run.points?.length ?? 0;
    _resetEfforts(run.points ?? const []);
    _resetCoach(run.distanceM, run.movingMs, recovered: true);
    _baseLaps = run.laps;
    _shoeId = run.shoeId;
    _emit(changed: true);
    await _attach();
  }

  void pause() {
    final session = _session;
    if (session == null) return;
    session.pause(_now().millisecondsSinceEpoch);
    _emit(changed: true);
    _persist();
  }

  void resume() {
    final session = _session;
    if (session == null) return;
    session.resume(_now().millisecondsSinceEpoch);
    _emit(changed: true);
  }

  /// Ferma e salva. Restituisce l'id della corsa, o null se non c'era
  /// nessun punto da salvare.
  Future<String?> stop() async {
    final session = _session;
    if (session == null) return null;
    final now = _now();
    session.pause(now.millisecondsSinceEpoch);
    await _detach();
    ref.read(heartRateProvider.notifier).setRecording(false);
    _session = null;
    final run = session
        .toRun(now: now, nowMs: now.millisecondsSinceEpoch, inProgress: false)
        .copyWith(laps: _laps, shoeId: _shoeId);
    await _enqueue(() async {
      await _repo.appendPoints(
        run.id,
        _persistedCount,
        session.points.sublist(_persistedCount),
      );
      if (session.points.isEmpty) {
        await _repo.deleteRun(run.id);
      } else {
        await _repo.upsertSummary(run);
      }
    });
    state = const RecorderState();
    return session.points.isEmpty ? null : run.id;
  }

  /// Salva una corsa in sospeso senza riprenderla (senza riaccendere il
  /// GPS). La corsa termina all'ora dell'ultimo punto registrato.
  Future<String?> finalizeRecovered(Run run) async {
    final pts = run.points ?? const <TrackPoint>[];
    if (pts.isEmpty) {
      await _repo.deleteRun(run.id);
      return null;
    }
    final end = pts.last.time;
    final done = RunSession.restore(run)
        .toRun(now: end, nowMs: end.millisecondsSinceEpoch, inProgress: false)
        .copyWith(laps: run.laps, shoeId: run.shoeId);
    await _repo.upsertSummary(done);
    return run.id;
  }

  Future<void> _attach() async {
    final l = lookupAppLocalizations(resolveAppLocale(ref.read(settingsProvider).language));
    final GpsHub hub = ref.read(gpsHubProvider);
    _attachedHub = hub;
    _sub = hub.samples.listen(_onSample);
    await hub.setMode(
      GpsMode.recording,
      texts: (
        title: l.notificationTitle,
        text: l.notificationText,
        channel: l.notificationChannel,
      ),
    );
    ref.read(heartRateProvider.notifier).setRecording(true);
    final cadence = _cadence = CadenceMeter();
    _stepSub = ref.read(stepSourceProvider).steps().listen(
          (t) => cadence.add(t, _now().millisecondsSinceEpoch),
          onError: (Object e) => debugPrint('RunRecorder: passi non disponibili: $e'),
        );
    _ticker = Timer.periodic(const Duration(milliseconds: 250), (_) {
      _tickIntervals();
      _emit();
    });
    _persistTimer = Timer.periodic(_persistEvery, (_) => _persist());
  }

  /// Non usa `ref`: viene chiamato anche da `onDispose`.
  Future<void> _detach() async {
    _ticker?.cancel();
    _persistTimer?.cancel();
    _ticker = _persistTimer = null;
    final hub = _attachedHub;
    _attachedHub = null;
    unawaited(_stepSub?.cancel());
    _stepSub = null;
    final cancel = _sub?.cancel();
    _sub = null;
    await cancel;
    await hub?.setMode(GpsMode.off);
  }

  void _onSample(GpsSample s) {
    final session = _session;
    if (session == null) return;
    session.heartRate = ref.read(heartRateProvider.notifier).freshBpm;
    session.cadence = _cadence.value(_now().millisecondsSinceEpoch);
    final result = session.onSample(s, _now().millisecondsSinceEpoch);
    if (result.newSplits.isNotEmpty) {
      _announce(result.newSplits.last, session);
    }
    if (result.pointAdded) _checkRecords(session.points.last);
    final events = _coach?.update(
          distanceM: session.distanceM,
          movingMs: session.movingMs(_now().millisecondsSinceEpoch),
          speedMps: session.currentSpeed,
        ) ??
        const <CoachEvent>[];
    for (final e in events) {
      _onCoachEvent(e);
    }
    _tickIntervals();
    _emit(
      changed: true,
      lastSplit: result.newSplits.isEmpty ? null : result.newSplits.last,
    );
  }

  void _resetEfforts(List<TrackPoint> points) {
    _efforts = BestEffortTracker();
    for (final p in points) {
      _efforts.add(p.distanceM, p.movingMs);
    }
    _recordsAnnounced.clear();
    _recordMs = const {};
    // I record attuali (corse già salvate) si caricano in background.
    unawaited(() async {
      try {
        _recordMs = (await _repo.personalRecords()).bestMs;
      } catch (e) {
        debugPrint('RunRecorder: record non disponibili: $e');
      }
    }());
  }

  /// Annuncia una volta per corsa ogni record battuto.
  void _checkRecords(TrackPoint p) {
    for (final d in _efforts.add(p.distanceM, p.movingMs)) {
      final previous = _recordMs[d];
      final now = _efforts.best[d]!;
      if (previous == null || now >= previous || !_recordsAnnounced.add(d)) continue;
      final settings = ref.read(settingsProvider);
      if (!settings.voiceEnabled) continue;
      final locale = resolveAppLocale(settings.language);
      unawaited(
        ref.read(voiceCoachProvider).say(
              recordAnnouncement(lookupAppLocalizations(locale), d, now),
              locale,
            ),
      );
    }
  }

  void _onCoachEvent(CoachEvent e) {
    if (e is GoalReached || e is PaceOutOfRange) unawaited(Haptics.strong());
    final settings = ref.read(settingsProvider);
    if (!settings.voiceEnabled) return;
    final locale = resolveAppLocale(settings.language);
    final text = coachAnnouncement(
      lookupAppLocalizations(locale),
      e,
      heartRate: ref.read(heartRateProvider.notifier).freshBpm,
    );
    unawaited(ref.read(voiceCoachProvider).say(text, locale));
  }

  void _announce(RunSplit split, RunSession session) {
    final settings = ref.read(settingsProvider);
    // Il parziale si annuncia solo con gli avvisi "ogni km".
    if (!settings.voiceEnabled || settings.voiceInterval != VoiceInterval.km1 || _intervals != null) return;
    unawaited(
      ref.read(voiceCoachProvider).announceSplit(
            split,
            session.movingMs(_now().millisecondsSinceEpoch),
            resolveAppLocale(settings.language),
            heartRate: ref.read(heartRateProvider.notifier).freshBpm,
          ),
    );
  }

  /// Pubblica un nuovo stato. Dal ticker solo se il secondo è cambiato.
  void _emit({bool changed = false, RunSplit? lastSplit}) {
    final session = _session;
    if (session == null) return;
    final now = _now();
    final nowMs = now.millisecondsSinceEpoch;
    final moving = session.movingMs(nowMs);
    final fix = session.lastGoodFix;
    final gpsWeak = fix == null || nowMs - fix.timeMs > _gpsWeakAfterMs;
    if (!changed &&
        moving ~/ 1000 == state.movingMs ~/ 1000 &&
        gpsWeak == state.gpsWeak &&
        session.status == state.status) {
      return;
    }
    if (changed) _revision++;
    state = RecorderState(
      status: session.status,
      runId: session.id,
      movingMs: moving,
      distanceM: session.distanceM,
      currentSpeed: session.currentSpeed,
      avgPace: session.avgPace(nowMs),
      cadence: session.status == RunStatus.running ? _cadence.value(nowMs) : null,
      points: session.points,
      speedSeries: session.speedSeries,
      splits: session.completedSplits,
      lastSplit: lastSplit ?? state.lastSplit,
      fix: fix,
      gpsWeak: gpsWeak,
      revision: _revision,
      plan: _plan,
      interval: _intervals?.status,
    );
  }

  /// Salvataggio periodico: protegge la corsa se il sistema chiude l'app.
  void _persist() {
    final session = _session;
    if (session == null) return;
    final now = _now();
    final run = session
        .toRun(now: now, nowMs: now.millisecondsSinceEpoch, inProgress: true)
        .copyWith(laps: _laps, shoeId: _shoeId);
    final from = _persistedCount;
    final pending = session.points.sublist(from);
    _persistedCount += pending.length;
    unawaited(
      _enqueue(() async {
        await _repo.appendPoints(run.id, from, pending);
        await _repo.upsertSummary(run);
      }),
    );
  }

  /// Serializza le scritture su disco.
  Future<void> _enqueue(Future<void> Function() job) {
    return _ioChain = _ioChain.then((_) => job()).catchError((Object e, StackTrace st) {
      debugPrint('RunRecorder I/O: $e\n$st');
    });
  }
}
