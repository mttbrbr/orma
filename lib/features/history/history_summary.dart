import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/stats/period_stats.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../l10n/gen/app_localizations.dart';

/// Testata dello storico: settimana e mese in corso, km delle ultime 12 settimane.
class HistorySummary extends StatelessWidget {
  const HistorySummary({required this.runs, this.now, super.key});

  final List<Run> runs;

  /// Solo per i test.
  final DateTime? now;

  static const weeks = 12;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final t = now ?? DateTime.now();
    final week = PeriodStats.thisWeek(runs, t);
    final last = PeriodStats.lastWeek(runs, t);
    final month = PeriodStats.thisMonth(runs, t);
    final bars = PeriodStats.weeklyDistanceM(runs, t, weeks: weeks);

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _Period(
                  label: l.thisWeek,
                  totals: week,
                  footer: '${l.lastWeekShort} ${Fmt.km(last.distanceM, locale)}',
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _Period(
                  label: DateFormat.MMMM(locale).format(t).toUpperCase(),
                  totals: month,
                  footer: l.runsCount(month.count),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(l.lastWeeks(weeks), style: OrmaText.label.copyWith(color: OrmaColors.grey)),
              ),
              Text(
                'MAX ${Fmt.km(bars.reduce(math.max), locale)} ${l.distanceUnit}',
                style: OrmaText.label.copyWith(color: OrmaColors.grey, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Semantics(
            label: l.lastWeeks(weeks),
            child: SizedBox(
              height: 56,
              width: double.infinity,
              child: CustomPaint(painter: _WeekBars(bars)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Period extends StatelessWidget {
  const _Period({required this.label, required this.totals, required this.footer});

  final String label;
  final PeriodTotals totals;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(Fmt.km(totals.distanceM, locale), style: OrmaText.number.copyWith(fontSize: 44)),
              const SizedBox(width: 4),
              Text(l.distanceUnit, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          totals.count == 0 ? footer : '${Fmt.duration(totals.movingMs)} · $footer',
          style: OrmaText.label.copyWith(color: OrmaColors.grey, fontSize: 13),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

/// Barre settimanali: l'ultima (settimana in corso) in bianco pieno.
class _WeekBars extends CustomPainter {
  _WeekBars(this.values);

  final List<double> values;

  @override
  void paint(Canvas canvas, Size size) {
    final maxV = values.reduce(math.max);
    final n = values.length;
    const gap = 4.0;
    final w = (size.width - gap * (n - 1)) / n;
    final paint = Paint();
    for (var i = 0; i < n; i++) {
      final x = i * (w + gap);
      final current = i == n - 1;
      if (values[i] <= 0 || maxV <= 0) {
        paint.color = OrmaColors.greyDark;
        canvas.drawRect(Rect.fromLTWH(x, size.height - 2, w, 2), paint);
        continue;
      }
      final h = math.max(3.0, size.height * values[i] / maxV);
      paint.color = current ? OrmaColors.white : OrmaColors.greyMid;
      canvas.drawRect(Rect.fromLTWH(x, size.height - h, w, h), paint);
    }
  }

  @override
  bool shouldRepaint(_WeekBars old) => !_listEquals(old.values, values);

  static bool _listEquals(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
