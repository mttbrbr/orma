import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_scheme_scope.dart';
import '../../core/theme/orma_text.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/cadence/step_source.dart';
import '../../services/heart_rate/heart_rate_monitor.dart';
import '../../services/recording/run_recorder.dart';
import '../../services/recording/run_session.dart';
import '../../shared/route_geometry.dart';
import '../../shared/widgets/orma_map.dart';
import '../../shared/widgets/sparkline.dart';
import '../../shared/widgets/stat.dart';
import 'goal_progress_bar.dart';
import 'interval_banner.dart';
import 'live_values.dart';
import 'run_controls.dart';
import 'run_providers.dart';
import 'split_banner.dart';

/// Schermata durante la corsa: tempo, distanza, ritmo, mappa live e
/// grafico della velocità. In pausa i colori si invertono.
class ActiveRunView extends ConsumerWidget {
  const ActiveRunView({required this.onStop, super.key});

  final Future<void> Function() onStop;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(runRecorderProvider);
    final display = ref.watch(speedDisplayProvider);
    final v = LiveValues(s, display, context);
    final l = AppLocalizations.of(context);

    return InvertibleSurface(
      inverted: s.isPaused,
      child: Builder(
        builder: (context) {
          final scheme = OrmaSchemeScope.of(context);
          return SafeArea(
            child: Column(
              children: [
                _TopBar(state: s),
                const GoalProgressBar(),
                const IntervalBanner(),
                const SplitBanner(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Column(
                    children: [
                      Stat(
                        label: l.time,
                        value: v.time,
                        style: OrmaText.hero(84),
                        align: CrossAxisAlignment.center,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Stat(label: l.distance, value: v.distance, unit: l.distanceUnit),
                          ),
                          Expanded(
                            child: Stat(
                              label: v.paceLabel,
                              value: v.paceOrSpeed,
                              unit: v.paceUnit,
                              align: CrossAxisAlignment.end,
                              onTap: ref.read(speedDisplayProvider.notifier).toggle,
                              dimmed: v.missing,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const _HeartRateStat(),
                          if (ref.watch(stepSourceProvider).available)
                            Expanded(
                              child: Stat(
                                label: l.cadence,
                                value: s.cadence?.toString() ?? '—',
                                style: _sensorStyle,
                                align: CrossAxisAlignment.center,
                                dimmed: s.cadence == null,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Expanded(
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      border: Border.all(color: scheme.foreground.withValues(alpha: 0.35)),
                    ),
                    child: ClipRect(
                      child: OrmaMap(
                        routes: [RouteLine(segmentsOf(s.points))],
                        position: s.fix == null ? null : LatLng(s.fix!.lat, s.fix!.lng),
                        follow: true,
                        revision: s.revision,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 44,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: SpeedSparkline(
                      series: s.speedSeries,
                      revision: s.revision,
                      color: scheme.foreground,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 10),
                  child: RunControls(onStop: onStop),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TopBar extends ConsumerWidget {
  const _TopBar({required this.state});
  final RecorderState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final scheme = OrmaSchemeScope.of(context);
    final status = switch (state.status) {
      RunStatus.paused => l.statusPaused,
      RunStatus.autoPaused => l.statusAutoPaused,
      _ => l.statusRunning,
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(text: status, style: TextStyle(color: scheme.foreground)),
                  if (state.gpsWeak)
                    TextSpan(text: '   ${l.gpsWeak}', style: TextStyle(color: scheme.secondary)),
                ],
              ),
              style: OrmaText.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          TextButton.icon(
            onPressed: ref.read(glanceModeProvider.notifier).toggle,
            style: TextButton.styleFrom(foregroundColor: scheme.foreground),
            icon: const Icon(Icons.crop_square_rounded, size: 18),
            label: Text(l.glance),
          ),
        ],
      ),
    );
  }
}

/// Battito e cadenza: più piccoli di distanza e ritmo.
final _sensorStyle = OrmaText.number.copyWith(fontSize: 44);

/// Battito, solo se c'è una fascia associata. Grigio se la fascia non
/// trasmette.
class _HeartRateStat extends ConsumerWidget {
  const _HeartRateStat();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hr = ref.watch(heartRateProvider);
    if (!hr.paired) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final bpm = ref.read(heartRateProvider.notifier).freshBpm;
    return Expanded(
      child: Stat(
        label: l.heartRate,
        value: bpm?.toString() ?? '—',
        style: _sensorStyle,
        align: CrossAxisAlignment.center,
        dimmed: bpm == null,
      ),
    );
  }
}
