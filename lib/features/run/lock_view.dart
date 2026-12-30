import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/stats/heart_rate_stats.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_scheme_scope.dart';
import '../../core/theme/orma_text.dart';
import '../../data/providers.dart';
import '../../data/settings/settings.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/cadence/step_source.dart';
import '../../services/heart_rate/heart_rate_monitor.dart';
import '../../services/home/lock_bridge.dart';
import '../../services/recording/run_recorder.dart';
import '../../services/recording/run_session.dart';
import '../../shared/widgets/stat.dart';
import 'live_values.dart';
import 'run_providers.dart';

/// Copre tutta l'app (anche dialoghi e altre schermate) con [LockView]
/// finché il telefono è bloccato durante una corsa.
class LockGuard extends ConsumerWidget {
  const LockGuard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locked = ref.watch(runLockedProvider);
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeSemantics(excluding: locked, child: child),
        if (locked) const LockView(),
      ],
    );
  }
}

/// I numeri della corsa sopra il blocco schermo, dal più grande: ritmo,
/// distanza, tempo. Il battito ha il colore della zona. Nessun pulsante, così in tasca non si tocca nulla.
class LockView extends ConsumerStatefulWidget {
  const LockView({super.key});

  @override
  ConsumerState<LockView> createState() => _LockViewState();
}

class _LockViewState extends ConsumerState<LockView> {
  /// L'ora va avanti anche in pausa, quando la corsa non si aggiorna.
  late final Timer _clock;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _clock.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(runRecorderProvider);
    final display = ref.watch(speedDisplayProvider);
    final v = LiveValues(s, display, context);
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final paired = ref.watch(heartRateProvider).paired;
    final bpm = paired ? ref.read(heartRateProvider.notifier).freshBpm : null;
    final maxHr = ref.watch(settingsProvider.select((s) => s.maxHr));
    final zone = bpm == null ? null : HeartRateStats.zoneOf(bpm, maxHr);
    final hasCadence = ref.watch(stepSourceProvider).available;

    return Material(
      // Assorbe i tocchi: sotto c'è la schermata con PAUSA e STOP.
      child: AbsorbPointer(
        child: InvertibleSurface(
          inverted: s.isPaused,
          child: Builder(
            builder: (context) {
              final scheme = OrmaSchemeScope.of(context);
              final label = OrmaText.label.copyWith(fontSize: 16, color: scheme.secondary);
              final line = BorderSide(color: scheme.secondary.withValues(alpha: 0.35));
              return SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Expanded(
                            child: Text(
                              switch (s.status) {
                                RunStatus.paused => l.statusPaused,
                                RunStatus.autoPaused => l.statusAutoPaused,
                                _ => s.gpsWeak ? l.gpsWeak : l.statusRunning,
                              },
                              style: label,
                            ),
                          ),
                          Text(
                            Fmt.timeOfDay(DateTime.now(), locale),
                            style: OrmaText.numberSmall.copyWith(color: scheme.foreground),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Da fermi il ritmo attuale non esiste: si mostra il medio.
                            Stat(
                              label: s.isPaused ? (v.isPace ? l.avgPace : l.avgSpeed) : v.paceLabel,
                              value: s.isPaused
                                  ? averageText(s, display, locale)
                                  : (v.missing ? Fmt.noPace : v.paceOrSpeed),
                              dimmed: !s.isPaused && v.missing,
                              style: OrmaText.hero(176),
                              align: CrossAxisAlignment.center,
                            ),
                            Stat(
                              label: l.distance,
                              value: v.distance,
                              unit: l.distanceUnit,
                              style: OrmaText.hero(124),
                              align: CrossAxisAlignment.center,
                            ),
                            Stat(
                              label: l.time,
                              value: v.time,
                              style: OrmaText.hero(88),
                              align: CrossAxisAlignment.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (paired || hasCadence)
                      DecoratedBox(
                        decoration: BoxDecoration(border: Border(top: line, bottom: line)),
                        child: Row(
                          children: [
                            if (paired)
                              Expanded(
                                child: _Sensor(
                                  label: zone == null ? l.heartRate : '${l.heartRate} · Z${zone + 1}',
                                  value: bpm,
                                  fill: zone == null ? null : OrmaColors.hrZones[zone],
                                ),
                              ),
                            if (hasCadence)
                              Expanded(child: _Sensor(label: l.cadence, value: s.cadence)),
                          ],
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(l.lockPhone, style: label),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Media della corsa fin qui, come ritmo o velocità.
String averageText(RecorderState s, SpeedDisplay display, String locale) {
  final pace = s.avgPace;
  if (display == SpeedDisplay.pace) return Fmt.pace(pace);
  return pace == null || pace <= 0 ? Fmt.noPace : Fmt.kmh(1000 / pace, locale);
}

class _Sensor extends StatelessWidget {
  const _Sensor({required this.label, required this.value, this.fill});

  final String label;
  final int? value;

  /// Fondo colorato, con testo nero; null = fondo della schermata.
  final Color? fill;

  @override
  Widget build(BuildContext context) {
    final scheme = OrmaSchemeScope.of(context);
    final onFill = fill == null ? null : OrmaColors.black;
    return Container(
      color: fill,
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            style: OrmaText.label.copyWith(fontSize: 16, color: onFill ?? scheme.secondary),
          ),
          const SizedBox(height: 4),
          Text(
            value?.toString() ?? Fmt.noPace,
            style: OrmaText.number.copyWith(
              fontSize: 52,
              color: onFill ?? (value == null ? scheme.secondary : scheme.foreground),
            ),
          ),
        ],
      ),
    );
  }
}
