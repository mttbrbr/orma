import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/geo/elevation.dart';
import '../../core/geo/speed_series.dart';
import '../../core/stats/cadence.dart';
import '../../core/stats/heart_rate_stats.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../data/models/split.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/route_geometry.dart';
import '../../shared/widgets/hr_zone_bars.dart';
import '../../shared/widgets/lap_table.dart';
import '../../shared/widgets/orma_map.dart';
import '../../shared/widgets/profile_chart.dart';
import '../../shared/widgets/speed_chart.dart';
import '../../shared/widgets/stat.dart';
import '../export/export_menu.dart';
import '../records/records_screen.dart';
import 'run_journal.dart';
import 'same_route_section.dart';

/// Dettaglio di una corsa: mappa, riepilogo, parziali per km e velocità.
class RunDetailScreen extends ConsumerWidget {
  const RunDetailScreen({required this.runId, super.key});

  final String runId;

  Future<void> _delete(BuildContext context, WidgetRef ref, Run run) async {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.deleteTitle),
        content: Text(l.deleteBody(Fmt.date(run.startedAt, locale))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l.cancel)),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l.delete)),
        ],
      ),
    );
    if (!(ok ?? false) || !context.mounted) return;
    await ref.read(runRepositoryProvider).deleteRun(run.id);
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(content: Text(l.deleted)));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final async = ref.watch(runDetailProvider(runId));
    final run = async.value;

    return Scaffold(
      appBar: AppBar(
        title: run == null
            ? null
            : Text(
                Fmt.date(run.startedAt, locale).toUpperCase(),
                style: OrmaText.title.copyWith(fontSize: 24),
              ),
        actions: [
          if (run != null) ...[
            ExportMenu(run: run),
            if (!ref.watch(viewerModeProvider))
              IconButton(
                tooltip: l.delete,
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _delete(context, ref, run),
              ),
          ],
        ],
      ),
      body: switch (async) {
        AsyncData(value: null) => Center(child: Text(l.runNotFound)),
        AsyncData(value: final run?) => _Body(run: run),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.run});
  final Run run;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final points = run.points ?? const [];
    final series = speedSeriesFromPoints(points);
    final segments = segmentsOf(points);
    final elevation = Elevation.compute(points);
    final maxHr = ref.watch(settingsProvider.select((s) => s.maxHr));
    final hr = HeartRateStats.compute(points, maxHr: maxHr);
    final cadence = CadenceStats.compute(points);

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        SizedBox(
          height: 320,
          child: points.length < 2
              ? Center(
                  child: Text(l.noRoute, style: OrmaText.body.copyWith(color: OrmaColors.grey)),
                )
              : OrmaMap(routes: [RouteLine(segments)]),
        ),
        RecordBadges(runId: run.id),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Stat(
                      label: l.distance,
                      value: Fmt.km(run.distanceM, locale),
                      unit: l.distanceUnit,
                    ),
                  ),
                  Expanded(
                    child: Stat(
                      label: l.movingTime,
                      value: Fmt.duration(run.movingMs),
                      align: CrossAxisAlignment.end,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Stat(
                      label: l.avgPace,
                      value: Fmt.pace(run.avgPaceSecPerKm),
                      unit: l.paceUnit,
                      style: OrmaText.numberSmall.copyWith(fontSize: 34),
                    ),
                  ),
                  Expanded(
                    child: Stat(
                      label: l.maxSpeed,
                      value: Fmt.kmh(run.maxSpeed, locale),
                      unit: l.speedUnit,
                      align: CrossAxisAlignment.end,
                      style: OrmaText.numberSmall.copyWith(fontSize: 34),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Stat(
                      label: l.startTime,
                      value: Fmt.timeOfDay(run.startedAt, locale),
                      style: OrmaText.numberSmall,
                    ),
                  ),
                  Expanded(
                    child: Stat(
                      label: l.avgSpeed,
                      value: Fmt.kmh(run.avgSpeed, locale),
                      unit: l.speedUnit,
                      align: CrossAxisAlignment.center,
                      style: OrmaText.numberSmall,
                    ),
                  ),
                  Expanded(
                    child: Stat(
                      label: l.totalTime,
                      value: Fmt.duration(run.elapsedMs),
                      align: CrossAxisAlignment.end,
                      style: OrmaText.numberSmall,
                    ),
                  ),
                ],
              ),
              if (cadence != null) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Stat(
                        label: l.avgCadence,
                        value: '${cadence.avg}',
                        unit: l.cadenceUnit,
                        style: OrmaText.numberSmall,
                      ),
                    ),
                    Expanded(
                      child: Stat(
                        label: l.maxCadence,
                        value: '${cadence.max}',
                        unit: l.cadenceUnit,
                        align: CrossAxisAlignment.end,
                        style: OrmaText.numberSmall,
                      ),
                    ),
                  ],
                ),
              ],
              if (hr != null) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Stat(
                        label: l.avgHeartRate,
                        value: '${hr.avg}',
                        unit: l.bpmUnit,
                        style: OrmaText.numberSmall,
                      ),
                    ),
                    Expanded(
                      child: Stat(
                        label: l.maxHeartRate,
                        value: '${hr.max}',
                        unit: l.bpmUnit,
                        align: CrossAxisAlignment.end,
                        style: OrmaText.numberSmall,
                      ),
                    ),
                  ],
                ),
              ],
              if (elevation != null) ...[
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Stat(
                        label: l.elevationGain,
                        value: '+${elevation.gainM.round()}',
                        unit: l.metersUnit,
                        style: OrmaText.numberSmall,
                      ),
                    ),
                    Expanded(
                      child: Stat(
                        label: l.elevationLoss,
                        value: '−${elevation.lossM.round()}',
                        unit: l.metersUnit,
                        align: CrossAxisAlignment.end,
                        style: OrmaText.numberSmall,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        if (series.length > 1) ...[
          _SectionTitle(l.speedChart),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 20, 0),
            child: SpeedChart(lines: [SpeedLine(series)]),
          ),
        ],
        if (cadence != null && cadence.profile.length > 1) ...[
          _SectionTitle(l.cadence),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 20, 0),
            child: ProfileChart(profile: cadence.profile, unit: l.cadenceUnit, minSpan: 30),
          ),
        ],
        if (elevation != null && elevation.profile.length > 1) ...[
          _SectionTitle(l.elevationChart),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 20, 0),
            child: ProfileChart(profile: elevation.profile, unit: l.metersUnit),
          ),
        ],
        if (!ref.watch(viewerModeProvider)) ...[
          _SectionTitle(l.journal),
          RunJournal(run: run),
        ] else if (run.note != null || run.rpe != null || run.shoeId != null) ...[
          _SectionTitle(l.journal),
          RunJournalView(run: run),
        ],
        if (hr != null && hr.profile.length > 1) ...[
          _SectionTitle(l.heartRateChart),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 20, 0),
            child: ProfileChart(profile: hr.profile, unit: l.bpmUnit, minSpan: 30),
          ),
          _SectionTitle(l.hrZones),
          HrZoneBars(zoneMs: hr.zoneMs, maxHr: maxHr),
        ],
        if (run.laps.isNotEmpty) ...[_SectionTitle(l.lapsTitle), LapTable(laps: run.laps)],
        if (run.splits.isNotEmpty) ...[_SectionTitle(l.splits), SplitTable(splits: run.splits)],
        SameRouteSection(run: run),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
    child: Text(text, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
  );
}

