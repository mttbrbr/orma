import 'package:meta/meta.dart';

import '../../data/models/run.dart';

/// Totali di un periodo.
@immutable
class PeriodTotals {
  const PeriodTotals({this.distanceM = 0, this.movingMs = 0, this.count = 0});

  final double distanceM;
  final int movingMs;
  final int count;

  PeriodTotals add(Run r) => PeriodTotals(
        distanceM: distanceM + r.distanceM,
        movingMs: movingMs + r.movingMs,
        count: count + 1,
      );
}

/// Riepiloghi per settimana e mese, nel fuso orario locale.
/// Le settimane iniziano il lunedì.
abstract final class PeriodStats {
  /// Lunedì 00:00 (ora locale) della settimana di [t].
  static DateTime weekStart(DateTime t) {
    final l = t.toLocal();
    return DateTime(l.year, l.month, l.day - (l.weekday - DateTime.monday));
  }

  static DateTime monthStart(DateTime t) {
    final l = t.toLocal();
    return DateTime(l.year, l.month);
  }

  /// Totali delle corse partite in [from, to).
  static PeriodTotals totals(Iterable<Run> runs, DateTime from, DateTime to) {
    var t = const PeriodTotals();
    for (final r in runs) {
      final s = r.startedAt.toLocal();
      if (!s.isBefore(from) && s.isBefore(to)) t = t.add(r);
    }
    return t;
  }

  static PeriodTotals thisWeek(Iterable<Run> runs, DateTime now) {
    final from = weekStart(now);
    return totals(runs, from, _addDays(from, 7));
  }

  static PeriodTotals lastWeek(Iterable<Run> runs, DateTime now) {
    final to = weekStart(now);
    return totals(runs, _addDays(to, -7), to);
  }

  static PeriodTotals thisMonth(Iterable<Run> runs, DateTime now) {
    final from = monthStart(now);
    return totals(runs, from, DateTime(from.year, from.month + 1));
  }

  /// Km per settimana delle ultime [weeks] settimane, dalla più vecchia
  /// all'attuale (l'ultimo elemento è la settimana in corso).
  static List<double> weeklyDistanceM(Iterable<Run> runs, DateTime now, {int weeks = 12}) {
    final current = weekStart(now);
    final first = _addDays(current, -7 * (weeks - 1));
    final out = List<double>.filled(weeks, 0);
    for (final r in runs) {
      final s = r.startedAt.toLocal();
      if (s.isBefore(first)) continue;
      // Conteggio per data di calendario: robusto al cambio dell'ora legale.
      final i = _daysBetween(first, weekStart(s)) ~/ 7;
      if (i >= 0 && i < weeks) out[i] += r.distanceM;
    }
    return out;
  }

  static DateTime _addDays(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

  static int _daysBetween(DateTime a, DateTime b) =>
      DateTime.utc(b.year, b.month, b.day).difference(DateTime.utc(a.year, a.month, a.day)).inDays;
}
