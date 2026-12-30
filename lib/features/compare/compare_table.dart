import 'dart:math' as math;

import 'package:intl/intl.dart' show DateFormat;
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../l10n/gen/app_localizations.dart';

/// Come si riconosce una corsa confrontata: colore e tratteggio.
typedef RunMark = ({Color color, bool dashed});

/// Bianco, grigio e tratteggi, nell'ordine di selezione.
const greyMarks = <RunMark>[
  (color: OrmaColors.white, dashed: false),
  (color: OrmaColors.greyMid, dashed: false),
  (color: OrmaColors.white, dashed: true),
  (color: OrmaColors.greyMid, dashed: true),
];

/// Numeri delle corse affiancati: intestazione, totali e parziali. Con
/// [dense] sta nella colonna laterale del PC.
class CompareTable extends StatelessWidget {
  const CompareTable({required this.runs, required this.marks, this.dense = false, super.key});

  final List<Run> runs;
  final List<RunMark> marks;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    Widget row(String label, List<(String, double?)> values, {bool lowerIsBetter = false}) =>
        CompareValuesRow(label: label, values: values, lowerIsBetter: lowerIsBetter, dense: dense);

    final maxSplits = runs.map((r) => r.splits.length).reduce(math.max);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CompareHeader(runs: runs, marks: marks, dense: dense),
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
          CompareSection(l.splits),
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
      ],
    );
  }
}

/// Intestazione: segno della linea + data di ciascuna corsa.
class CompareHeader extends StatelessWidget {
  const CompareHeader({required this.runs, required this.marks, this.dense = false, super.key});

  final List<Run> runs;
  final List<RunMark> marks;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toLanguageTag();
    return _TableRow(
      label: '',
      dense: dense,
      cells: [
        for (var i = 0; i < runs.length; i++)
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              RunSwatch(marks[i], width: dense ? 32 : 40),
              const SizedBox(height: 6),
              Text(
                // Nella colonna stretta l'anno va a capo.
                (dense
                        ? DateFormat('d MMM\ny', locale).format(runs[i].startedAt.toLocal())
                        : Fmt.date(runs[i].startedAt, locale))
                    .toUpperCase(),
                textAlign: TextAlign.right,
                style: OrmaText.label.copyWith(fontSize: 11, color: OrmaColors.grey),
              ),
            ],
          ),
      ],
    );
  }
}

/// Riga di dati: valore formattato + valore numerico per trovare il migliore.
class CompareValuesRow extends StatelessWidget {
  const CompareValuesRow({
    required this.label,
    required this.values,
    this.lowerIsBetter = false,
    this.dense = false,
    super.key,
  });

  final String label;
  final List<(String, double?)> values;
  final bool lowerIsBetter;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final nums = values.map((v) => v.$2).nonNulls.toList();
    final best = nums.isEmpty ? null : (lowerIsBetter ? nums.reduce(math.min) : nums.reduce(math.max));
    return _TableRow(
      label: label,
      dense: dense,
      cells: [
        for (final v in values)
          Text(
            v.$1,
            textAlign: TextAlign.right,
            style: OrmaText.numberSmall.copyWith(
              fontSize: dense ? 18 : 22,
              color: values.length > 1 && v.$2 != null && v.$2 == best ? OrmaColors.white : OrmaColors.grey,
            ),
          ),
      ],
    );
  }
}

class _TableRow extends StatelessWidget {
  const _TableRow({required this.label, required this.cells, required this.dense});
  final String label;
  final List<Widget> cells;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: dense ? 12 : 20, vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: dense ? 76 : 92,
            child: Text(label, style: OrmaText.label.copyWith(color: OrmaColors.grey, fontSize: 12)),
          ),
          for (final c in cells)
            Expanded(
              child: Align(
                alignment: Alignment.centerRight,
                // Nella colonna stretta i valori lunghi si rimpiccioliscono.
                child: dense ? FittedBox(fit: BoxFit.scaleDown, child: c) : c,
              ),
            ),
        ],
      ),
    );
  }
}

class CompareSection extends StatelessWidget {
  const CompareSection(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 8),
        child: Text(text, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
      );
}

/// Campione dello stile di linea per la legenda.
class RunSwatch extends StatelessWidget {
  const RunSwatch(this.mark, {this.width = 40, super.key});

  final RunMark mark;
  final double width;

  @override
  Widget build(BuildContext context) =>
      SizedBox(width: width, height: 10, child: CustomPaint(painter: _SwatchPainter(mark)));
}

class _SwatchPainter extends CustomPainter {
  _SwatchPainter(this.mark);
  final RunMark mark;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = mark.color
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.butt;
    final y = size.height / 2;
    if (!mark.dashed) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
      return;
    }
    for (var x = 0.0; x < size.width; x += 12) {
      canvas.drawLine(Offset(x, y), Offset(math.min(x + 7, size.width), y), paint);
    }
  }

  @override
  bool shouldRepaint(_SwatchPainter old) => old.mark != mark;
}
