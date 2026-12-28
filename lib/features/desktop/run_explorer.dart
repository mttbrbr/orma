import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/geo/elevation.dart';
import '../../core/stats/cadence.dart';
import '../../core/stats/heart_rate_stats.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/widgets/hr_zone_bars.dart';
import '../../shared/widgets/lap_table.dart';
import '../export/export_menu.dart';
import '../history/run_detail_screen.dart' show SplitTable;
import '../history/run_journal.dart';
import '../history/same_route_section.dart';
import '../records/records_screen.dart' show RecordBadges;
import 'explorer_map.dart';
import 'explorer_state.dart';
import 'track_charts.dart';
import 'track_data.dart';

/// Una corsa sul PC: mappa, grafici e numeri nella stessa schermata,
/// collegati tra loro.
class RunExplorer extends ConsumerWidget {
  const RunExplorer({required this.runId, required this.onOpen, required this.onCompare, super.key});

  final String runId;
  final ValueChanged<String> onOpen;
  final ValueChanged<List<String>> onCompare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return switch (ref.watch(runDetailProvider(runId))) {
      AsyncData(value: null) => Center(child: Text(l.runNotFound)),
      AsyncData(value: final run?) => _Explorer(
          key: ValueKey((run.id, run.updatedAt)),
          run: run,
          onOpen: onOpen,
          onCompare: onCompare,
        ),
      AsyncError(:final error) => Center(child: Text('$error')),
      _ => const SizedBox.shrink(),
    };
  }
}

class _Explorer extends ConsumerStatefulWidget {
  const _Explorer({required this.run, required this.onOpen, required this.onCompare, super.key});

  final Run run;
  final ValueChanged<String> onOpen;
  final ValueChanged<List<String>> onCompare;

  @override
  ConsumerState<_Explorer> createState() => _ExplorerState();
}

class _ExplorerState extends ConsumerState<_Explorer> {
  final _focus = ExplorerFocus();
  late final _data = TrackData(widget.run.points ?? const []);

  bool get _hasTrack => _data.length > 1;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    _focus.dispose();
    super.dispose();
  }

  /// Esc toglie la selezione del tratto.
  bool _onKey(KeyEvent e) {
    if (e is! KeyDownEvent || e.logicalKey != LogicalKeyboardKey.escape) return false;
    if (_focus.section.value == null) return false;
    _focus.section.value = null;
    return true;
  }

  /// Tratto coperto da un parziale.
  TrackRange? _splitRange(int i) {
    if (!_hasTrack) return null;
    final from = widget.run.splits.take(i).fold<double>(0, (d, s) => d + s.distanceM);
    final r = _data.between(from, from + widget.run.splits[i].distanceM);
    return r.$1 < r.$2 ? r : null;
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final axis = ref.watch(explorerViewProvider.select((v) => v.axis));
    final charts = _data.metrics.length;

    final map = _hasTrack
        ? ExplorerMap(data: _data, focus: _focus)
        : Center(child: Text(l.noRoute, style: OrmaText.body.copyWith(color: OrmaColors.grey)));
    final plots = TrackCharts(data: _data, focus: _focus, axis: axis);
    final panel = _Panel(
      run: widget.run,
      data: _data,
      focus: _focus,
      splitRange: _splitRange,
      onOpen: widget.onOpen,
      onCompare: widget.onCompare,
    );

    return Column(
      children: [
        _Header(run: widget.run, showAxis: charts > 0),
        const Divider(),
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) {
              final wanted = charts * 104.0 + TrackCharts.axisHeight;
              if (box.maxWidth < 760 || box.maxHeight < 520) {
                // Finestra piccola: tutto in colonna, a scorrimento.
                return ListView(
                  children: [
                    SizedBox(height: 340, child: map),
                    if (charts > 0) SizedBox(height: wanted, child: plots),
                    panel,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        Expanded(child: map),
                        if (charts > 0) ...[
                          const Divider(),
                          SizedBox(height: math.min(wanted, box.maxHeight * 0.55), child: plots),
                          const _Hint(),
                        ],
                      ],
                    ),
                  ),
                  const VerticalDivider(width: 1, color: OrmaColors.greyDark),
                  SizedBox(width: 320, child: SingleChildScrollView(child: panel)),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(TrackCharts.gutter, 2, 12, 8),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            AppLocalizations.of(context).chartsHint,
            style: OrmaText.label.copyWith(fontSize: 11, color: const Color(0xFF6A6A6A)),
          ),
        ),
      );
}

