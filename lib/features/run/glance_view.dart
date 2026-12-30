import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/theme/orma_scheme_scope.dart';
import '../../core/theme/orma_text.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/cadence/step_source.dart';
import '../../services/heart_rate/heart_rate_monitor.dart';
import '../../services/home/lock_bridge.dart';
import '../../services/recording/run_recorder.dart';
import '../../shared/route_geometry.dart';
import '../../shared/widgets/route_painter.dart';
import '../../shared/widgets/stat.dart';
import 'goal_progress_bar.dart';
import 'interval_banner.dart';
import 'live_values.dart';
import 'run_controls.dart';
import 'run_providers.dart';
import 'split_banner.dart';

/// Modalità "a colpo d'occhio": tre numeri enormi, la linea del percorso
/// su nero e il pulsante da tenere premuto. Schermo sempre acceso.
class GlanceView extends ConsumerStatefulWidget {
  const GlanceView({required this.onStop, super.key});

  final Future<void> Function() onStop;

  @override
  ConsumerState<GlanceView> createState() => _GlanceViewState();
}

class _GlanceViewState extends ConsumerState<GlanceView> {
  @override
  void initState() {
    super.initState();
    _setWakelock(true);
  }

  @override
  void dispose() {
    _setWakelock(false);
    super.dispose();
  }

  static void _setWakelock(bool on) {
    unawaited(
      WakelockPlus.toggle(enable: on).catchError((Object e) => debugPrint('wakelock: $e')),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sopra il blocco lo schermo si spegne da solo, per non restare acceso in tasca.
    ref.listen(runLockedProvider, (_, locked) => _setWakelock(!locked));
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                  child: Row(
                    children: [
                      Expanded(
                        child: s.gpsWeak
                            ? Text(
                                l.gpsWeak,
                                style: OrmaText.label.copyWith(color: scheme.secondary),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              )
                            : _SensorLine(cadence: s.cadence),
                      ),
                      TextButton.icon(
                        onPressed: () => ref.read(glanceModeProvider.notifier).set(false),
                        style: TextButton.styleFrom(foregroundColor: scheme.foreground),
                        icon: const Icon(Icons.map_outlined, size: 18),
                        label: Text(l.map),
                      ),
                    ],
                  ),
                ),
                const SplitBanner(),
                const GoalProgressBar(),
                const IntervalBanner(),
                Expanded(
                  flex: 5,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _Huge(label: l.time, value: v.time),
                        _Huge(label: l.distance, value: v.distance, unit: l.distanceUnit),
                        _Huge(
                          label: v.paceLabel,
                          value: v.paceOrSpeed,
                          unit: v.paceUnit,
                          onTap: ref.read(speedDisplayProvider.notifier).toggle,
                          dimmed: v.missing,
                        ),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: RouteView(
                      routes: [RouteLine(segmentsOf(s.points))],
                      position: s.fix == null ? null : LatLng(s.fix!.lat, s.fix!.lng),
                      revision: s.revision,
                      color: scheme.foreground,
                      strokeWidth: 4,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 12),
                  child: RunControls(onStop: widget.onStop, size: 120),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Huge extends StatelessWidget {
  const _Huge({
    required this.label,
    required this.value,
    this.unit,
    this.onTap,
    this.dimmed = false,
  });
  final String label;
  final String value;
  final String? unit;
  final VoidCallback? onTap;
  final bool dimmed;

  @override
  Widget build(BuildContext context) {
    return Stat(
      dimmed: dimmed,
      label: label,
      value: value,
      unit: unit,
      style: OrmaText.hero(112),
      align: CrossAxisAlignment.center,
      onTap: onTap,
    );
  }
}

/// Battito (solo con una fascia associata) e cadenza nella barra in alto.
class _SensorLine extends ConsumerWidget {
  const _SensorLine({required this.cadence});
  final int? cadence;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final paired = ref.watch(heartRateProvider).paired;
    final scheme = OrmaSchemeScope.of(context);
    final l = AppLocalizations.of(context);
    final values = [
      if (paired) (l.heartRate, ref.read(heartRateProvider.notifier).freshBpm),
      if (ref.watch(stepSourceProvider).available) (l.cadence, cadence),
    ];
    return Text.rich(
      TextSpan(
        children: [
          for (final (i, (label, value)) in values.indexed) ...[
            TextSpan(
              text: '${i > 0 ? '   ' : ''}$label  ',
              style: TextStyle(color: scheme.secondary),
            ),
            TextSpan(
              text: value?.toString() ?? '—',
              style: OrmaText.numberSmall.copyWith(
                color: value == null ? scheme.secondary : scheme.foreground,
              ),
            ),
          ],
        ],
      ),
      style: OrmaText.label,
      maxLines: 1,
    );
  }
}
