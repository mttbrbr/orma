import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/geo/geo_math.dart';
import '../../data/settings/settings.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/recording/run_recorder.dart';

/// Valori già formattati per la UI della corsa.
class LiveValues {
  LiveValues(RecorderState s, SpeedDisplay display, BuildContext context)
      : time = Fmt.duration(s.movingMs),
        distance = Fmt.km(s.distanceM, _locale(context)),
        isPace = display == SpeedDisplay.pace,
        missing = s.currentSpeed == null,
        paceOrSpeed = display == SpeedDisplay.pace
            ? Fmt.pace(paceFromSpeed(s.currentSpeed))
            : Fmt.kmh(s.currentSpeed ?? 0, _locale(context)),
        paceLabel = display == SpeedDisplay.pace
            ? AppLocalizations.of(context).pace
            : AppLocalizations.of(context).speed,
        paceUnit = display == SpeedDisplay.pace
            ? AppLocalizations.of(context).paceUnit
            : AppLocalizations.of(context).speedUnit;

  static String _locale(BuildContext context) => Localizations.localeOf(context).toLanguageTag();

  final String time;
  final String distance;
  final bool isPace;

  /// Nessuna velocità attuale (pausa o GPS non ancora pronto).
  final bool missing;
  final String paceOrSpeed;
  final String paceLabel;
  final String paceUnit;
}