/// Data e ora della corsa, asse dei grafici, esportazione.
class _Header extends ConsumerWidget {
  const _Header({required this.run, required this.showAxis});

  final Run run;
  final bool showAxis;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final axis = ref.watch(explorerViewProvider.select((v) => v.axis));
    return SizedBox(
      height: 56,
      child: Padding(
        padding: const EdgeInsets.only(left: 20, right: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                '${Fmt.date(run.startedAt, locale)} · ${Fmt.timeOfDay(run.startedAt, locale)}'.toUpperCase(),
                style: OrmaText.title.copyWith(fontSize: 24),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (showAxis)
              for (final (a, label) in [(TrackAxis.distance, l.distance), (TrackAxis.time, l.time)])
                TextButton(
                  onPressed: () => ref.read(explorerViewProvider.notifier).setAxis(a),
                  style: TextButton.styleFrom(
                    foregroundColor: a == axis ? OrmaColors.white : OrmaColors.grey,
                    textStyle: OrmaText.label.copyWith(fontSize: 13),
                  ),
                  child: Text(label),
                ),
            const SizedBox(width: 4),
            ExportMenu(run: run),
          ],
        ),
      ),
    );
  }
}

/// Colonna dei numeri: tutta la corsa o il tratto selezionato, poi parziali,
/// diario, zone e percorsi uguali.
class _Panel extends ConsumerWidget {
  const _Panel({
    required this.run,
    required this.data,
    required this.focus,
    required this.splitRange,
    required this.onOpen,
    required this.onCompare,
  });

  final Run run;
  final TrackData data;
  final ExplorerFocus focus;
  final TrackRange? Function(int split) splitRange;
  final ValueChanged<String> onOpen;
  final ValueChanged<List<String>> onCompare;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final maxHr = ref.watch(settingsProvider.select((s) => s.maxHr));
    final hr = HeartRateStats.compute(data.points, maxHr: maxHr);
    final shoes = ref.watch(shoesProvider).value ?? const [];
    final hasShoe = shoes.any((s) => s.shoe.id == run.shoeId);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        RecordBadges(runId: run.id),
        ValueListenableBuilder<TrackRange?>(
          valueListenable: focus.section,
          builder: (_, r, _) => r == null
              ? _RunNumbers(run: run, data: data, hr: hr)
              : _SectionNumbers(data: data, range: r, onClear: () => focus.section.value = null),
        ),
        if (run.splits.isNotEmpty) ...[
          _Title(l.splits),
          SplitTable(
            splits: run.splits,
            onHover: (i) => focus.peek.value = i == null ? null : splitRange(i),
            onTap: (i) {
              final r = splitRange(i);
              focus.section.value = r == focus.section.value ? null : r;
            },
          ),
        ],
        if (data.halves case final h?) ...[_Title(l.halvesTitle), _Halves(halves: h, focus: focus)],
        if (run.laps.isNotEmpty) ...[_Title(l.lapsTitle), LapTable(laps: run.laps)],
        if (run.note != null || run.rpe != null || hasShoe) ...[_Title(l.journal), RunJournalView(run: run)],
        if (hr != null) ...[_Title(l.hrZones), HrZoneBars(zoneMs: hr.zoneMs, maxHr: maxHr)],
        SameRouteSection(run: run, onOpen: onOpen, onCompare: onCompare),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 10),
        child: Text(text, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
      );
}

