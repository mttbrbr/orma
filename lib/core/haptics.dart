import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

/// Vibrazioni dei pulsanti "tieni premuto".
abstract final class Haptics {
  static bool? _hasVibrator;
  static bool? _hasAmplitude;

  static Future<void> _init() async {
    if (_hasVibrator != null) return;
    try {
      _hasVibrator = await Vibration.hasVibrator();
      _hasAmplitude = await Vibration.hasAmplitudeControl();
    } catch (_) {
      _hasVibrator = false;
      _hasAmplitude = false;
    }
  }

  /// Vibrazione leggera: inizio della pressione.
  static Future<void> light() async {
    await _init();
    if (_hasVibrator!) {
      await Vibration.vibrate(duration: 18, amplitude: _hasAmplitude! ? 70 : -1);
    } else {
      await HapticFeedback.lightImpact();
    }
  }

  /// Vibrazione decisa: azione completata.
  static Future<void> strong() async {
    await _init();
    if (_hasVibrator!) {
      await Vibration.vibrate(
        pattern: const [0, 70, 60, 110],
        intensities: _hasAmplitude! ? const [0, 255, 0, 255] : const [],
      );
    } else {
      await HapticFeedback.heavyImpact();
    }
  }

  static Future<void> cancel() async {
    try {
      await Vibration.cancel();
    } catch (_) {}
  }
}
