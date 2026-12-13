import 'package:shared_preferences/shared_preferences.dart';

import '../../core/coach/interval_workout.dart';
import '../../core/coach/run_plan.dart';
import 'settings.dart';

class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _kLanguage = 'language';
  static const _kVoice = 'voice_enabled';
  static const _kAutoPause = 'auto_pause_enabled';
  static const _kSpeedDisplay = 'speed_display';
  static const _kCartoKey = 'carto_key';
  static const _kHrId = 'hr_device_id';
  static const _kHrName = 'hr_device_name';
  static const _kMaxHr = 'max_hr';
  static const _kVoiceInterval = 'voice_interval';
  static const _kGoal = 'plan_goal';
  static const _kGoalDistance = 'plan_goal_distance_m';
  static const _kGoalTime = 'plan_goal_time_ms';
  static const _kTargetPace = 'plan_target_pace';
  static const _kPaceMin = 'plan_pace_min_s';
  static const _kPaceMax = 'plan_pace_max_s';
  static const _kIntervalsOn = 'plan_intervals_on';
  static const _kWorkout = 'plan_workout';
  static const _kDefaultShoe = 'default_shoe_id';

  /// Chiave passata alla build (`--dart-define=CARTO_KEY=...`), usata se
  /// nelle impostazioni non ce n'è una.
  static const _buildCartoKey = String.fromEnvironment('CARTO_KEY');

  Settings load() {
    const d = Settings();
    T byName<T extends Enum>(List<T> values, String? name, T fallback) =>
        values.where((v) => v.name == name).firstOrNull ?? fallback;
    return Settings(
      language: byName(AppLanguage.values, _prefs.getString(_kLanguage), d.language),
      voiceEnabled: _prefs.getBool(_kVoice) ?? d.voiceEnabled,
      autoPauseEnabled: _prefs.getBool(_kAutoPause) ?? d.autoPauseEnabled,
      speedDisplay:
          byName(SpeedDisplay.values, _prefs.getString(_kSpeedDisplay), d.speedDisplay),
      cartoKey: _prefs.getString(_kCartoKey) ?? _buildCartoKey,
      hrDeviceId: _prefs.getString(_kHrId) ?? d.hrDeviceId,
      hrDeviceName: _prefs.getString(_kHrName) ?? d.hrDeviceName,
      maxHr: _prefs.getInt(_kMaxHr) ?? d.maxHr,
      voiceInterval:
          byName(VoiceInterval.values, _prefs.getString(_kVoiceInterval), d.voiceInterval),
      plan: RunPlan(
        goal: byName(GoalKind.values, _prefs.getString(_kGoal), d.plan.goal),
        goalDistanceM: _prefs.getDouble(_kGoalDistance) ?? d.plan.goalDistanceM,
        goalTimeMs: _prefs.getInt(_kGoalTime) ?? d.plan.goalTimeMs,
        targetPace: _prefs.getBool(_kTargetPace) ?? d.plan.targetPace,
        paceMinSec: _prefs.getInt(_kPaceMin) ?? d.plan.paceMinSec,
        paceMaxSec: _prefs.getInt(_kPaceMax) ?? d.plan.paceMaxSec,
        intervalsOn: _prefs.getBool(_kIntervalsOn) ?? d.plan.intervalsOn,
        workout: IntervalWorkout.decode(_prefs.getString(_kWorkout)),
      ),
      defaultShoeId: _prefs.getString(_kDefaultShoe) ?? d.defaultShoeId,
    );
  }

  Future<void> save(Settings s) async {
    await _prefs.setString(_kLanguage, s.language.name);
    await _prefs.setBool(_kVoice, s.voiceEnabled);
    await _prefs.setBool(_kAutoPause, s.autoPauseEnabled);
    await _prefs.setString(_kSpeedDisplay, s.speedDisplay.name);
    await _prefs.setString(_kCartoKey, s.cartoKey.trim());
    await _prefs.setString(_kHrId, s.hrDeviceId);
    await _prefs.setString(_kHrName, s.hrDeviceName);
    await _prefs.setInt(_kMaxHr, s.maxHr);
    await _prefs.setString(_kVoiceInterval, s.voiceInterval.name);
    await _prefs.setString(_kGoal, s.plan.goal.name);
    await _prefs.setDouble(_kGoalDistance, s.plan.goalDistanceM);
    await _prefs.setInt(_kGoalTime, s.plan.goalTimeMs);
    await _prefs.setBool(_kTargetPace, s.plan.targetPace);
    await _prefs.setInt(_kPaceMin, s.plan.paceMinSec);
    await _prefs.setInt(_kPaceMax, s.plan.paceMaxSec);
    await _prefs.setBool(_kIntervalsOn, s.plan.intervalsOn);
    await _prefs.setString(_kWorkout, s.plan.workout.encode());
    await _prefs.setString(_kDefaultShoe, s.defaultShoeId);
  }
}
