import 'package:flutter/foundation.dart';

import 'chart_window.dart';
import 'explorer_state.dart';
import 'track_data.dart';

/// Ciò che i grafici leggono e scrivono, in unità dell'asse: così valgono
/// per una corsa sola come per il confronto.
abstract interface class ChartLink {
  /// Parte dell'asse visibile.
  ValueNotifier<XWindow?> get window;

  /// Cambia con il mouse e con il tratto.
  Listenable get changes;

  /// Posizione letta sull'asse.
  double? hoverX(TrackAxis axis);

  /// Punto di [data] alla posizione letta, null se la corsa non ci arriva.
  int? hoverIndex(TrackData data, TrackAxis axis);

  void hoverAt(TrackAxis axis, double? x);

  /// Tratto evidenziato.
  XWindow? sectionX(TrackAxis axis);

  void selectX(TrackAxis axis, XWindow? section);
}

/// Una corsa: punto e tratto sono indici, che servono a mappa e parziali.
class RunLink implements ChartLink {
  RunLink(this.data, this.focus) : changes = Listenable.merge([focus.hover, focus.section, focus.peek]);

  final TrackData data;
  final ExplorerFocus focus;

  @override
  final Listenable changes;

  @override
  ValueNotifier<XWindow?> get window => focus.window;

  @override
  double? hoverX(TrackAxis axis) => switch (focus.hover.value) {
        final i? => data.x(axis, i),
        null => null,
      };

  @override
  int? hoverIndex(TrackData data, TrackAxis axis) => focus.hover.value;

  @override
  void hoverAt(TrackAxis axis, double? x) => focus.hover.value = x == null ? null : data.indexAt(axis, x);

  @override
  XWindow? sectionX(TrackAxis axis) => switch (focus.section.value ?? focus.peek.value) {
        final r? => (data.x(axis, r.$1), data.x(axis, r.$2)),
        null => null,
      };

  @override
  void selectX(TrackAxis axis, XWindow? section) {
    if (section == null) {
      focus.section.value = null;
      return;
    }
    final a = data.indexAt(axis, section.$1), b = data.indexAt(axis, section.$2);
    focus.section.value = a < b ? (a, b) : null;
  }
}

/// Confronto: punto e tratto sono posizioni sull'asse, uguali per tutte le
/// corse.
class CompareFocus implements ChartLink {
  final hover = ValueNotifier<double?>(null);
  final section = ValueNotifier<XWindow?>(null);

  @override
  final window = ValueNotifier<XWindow?>(null);

  @override
  late final Listenable changes = Listenable.merge([hover, section]);

  @override
  double? hoverX(TrackAxis axis) => hover.value;

  @override
  int? hoverIndex(TrackData data, TrackAxis axis) => indexIn(data, axis, hover.value);

  /// Punto di [data] alla posizione [x], null oltre la fine della corsa.
  static int? indexIn(TrackData data, TrackAxis axis, double? x) =>
      x == null || data.length < 2 || x > data.x(axis, data.length - 1) ? null : data.indexAt(axis, x);

  @override
  void hoverAt(TrackAxis axis, double? x) => hover.value = x;

  @override
  XWindow? sectionX(TrackAxis axis) => section.value;

  @override
  void selectX(TrackAxis axis, XWindow? r) => section.value = r;

  /// Cambiando asse le posizioni non valgono più.
  void reset() {
    hover.value = null;
    section.value = null;
    window.value = null;
  }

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
    hover.dispose();
    section.dispose();
    window.dispose();
  }
}
