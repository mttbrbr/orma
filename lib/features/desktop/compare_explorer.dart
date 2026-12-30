import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../compare/compare_table.dart';
import 'chart_link.dart';
import 'compare_map.dart';
import 'desktop_controls.dart';
import 'explorer_state.dart';
import 'palette.dart';
import 'track_charts.dart';
import 'track_data.dart';

/// Confronto su PC: tracce, grafici sovrapposti e numeri nella stessa
/// schermata; il mouse legge tutte le corse nello stesso punto dell'asse.
class CompareExplorer extends ConsumerWidget {
  const CompareExplorer({required this.runIds, super.key});

  final List<String> runIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return switch (ref.watch(runsByIdsProvider(runIds.join(',')))) {
      AsyncData(:final value) when value.isNotEmpty => _Compare(
          key: ValueKey([for (final r in value) '${r.id} ${r.updatedAt}'].join(',')),
          runs: value,
        ),
      AsyncData() => Center(child: Text(l.runNotFound)),
      AsyncError(:final error) => Center(child: Text('$error')),
      _ => const SizedBox.shrink(),
    };
  }
}

class _Compare extends ConsumerStatefulWidget {
  const _Compare({required this.runs, super.key});

  final List<Run> runs;

  @override
  ConsumerState<_Compare> createState() => _CompareState();
}

class _CompareState extends ConsumerState<_Compare> with EscapeKey {
  final _focus = CompareFocus();
  late final _data = [for (final r in widget.runs) TrackData(r.points ?? const [])];

  @override
  bool escape() => _focus.escape();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final axis = ref.watch(explorerViewProvider.select((v) => v.axis));
    final palette = ref.watch(paletteProvider);
    ref.listen(explorerViewProvider.select((v) => v.axis), (_, _) => _focus.reset());
    final runs = <ComparedRun>[
      for (var i = 0; i < widget.runs.length; i++)
        (run: widget.runs[i], data: _data[i], mark: runMark(palette, i)),
    ];
    final series = <ChartSeries>[
      for (final r in runs)
        if (r.data.length > 1) (data: r.data, mark: r.mark),
    ];
    final charts = TrackCharts.metricsOf(series.map((s) => s.data)).length;

    return Column(
      children: [
        SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.compareTitle,
                    style: OrmaText.title.copyWith(fontSize: 24),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (charts > 0) const AxisToggle(),
                const SizedBox(width: 4),
                const PaletteToggle(),
              ],
            ),
          ),
        ),
        const Divider(),
        Expanded(
          child: ExplorerLayout(
            map: CompareMap(runs: runs, focus: _focus, axis: axis),
            plots: TrackCharts(series: series, link: _focus, axis: axis),
            charts: charts,
            panel: _Panel(runs: runs, focus: _focus, axis: axis),
          ),
        ),
      ],
    );
  }
}

/// Colonna dei numeri: il tratto selezionato, poi le corse intere.
class _Panel extends StatelessWidget {
  const _Panel({required this.runs, required this.focus, required this.axis});

  final List<ComparedRun> runs;
  final CompareFocus focus;
  final TrackAxis axis;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder(
            valueListenable: focus.section,
            builder: (_, section, _) => section == null
                ? const SizedBox.shrink()
                : _Section(runs: runs, range: section, axis: axis, onClear: () => focus.section.value = null),
          ),
          const SizedBox(height: 14),
          CompareTable(
            runs: [for (final r in runs) r.run],
            marks: [for (final r in runs) r.mark],
            dense: true,
          ),
          const SizedBox(height: 24),
        ],
      );
}

/// Medie di ogni corsa nel tratto scelto sui grafici.
class _Section extends StatelessWidget {
  const _Section({required this.runs, required this.range, required this.axis, required this.onClear});

  final List<ComparedRun> runs;
  final (double, double) range;
  final TrackAxis axis;
  final VoidCallback onClear;

  /// Null se la corsa non arriva al tratto.
  TrackSection? _of(TrackData data) {
    if (data.length < 2 || range.$1 >= data.x(axis, data.length - 1)) return null;
    final a = data.indexAt(axis, range.$1), b = data.indexAt(axis, range.$2);
    return a < b ? data.section((a, b)) : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final sections = [for (final r in runs) _of(r.data)];
    final title = axis == TrackAxis.distance
        ? '${Fmt.km(range.$1, locale)} – ${Fmt.km(range.$2, locale)} ${l.distanceUnit}'
        : '${Fmt.duration(range.$1.round())} – ${Fmt.duration(range.$2.round())}';

    Widget row(String label, (String, double?) Function(TrackSection s) value, {bool lowerIsBetter = false}) =>
        CompareValuesRow(
          label: label,
          values: [for (final s in sections) s == null ? (Fmt.noPace, null) : value(s)],
          lowerIsBetter: lowerIsBetter,
          dense: true,
        );
    (String, double?) number(int? v) => (v == null ? Fmt.noPace : '$v', null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          color: OrmaColors.white,
          margin: const EdgeInsets.fromLTRB(12, 14, 12, 10),
          padding: const EdgeInsets.only(left: 8),
          child: Row(
            children: [
              Expanded(
                child: Text('${l.section} $title', style: OrmaText.label.copyWith(color: OrmaColors.black)),
              ),
              IconButton(
                tooltip: l.clearSection,
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.close_rounded, size: 18, color: OrmaColors.black),
                onPressed: onClear,
              ),
            ],
          ),
        ),
        CompareHeader(runs: [for (final r in runs) r.run], marks: [for (final r in runs) r.mark], dense: true),
        const Divider(indent: 20, endIndent: 20),
        row(l.distance, (s) => (Fmt.km(s.distanceM, locale), null)),
        row(l.movingTime, (s) => (Fmt.duration(s.movingMs), null)),
        row(l.avgPace, (s) => (Fmt.pace(s.paceSecPerKm), s.paceSecPerKm), lowerIsBetter: true),
        if (sections.any((s) => s?.avgHr != null)) row(l.heartRate, (s) => number(s.avgHr)),
        if (sections.any((s) => s?.avgCadence != null)) row(l.cadence, (s) => number(s.avgCadence)),
        if (sections.any((s) => s?.stepCm != null))
          row('${l.stepLength} (${l.cmUnit})', (s) => number(s.stepCm?.round())),
        const Divider(indent: 20, endIndent: 20),
      ],
    );
  }
}
