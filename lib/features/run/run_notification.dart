import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/geo/geo_math.dart';
import '../../data/settings/settings.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/home/home_bridge.dart';
import '../../services/home/lock_bridge.dart';
import '../../services/recording/run_recorder.dart';
import '../../services/recording/run_session.dart';
import 'lock_view.dart';
import 'run_providers.dart';

/// Numeri della corsa nella notifica, per quando sopra il blocco non può
/// esserci Orma (c'era un'altra app davanti). Si aggiorna ogni 3 s: il tempo
/// lo fa scorrere Android da solo.
final runNotificationProvider = Provider<void>((ref) {
  final bridge = ref.watch(lockBridgeProvider);
  final locale = ref.watch(appLocaleProvider);
  final display = ref.watch(speedDisplayProvider);
  final l = lookupAppLocalizations(locale);
  ref.listen(
    runRecorderProvider.select((s) => (s.status, s.movingMs ~/ 3000)),
    (previous, next) {
      final s = ref.read(runRecorderProvider);
      if (s.isActive) {
        unawaited(bridge.updateNotification(runNotificationData(s, display, l, locale.toLanguageTag())));
      } else if (previous?.$1 != null) {
        unawaited(bridge.updateNotification(null));
      }
    },
    fireImmediately: true,
  );
});

Map<String, Object?> runNotificationData(
  RecorderState s,
  SpeedDisplay display,
  AppLocalizations l,
  String locale,
) {
  final pace = display == SpeedDisplay.pace;
  final speed = s.currentSpeed;
  return {
    'channel': l.notificationChannel,
    'title': switch (s.status) {
      RunStatus.paused => l.statusPaused,
      RunStatus.autoPaused => l.statusAutoPaused,
      _ => s.gpsWeak ? l.gpsWeak : l.statusRunning,
    },
    'paceLabel': s.isPaused ? (pace ? l.avgPace : l.avgSpeed) : (pace ? l.pace : l.speed),
    'pace': s.isPaused
        ? averageText(s, display, locale)
        : speed == null
            ? Fmt.noPace
            : (pace ? Fmt.pace(paceFromSpeed(speed)) : Fmt.kmh(speed, locale)),
    'distanceLabel': l.distanceUnit.toUpperCase(),
    'distance': Fmt.km(s.distanceM, locale),
    'timeLabel': l.time,
    'time': Fmt.duration(s.movingMs),
    'movingMs': s.movingMs,
    'running': !s.isPaused,
  };
}
