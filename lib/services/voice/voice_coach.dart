import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_ui/material_ui.dart' show Locale;

import '../../core/coach/interval_tracker.dart';
import '../../core/coach/interval_workout.dart';
import '../../core/coach/run_coach.dart';
import '../../core/format/formatters.dart';
import '../../data/models/split.dart';
import '../../l10n/gen/app_localizations.dart';

/// Testo dell'annuncio a ogni km (separato dalla sintesi per i test).
String splitAnnouncement(AppLocalizations l, RunSplit split, int totalMovingMs, {int? heartRate}) {
  final text = l.voiceSplit(
    l.voiceKm(split.index),
    spokenDuration(l, totalMovingMs),
    spokenPace(l, split.paceSecPerKm),
  );
  return heartRate == null ? text : '$text ${l.voiceHeartRate(heartRate)}';
}

/// Testo dell'annuncio di un nuovo record personale.
String recordAnnouncement(AppLocalizations l, int distanceM, int ms) {
  final distance = switch (distanceM) {
    21097 => l.voiceHalfMarathon,
    42195 => l.voiceMarathon,
    _ => l.voiceDistanceKm(distanceM ~/ 1000),
  };
  return l.voiceRecord(distance, spokenDuration(l, ms));
}

/// Testo per un evento del coach (avvisi periodici, obiettivo, ritmo).
String coachAnnouncement(AppLocalizations l, CoachEvent e, {int? heartRate}) {
  final text = switch (e) {
    DistanceAlert(:final distanceM, :final movingMs, :final intervalPaceSecPerKm) => l.voiceDistanceAlert(
        spokenKm(l, distanceM),
        spokenDuration(l, movingMs),
        spokenPace(l, intervalPaceSecPerKm),
      ),
    TimeAlert(:final distanceM, :final movingMs, :final avgPaceSecPerKm) => l.voiceTimeAlert(
        spokenDuration(l, movingMs),
        spokenKm(l, distanceM),
        avgPaceSecPerKm == null ? '-' : spokenPace(l, avgPaceSecPerKm),
      ),
    GoalHalfway() => l.voiceGoalHalfway,
    GoalReached() => l.voiceGoalReached,
    PaceOutOfRange(:final tooSlow, :final paceSecPerKm) =>
      tooSlow ? l.voiceTooSlow(spokenPace(l, paceSecPerKm)) : l.voiceTooFast(spokenPace(l, paceSecPerKm)),
  };
  final withHr = e is DistanceAlert || e is TimeAlert;
  return withHr && heartRate != null ? '$text ${l.voiceHeartRate(heartRate)}' : text;
}

/// Testo per un evento delle ripetute.
String intervalAnnouncement(AppLocalizations l, IntervalEvent e) => switch (e) {
      LapCompleted(:final lap) => l.voiceLapDone(
          spokenDuration(l, lap.durationMs),
          lap.paceSecPerKm == null ? '-' : spokenPace(l, lap.paceSecPerKm!),
        ),
      PhaseStarted(:final phase, :final repeats) => switch (phase.type) {
          PhaseType.warmup => l.voiceWarmup(spokenStep(l, phase.step)),
          PhaseType.work => l.voiceWork(phase.index, repeats, spokenStep(l, phase.step)),
          PhaseType.recovery => l.voiceRecovery(spokenStep(l, phase.step)),
          PhaseType.cooldown => l.voiceCooldown(spokenStep(l, phase.step)),
          PhaseType.done => l.voiceWorkoutDone,
        },
    };

/// Durata o distanza di una fase, a voce.
String spokenStep(AppLocalizations l, WorkoutStep step) => switch (step.kind) {
      StepKind.time => spokenDuration(l, step.value.round()),
      StepKind.distance => spokenMeters(l, step.value),
    };

/// "400 metri", "1 chilometro", "1 chilometro e mezzo".
String spokenMeters(AppLocalizations l, double meters) =>
    meters >= 1000 && meters % 500 == 0 ? spokenKm(l, meters) : l.voiceMeters(meters.round());

/// Distanza a voce: "2 chilometri", "2,5 chilometri" (mezzi km, a voce).
String spokenKm(AppLocalizations l, double meters) {
  final halves = (meters / 500).round();
  if (halves.isEven) return l.voiceDistanceKm(halves ~/ 2);
  return l.voiceDistanceKmHalf(halves ~/ 2);
}

String spokenDuration(AppLocalizations l, int ms) {
  final total = (ms / 1000).round();
  final h = total ~/ 3600;
  final m = (total % 3600) ~/ 60;
  final s = total % 60;
  final parts = [
    if (h > 0) l.voiceHours(h),
    if (m > 0) l.voiceMinutes(m),
    if (s > 0 || (h == 0 && m == 0)) l.voiceSeconds(s),
  ];
  return parts.join(l.voiceAnd);
}

String spokenPace(AppLocalizations l, double secPerKm) {
  final parts = Fmt.paceParts(secPerKm);
  if (parts == null) return '-';
  final (m, s) = parts;
  final duration = [
    if (m > 0) l.voiceMinutes(m),
    if (s > 0 || m == 0) l.voiceSeconds(s),
  ].join(l.voiceAnd);
  return l.voicePace(duration);
}

/// Avvisi vocali. Gli errori della sintesi non devono mai interrompere la
/// registrazione: vengono solo loggati.
class VoiceCoach {
  VoiceCoach({FlutterTts? tts}) : _tts = tts ?? FlutterTts();

  final FlutterTts _tts;
  bool _configured = false;
  String? _language;

  Future<void> _prepare(Locale locale) async {
    if (!_configured) {
      if (Platform.isIOS) {
        await _tts.setSharedInstance(true);
        // Abbassa la musica durante l'annuncio e funziona a schermo spento
        // (richiede "audio" in UIBackgroundModes).
        await _tts.setIosAudioCategory(
          IosTextToSpeechAudioCategory.playback,
          [
            IosTextToSpeechAudioCategoryOptions.duckOthers,
            IosTextToSpeechAudioCategoryOptions.interruptSpokenAudioAndMixWithOthers,
          ],
          IosTextToSpeechAudioMode.voicePrompt,
        );
      } else if (Platform.isAndroid) {
        await _tts.setAudioAttributesForNavigation();
      }
      await _tts.setSpeechRate(0.5);
      await _tts.awaitSpeakCompletion(true);
      _configured = true;
    }
    final tag = locale.languageCode == 'it' ? 'it-IT' : 'en-US';
    if (tag != _language) {
      await _tts.setLanguage(tag);
      _language = tag;
    }
  }

  /// Gli annunci vanno in coda: uno non interrompe quello precedente
  /// (es. parziale del km e nuovo record nello stesso istante).
  Future<void> say(String text, Locale locale) {
    final next = _queue.then((_) async {
      try {
        await _prepare(locale);
        await _tts.speak(text, focus: true);
      } catch (e, st) {
        debugPrint('VoiceCoach: $e\n$st');
      }
    });
    _queue = next;
    return next;
  }

  Future<void> _queue = Future.value();

  Future<void> announceSplit(RunSplit split, int totalMovingMs, Locale locale, {int? heartRate}) => say(
        splitAnnouncement(lookupAppLocalizations(locale), split, totalMovingMs, heartRate: heartRate),
        locale,
      );

  Future<void> stop() async {
    try {
      await _tts.stop();
    } catch (_) {}
  }
}