/// Parziali per km: numero, ritmo, tempo e una barra proporzionale alla
/// velocità (il km più veloce riempie la riga).
class SplitTable extends StatelessWidget {
  const SplitTable({required this.splits, this.onHover, this.onTap, super.key});
  final List<RunSplit> splits;

  /// Parziale sotto il mouse (posizione nella lista), null quando esce.
  final ValueChanged<int?>? onHover;
  final ValueChanged<int>? onTap;

  Widget _interactive(int i, Widget row) => onHover == null && onTap == null
      ? row
      : MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => onHover?.call(i),
          onExit: (_) => onHover?.call(null),
          child: GestureDetector(behavior: HitTestBehavior.opaque, onTap: () => onTap?.call(i), child: row),
        );

  @override
  Widget build(BuildContext context) {
    final speeds = [for (final s in splits) s.distanceM / (s.durationMs / 1000)];
    final fastest = speeds.reduce(math.max);
    final slowest = speeds.reduce(math.min);
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Column(
      children: [
        for (var i = 0; i < splits.length; i++)
          _interactive(
            i,
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
              child: Row(
                children: [
                  SizedBox(
                    width: 48,
                    child: Text(
                      splits[i].isPartial ? Fmt.km(splits[i].distanceM, locale) : '${splits[i].index}',
                      style: OrmaText.numberSmall.copyWith(fontSize: 20, color: OrmaColors.grey),
                    ),
                  ),
                  SizedBox(
                    width: 72,
                    child: Text(
                      Fmt.pace(splits[i].paceSecPerKm),
                      style: OrmaText.numberSmall.copyWith(fontSize: 22),
                    ),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, c) {
                        // Barra minima al 25%: anche il km più lento si vede.
                        final t = fastest == slowest
                            ? 1.0
                            : 0.25 + 0.75 * (speeds[i] - slowest) / (fastest - slowest);
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            height: 10,
                            width: c.maxWidth * t,
                            color: speeds[i] == fastest ? OrmaColors.white : OrmaColors.greyMid,
                          ),
                        );
                      },
                    ),
                  ),
                  SizedBox(
                    width: 64,
                    child: Text(
                      Fmt.duration(splits[i].durationMs),
                      textAlign: TextAlign.right,
                      style: OrmaText.numberSmall.copyWith(fontSize: 20, color: OrmaColors.grey),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
