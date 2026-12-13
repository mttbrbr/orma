import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/providers.dart';
import '../../data/settings/settings.dart';

/// Modalità "a colpo d'occhio" attiva.
final glanceModeProvider = NotifierProvider<GlanceMode, bool>(GlanceMode.new);

class GlanceMode extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void set(bool value) => state = value;
}

/// Ritmo o velocità: parte dall'impostazione predefinita, si cambia con un
/// tocco durante la corsa.
final speedDisplayProvider = NotifierProvider<SpeedDisplayToggle, SpeedDisplay>(
  SpeedDisplayToggle.new,
);

class SpeedDisplayToggle extends Notifier<SpeedDisplay> {
  @override
  SpeedDisplay build() => ref.watch(settingsProvider.select((s) => s.speedDisplay));

  void toggle() =>
      state = state == SpeedDisplay.pace ? SpeedDisplay.speed : SpeedDisplay.pace;
}
