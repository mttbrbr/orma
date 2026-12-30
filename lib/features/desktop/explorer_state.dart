import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format/formatters.dart';
import '../../core/geo/geo_math.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import 'chart_window.dart';
import 'palette.dart';
import 'track_data.dart';

/// Cosa si sta guardando, condiviso tra mappa, grafici e parziali: chi
/// passa il mouse da una parte lo vede anche nelle altre.
class ExplorerFocus {
  /// Punto sotto il mouse.
  final hover = ValueNotifier<int?>(null);

  /// Tratto selezionato trascinando su un grafico o cliccando un parziale.
  final section = ValueNotifier<TrackRange?>(null);

  /// Tratto evidenziato di passaggio (mouse su un parziale).
  final peek = ValueNotifier<TrackRange?>(null);

  /// Ciò che cambia l'aspetto della traccia sulla mappa.
  late final Listenable changesTrack = Listenable.merge([section, peek]);

  /// Parte dell'asse ingrandita nei grafici (null = tutta la corsa).
  final window = ValueNotifier<XWindow?>(null);

  /// Esc: prima toglie il tratto, poi lo zoom. Falso se non c'era niente.
  bool escape() {
    if (section.value != null) {
      section.value = null;
    } else if (window.value != null) {
      window.value = null;
    } else {
      return false;
    }
    return true;
  }

  void dispose() {
    window.dispose();
    hover.dispose();
    section.dispose();
    peek.dispose();
  }
}

/// Preferenze di visualizzazione, mantenute passando da una corsa all'altra.
typedef ExplorerView = ({TrackMetric? shade, TrackAxis axis});

final explorerViewProvider = NotifierProvider<ExplorerViewController, ExplorerView>(ExplorerViewController.new);

class ExplorerViewController extends Notifier<ExplorerView> {
  @override
  ExplorerView build() => (shade: TrackMetric.pace, axis: TrackAxis.distance);

  /// Grandezza che dà l'intensità alla traccia (null = traccia bianca).
  void setShade(TrackMetric? m) => state = (shade: m, axis: state.axis);

  void setAxis(TrackAxis a) => state = (shade: state.shade, axis: a);
}

/// Grigi o arcobaleno, ricordato tra un avvio e l'altro.
final paletteProvider = NotifierProvider<PaletteController, DesktopPalette>(PaletteController.new);

class PaletteController extends Notifier<DesktopPalette> {
  static const key = 'desktop_palette';

  @override
  DesktopPalette build() =>
      DesktopPalette.values.asNameMap()[ref.watch(sharedPreferencesProvider).getString(key)] ?? DesktopPalette.greys;

  void set(DesktopPalette p) {
    state = p;
    ref.read(sharedPreferencesProvider).setString(key, p.name);
  }
}

extension TrackMetricText on TrackMetric {
  String label(AppLocalizations l) => switch (this) {
        TrackMetric.pace => l.pace,
        TrackMetric.heartRate => l.heartRate,
        TrackMetric.cadence => l.cadence,
        TrackMetric.stepLength => l.stepLength,
        TrackMetric.altitude => l.altitude,
      };

  String unit(AppLocalizations l) => switch (this) {
        TrackMetric.pace => l.paceUnit,
        TrackMetric.heartRate => l.bpmUnit,
        TrackMetric.cadence => l.cadenceUnit,
        TrackMetric.stepLength => l.cmUnit,
        TrackMetric.altitude => l.metersUnit,
      };

  /// Valore senza unità; per il ritmo [v] è la velocità in m/s.
  String format(double? v) => switch (this) {
        _ when v == null => Fmt.noPace,
        TrackMetric.pace => Fmt.pace(paceFromSpeed(v)),
        _ => '${v.round()}',
      };
}
