import 'package:meta/meta.dart';

import '../../core/coach/run_plan.dart';

enum AppLanguage { system, it, en }

/// Cosa mostrare come indicatore di andatura.
enum SpeedDisplay { pace, speed }

@immutable
class Settings {
  const Settings({
    this.language = AppLanguage.system,
    this.voiceEnabled = true,
    this.autoPauseEnabled = true,
    this.speedDisplay = SpeedDisplay.pace,
    this.cartoKey = '',
    this.hrDeviceId = '',
    this.hrDeviceName = '',
    this.maxHr = 190,
    this.voiceInterval = VoiceInterval.km1,
    this.plan = const RunPlan(),
    this.defaultShoeId = '',
  });

  final AppLanguage language;
  final bool voiceEnabled;
  final bool autoPauseEnabled;
  final SpeedDisplay speedDisplay;

  /// Chiave API CARTO per lo sfondo della mappa (vuota = solo traccia su nero).
  final String cartoKey;

  /// Fascia cardio associata (vuoto = nessuna).
  final String hrDeviceId;
  final String hrDeviceName;

  /// Frequenza cardiaca massima, per le zone.
  final int maxHr;

  bool get hasHrDevice => hrDeviceId.isNotEmpty;

  /// Ogni quanto parlano gli avvisi vocali.
  final VoiceInterval voiceInterval;

  /// Obiettivo e ritmo bersaglio (l'ultimo usato).
  final RunPlan plan;

  /// Scarpe assegnate alle nuove corse (vuoto = nessuna).
  final String defaultShoeId;

  Settings copyWith({
    AppLanguage? language,
    bool? voiceEnabled,
    bool? autoPauseEnabled,
    SpeedDisplay? speedDisplay,
    String? cartoKey,
    String? hrDeviceId,
    String? hrDeviceName,
    int? maxHr,
    VoiceInterval? voiceInterval,
    RunPlan? plan,
    String? defaultShoeId,
  }) =>
      Settings(
        language: language ?? this.language,
        voiceEnabled: voiceEnabled ?? this.voiceEnabled,
        autoPauseEnabled: autoPauseEnabled ?? this.autoPauseEnabled,
        speedDisplay: speedDisplay ?? this.speedDisplay,
        cartoKey: cartoKey ?? this.cartoKey,
        hrDeviceId: hrDeviceId ?? this.hrDeviceId,
        hrDeviceName: hrDeviceName ?? this.hrDeviceName,
        maxHr: maxHr ?? this.maxHr,
        voiceInterval: voiceInterval ?? this.voiceInterval,
        plan: plan ?? this.plan,
        defaultShoeId: defaultShoeId ?? this.defaultShoeId,
      );

  @override
  bool operator ==(Object other) =>
      other is Settings &&
      other.language == language &&
      other.voiceEnabled == voiceEnabled &&
      other.autoPauseEnabled == autoPauseEnabled &&
      other.speedDisplay == speedDisplay &&
      other.cartoKey == cartoKey &&
      other.hrDeviceId == hrDeviceId &&
      other.hrDeviceName == hrDeviceName &&
      other.maxHr == maxHr &&
      other.voiceInterval == voiceInterval &&
      other.plan == plan &&
      other.defaultShoeId == defaultShoeId;

  @override
  int get hashCode => Object.hash(
        language,
        voiceEnabled,
        autoPauseEnabled,
        speedDisplay,
        cartoKey,
        hrDeviceId,
        hrDeviceName,
        maxHr,
        voiceInterval,
        plan,
        defaultShoeId,
      );
}
