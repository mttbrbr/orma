import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show AppLifecycleListener, AppLifecycleState, WidgetsBinding;

import '../../data/providers.dart';
import 'heart_rate_source.dart';

final heartRateSourceProvider = Provider<HeartRateSource>((ref) => BluetoothHeartRateSource());

/// Orologio per la freschezza delle letture (sostituibile nei test).
final heartRateClockProvider = Provider<DateTime Function()>((ref) => DateTime.now);

final heartRateProvider = NotifierProvider<HeartRateMonitor, HeartRateState>(HeartRateMonitor.new);

@immutable
class HeartRateState {
  const HeartRateState({this.paired = false, this.connected = false, this.bpm, this.at});

  /// C'è una fascia associata nelle impostazioni.
  final bool paired;
  final bool connected;
  final int? bpm;

  /// Ora dell'ultima lettura.
  final DateTime? at;

  HeartRateState copyWith({bool? connected, int? bpm, DateTime? at}) => HeartRateState(
        paired: paired,
        connected: connected ?? this.connected,
        bpm: bpm ?? this.bpm,
        at: at ?? this.at,
      );
}

/// Collegamento alla fascia cardio associata.
///
/// Resta collegata mentre l'app è in primo piano o mentre si registra una
/// corsa (anche a schermo spento); altrimenti si scollega per non
/// consumare batteria.
class HeartRateMonitor extends Notifier<HeartRateState> {
  /// Una lettura più vecchia di così non vale più (fascia tolta o lontana).
  static const staleAfter = Duration(seconds: 5);

  // Annullata in _disconnect().
  // ignore: cancel_subscriptions
  StreamSubscription<HrEvent>? _sub;
  bool _foreground = true;
  bool _recording = false;

  @override
  HeartRateState build() {
    final id = ref.watch(settingsProvider.select((s) => s.hrDeviceId));
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    final listener = AppLifecycleListener(
      onStateChange: (s) {
        _foreground = s == AppLifecycleState.resumed;
        _update();
      },
    );
    ref.onDispose(() {
      listener.dispose();
      unawaited(_disconnect());
    });
    unawaited(_disconnect());
    // Il collegamento parte dopo la costruzione dello stato.
    scheduleMicrotask(_update);
    return HeartRateState(paired: id.isNotEmpty);
  }

  String get _deviceId => ref.read(settingsProvider).hrDeviceId;

  /// Battito recente, o null se la fascia non trasmette da qualche secondo.
  int? get freshBpm {
    final at = state.at;
    if (!state.connected || at == null) return null;
    final age = ref.read(heartRateClockProvider)().difference(at);
    return age <= staleAfter ? state.bpm : null;
  }

  /// Il recorder tiene la fascia collegata per tutta la corsa.
  void setRecording(bool recording) {
    _recording = recording;
    _update();
  }

  void _update() {
    final want = _deviceId.isNotEmpty && (_foreground || _recording);
    if (want && _sub == null) {
      _sub = ref.read(heartRateSourceProvider).connect(_deviceId).listen(
        (e) {
          switch (e) {
            case HrConnectionChanged(:final connected):
              state = state.copyWith(connected: connected);
            case HrReading(:final measurement):
              // Senza contatto con la pelle il valore non è affidabile.
              if (measurement.contact == false || measurement.bpm <= 0) return;
              state = state.copyWith(
                connected: true,
                bpm: measurement.bpm,
                at: ref.read(heartRateClockProvider)(),
              );
          }
        },
        onError: (Object e) => debugPrint('HeartRate: $e'),
      );
    } else if (!want && _sub != null) {
      unawaited(_disconnect());
    }
  }

  Future<void> _disconnect() async {
    final sub = _sub;
    _sub = null;
    if (sub == null) return;
    await sub.cancel();
    if (ref.mounted) state = HeartRateState(paired: state.paired);
  }
}