class _RunNumbers extends StatelessWidget {
  const _RunNumbers({required this.run, required this.data, required this.hr});

  final Run run;
  final TrackData data;
  final HeartRateStats? hr;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final cadence = CadenceStats.compute(data.points);
    final elevation = Elevation.compute(data.points);
    return _Grid([
      (l.distance, Fmt.km(run.distanceM, locale), l.distanceUnit),
      (l.movingTime, Fmt.duration(run.movingMs), null),
      (l.avgPace, Fmt.pace(run.avgPaceSecPerKm), l.paceUnit),
      (l.totalTime, Fmt.duration(run.elapsedMs), null),
      (l.avgSpeed, Fmt.kmh(run.avgSpeed, locale), l.speedUnit),
      (l.maxSpeed, Fmt.kmh(run.maxSpeed, locale), l.speedUnit),
      if (hr case final hr?) ...[
        (l.avgHeartRate, '${hr.avg}', l.bpmUnit),
        (l.maxHeartRate, '${hr.max}', l.bpmUnit),
      ],
      if (cadence != null) ...[
        (l.avgCadence, '${cadence.avg}', l.cadenceUnit),
        (l.maxCadence, '${cadence.max}', l.cadenceUnit),
      ],
      if (elevation != null) ...[
        (l.elevationGain, '+${elevation.gainM.round()}', l.metersUnit),
        (l.elevationLoss, '−${elevation.lossM.round()}', l.metersUnit),
      ],
      if (data.length > 1)
        if (data.section((0, data.length - 1)).stepCm case final cm?) (l.stepLength, '${cm.round()}', l.cmUnit),
    ]);
  }
}

class _SectionNumbers extends StatelessWidget {
  const _SectionNumbers({required this.data, required this.range, required this.onClear});

  final TrackData data;
  final TrackRange range;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final s = data.section(range);
    final from = Fmt.km(data.points[range.$1].distanceM, locale);
    final to = Fmt.km(data.points[range.$2].distanceM, locale);
    return Column(
      children: [
        Container(
          color: OrmaColors.white,
          margin: const EdgeInsets.fromLTRB(12, 14, 12, 0),
          padding: const EdgeInsets.only(left: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '${l.section} $from – $to ${l.distanceUnit}',
                  style: OrmaText.label.copyWith(color: OrmaColors.black),
                ),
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
        _Grid([
          (l.distance, Fmt.km(s.distanceM, locale), l.distanceUnit),
          (l.movingTime, Fmt.duration(s.movingMs), null),
          (l.avgPace, Fmt.pace(s.paceSecPerKm), l.paceUnit),
          (l.avgSpeed, Fmt.kmh(s.speed, locale), l.speedUnit),
          if (s.avgHr != null) ...[
            (l.avgHeartRate, '${s.avgHr}', l.bpmUnit),
            (l.maxHeartRate, '${s.maxHr}', l.bpmUnit),
          ],
          if (s.gainM != null) ...[
            (l.elevationGain, '+${s.gainM!.round()}', l.metersUnit),
            (l.elevationLoss, '−${s.lossM!.round()}', l.metersUnit),
          ],
          if (s.avgCadence != null) (l.avgCadence, '${s.avgCadence}', l.cadenceUnit),
          if (s.stepCm case final cm?) (l.stepLength, '${cm.round()}', l.cmUnit),
        ]),
      ],
    );
  }
}

/// Prima e seconda metà affiancate, con la spiegazione del cambio di ritmo.
class _Halves extends StatelessWidget {
  const _Halves({required this.halves, required this.focus});

  final TrackHalves halves;
  final ExplorerFocus focus;

