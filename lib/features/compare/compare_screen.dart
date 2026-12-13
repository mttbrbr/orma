import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/geo/speed_series.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/route_geometry.dart';
import '../../shared/widgets/orma_map.dart';
import '../../shared/widgets/speed_chart.dart';

/// Stili delle corse confrontate, nell'ordine di selezione.
const compareStyles = [
  RouteStyle.white,
  RouteStyle.grey,
  RouteStyle.whiteDashed,
  RouteStyle.greyDashed,
];

/// Confronto giri: tracce sovrapposte (bianco, grigio, tratteggio) e dati
/// affiancati.
class CompareScreen extends ConsumerWidget {
  const CompareScreen({required this.runIds, super.key});

  final List<String> runIds;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(runsByIdsProvider(runIds.join(',')));
    return Scaffold(
      appBar: AppBar(title: Text(l.compareTitle)),
      body: switch (async) {
        AsyncData(:final value) when value.isNotEmpty => _CompareBody(runs: value),
        AsyncData() => Center(child: Text(l.runNotFound)),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _CompareBody extends StatelessWidget {
  const _CompareBody({required this.runs});
  final List<Run> runs;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final styles = [for (var i = 0; i < runs.length; i++) compareStyles[i % compareStyles.length]];

    // Riga di dati: valore formattato + valore numerico per trovare il migliore.
    Widget row(String label, List<(String, double?)> values, {bool lowerIsBetter = false}) {
      final nums = values.map((v) => v.$2).nonNulls.toList();
      final best = nums.isEmpty ? null : (lowerIsBetter ? nums.reduce(math.min) : nums.reduce(math.max));
      return _TableRow(
        label: label,
        cells: [
          for (final v in values)
            Text(
              v.$1,
              textAlign: TextAlign.right,
              style: OrmaText.numberSmall.copyWith(
                fontSize: 22,
                color: runs.length > 1 && v.$2 != null && v.$2 == best
                    ? OrmaColors.white
                    : OrmaColors.grey,
              ),
            ),
        ],
      );
    }

    final maxSplits = runs.map((r) => r.splits.length).reduce(math.max);

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        SizedBox(
          height: 340,
          child: OrmaMap(
            routes: [
              for (var i = 0; i < runs.length; i++)
                RouteLine(segmentsOf(runs[i].points ?? const []), style: styles[i]),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Intestazione: stile della linea + data di ciascuna corsa.
        _TableRow(
          label: '',
          cells: [
            for (var i = 0; i < runs.length; i++)
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  SizedBox(width: 40, height: 10, child: CustomPaint(painter: _SwatchPainter(styles[i]))),
                  const SizedBox(height: 6),
                  Text(
                    Fmt.date(runs[i].startedAt, locale).toUpperCase(),
                    textAlign: TextAlign.right,
                    style: OrmaText.label.copyWith(fontSize: 11, color: OrmaColors.grey),
                  ),
                ],
              ),
          ],
        ),
        const Divider(indent: 20, endIndent: 20),
        row(l.distance, [for (final r in runs) (Fmt.km(r.distanceM, locale), r.distanceM)]),
        row(l.movingTime, [for (final r in runs) (Fmt.duration(r.movingMs), null)]),
        row(
          l.avgPace,
          [for (final r in runs) (Fmt.pace(r.avgPaceSecPerKm), r.avgPaceSecPerKm)],
          lowerIsBetter: true,
        ),
        row(l.maxSpeed, [for (final r in runs) (Fmt.kmh(r.maxSpeed, locale), r.maxSpeed)]),
        row(l.startTime, [for (final r in runs) (Fmt.timeOfDay(r.startedAt, locale), null)]),
        if (maxSplits > 0) ...[
          _Section(l.splits),
          for (var k = 0; k < maxSplits; k++)
            row(
              '${l.splitKm} ${k + 1}',
              [
                for (final r in runs)
                  k < r.splits.length
                      ? (Fmt.pace(r.splits[k].paceSecPerKm), r.splits[k].isPartial ? null : r.splits[k].paceSecPerKm)
                      : ('', null),
              ],
              lowerIsBetter: true,
            ),
        ],
        _Section(l.speedChart),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 20, 0),
          child: SpeedChart(
            lines: [
              for (var i = 0; i < runs.length; i++)
                SpeedLine(speedSeriesFromPoints(runs[i].points ?? const []), style: styles[i]),
            ],
          ),
        ),
      ],
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this.label, required this.cells});
  final String label;
  final List<Widget> cells;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 92,
            child: Text(label, style: OrmaText.label.copyWith(color: OrmaColors.grey, fontSize: 12)),
          ),
          for (final c in cells) Expanded(child: Align(alignment: Alignment.centerRight, child: c)),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 8),
        child: Text(text, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
      );
}

/// Campione dello stile di linea per la legenda.
class _SwatchPainter extends CustomPainter {
  _SwatchPainter(this.style);
  final RouteStyle style;

  @override
  void paint(Canvas canvas, Size size) {
    final grey = style == RouteStyle.grey || style == RouteStyle.greyDashed;
    final dashed = style == RouteStyle.whiteDashed || style == RouteStyle.greyDashed;
    final paint = Paint()
      ..color = grey ? OrmaColors.greyMid : OrmaColors.white
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.butt;
    final y = size.height / 2;
    if (!dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      return;
    }
    for (var x = 0.0; x < size.width; x += 12) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 7, size.width), y), paint);
    }
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.style != style;
}