  String _verdict(AppLocalizations l) {
    final shift = halves.shift;
    if (shift == PaceShift.steady) return '${l.halvesSteady}.';
    if (shift == PaceShift.unsure) return l.halvesUnsure;
    final percent = (halves.speedChange.abs() * 100).round();
    final slower = halves.speedChange < 0;
    final change = slower ? l.halvesSlower(percent) : l.halvesFaster(percent);
    final why = switch (shift) {
      PaceShift.step => slower ? l.stepShorter : l.stepLonger,
      PaceShift.cadence => slower ? l.cadenceLower : l.cadenceHigher,
      PaceShift.both => slower ? l.stepAndCadenceLower : l.stepAndCadenceHigher,
      _ => null,
    };
    return why == null ? '$change.' : '$change: $why.';
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final (a, b) = (halves.first, halves.second);
    final grey = OrmaText.label.copyWith(fontSize: 12, color: OrmaColors.grey);
    final value = OrmaText.numberSmall.copyWith(fontSize: 20);

    // Come i parziali: il mouse mostra il tratto, il clic lo seleziona.
    Widget head(String text, TrackRange r) => MouseRegion(
          cursor: SystemMouseCursors.click,
          onEnter: (_) => focus.peek.value = r,
          onExit: (_) => focus.peek.value = null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => focus.section.value = r == focus.section.value ? null : r,
            child: Text(text, style: grey.copyWith(color: OrmaColors.white), textAlign: TextAlign.right),
          ),
        );

    TableRow row(String label, String first, String second) => TableRow(
          children: [
            Padding(padding: const EdgeInsets.symmetric(vertical: 5), child: Text(label, style: grey)),
            Text(first, style: value, textAlign: TextAlign.right),
            Text(second, style: value, textAlign: TextAlign.right),
          ],
        );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_verdict(l), style: OrmaText.body.copyWith(fontSize: 16)),
          const SizedBox(height: 8),
          Table(
            columnWidths: const {0: FlexColumnWidth(1.5), 1: FlexColumnWidth(), 2: FlexColumnWidth()},
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                children: [
                  const SizedBox.shrink(),
                  head(l.halvesFirst, halves.firstRange),
                  head(l.halvesSecond, halves.secondRange),
                ],
              ),
              row(l.pace, Fmt.pace(a.paceSecPerKm), Fmt.pace(b.paceSecPerKm)),
              if (a.avgCadence != null && b.avgCadence != null)
                row(l.cadence, '${a.avgCadence}', '${b.avgCadence}'),
              if ((a.stepCm, b.stepCm) case (final x?, final y?))
                row('${l.stepLength} (${l.cmUnit})', '${x.round()}', '${y.round()}'),
              if (a.avgHr != null && b.avgHr != null) row(l.heartRate, '${a.avgHr}', '${b.avgHr}'),
            ],
          ),
          const SizedBox(height: 6),
          Text(l.halvesHint, style: OrmaText.body.copyWith(fontSize: 14, color: OrmaColors.grey)),
        ],
      ),
    );
  }
}

/// Numeri su due colonne: etichetta, valore, unità.
class _Grid extends StatelessWidget {
  const _Grid(this.items);
  final List<(String, String, String?)> items;

  Widget _cell((String, String, String?) e) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(e.$1, style: OrmaText.label.copyWith(fontSize: 12, color: OrmaColors.grey)),
          const SizedBox(height: 3),
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(e.$2, style: OrmaText.numberSmall),
              if (e.$3 case final unit?) ...[
                const SizedBox(width: 5),
                Text(unit, style: OrmaText.label.copyWith(fontSize: 12, letterSpacing: 0.5, color: OrmaColors.grey)),
              ],
            ],
          ),
        ],
      );

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
        child: Column(
          children: [
            for (var i = 0; i < items.length; i += 2)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: _cell(items[i])),
                    Expanded(child: i + 1 < items.length ? _cell(items[i + 1]) : const SizedBox.shrink()),
                  ],
                ),
              ),
          ],
        ),
      );
}
