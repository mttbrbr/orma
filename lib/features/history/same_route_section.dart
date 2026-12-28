import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../compare/compare_screen.dart';
import 'history_screen.dart';
import 'run_detail_screen.dart';

/// Le altre volte che hai fatto lo stesso percorso, con la più veloce
/// evidenziata e il confronto a un tocco.
class SameRouteSection extends ConsumerWidget {
  const SameRouteSection({required this.run, this.onOpen, this.onCompare, super.key});

  final Run run;

  /// Come aprire una corsa o un confronto (PC); di norma nuove schermate.
  final ValueChanged<String>? onOpen;
  final ValueChanged<List<String>>? onCompare;

  static const _maxRows = 8;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final others = ref.watch(similarRunsProvider(run.id)).value ?? const [];
    if (others.isEmpty) return const SizedBox.shrink();
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();

    final all = [run, ...others]..sort((a, b) => b.startedAt.compareTo(a.startedAt));
    double pace(Run r) => r.avgPaceSecPerKm ?? double.infinity;
    final fastest = all.reduce((a, b) => pace(a) <= pace(b) ? a : b);
    final deltaSec = run.id == fastest.id || run.avgPaceSecPerKm == null || fastest.avgPaceSecPerKm == null
        ? null
        : ((run.avgPaceSecPerKm! - fastest.avgPaceSecPerKm!) * run.distanceM / 1000).round();

    // Confronto: questa corsa, la più veloce e le più recenti (max 4).
    final compareIds = <String>{run.id, fastest.id, ...others.map((r) => r.id)}
        .take(HistoryScreen.maxCompare)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 8, 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  l.sameRouteTitle(all.length),
                  style: OrmaText.label.copyWith(color: OrmaColors.grey),
                ),
              ),
              TextButton(
                onPressed: () => onCompare != null
                    ? onCompare!(compareIds)
                    : Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => CompareScreen(runIds: compareIds)),
                      ),
                child: Text(l.compareShort),
              ),
            ],
          ),
        ),
        if (deltaSec != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              l.slowerThanBest(Fmt.duration(deltaSec.abs() * 1000)),
              style: OrmaText.body.copyWith(fontSize: 15, color: OrmaColors.grey),
            ),
          ),
        for (final r in all.take(_maxRows))
          _Row(
            run: r,
            current: r.id == run.id,
            fastest: r.id == fastest.id,
            locale: locale,
            onTap: r.id == run.id
                ? null
                : () => onOpen != null
                    ? onOpen!(r.id)
                    : Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => RunDetailScreen(runId: r.id)),
                      ),
          ),
        if (all.length > _maxRows)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
            child: Text(
              l.moreRuns(all.length - _maxRows),
              style: OrmaText.label.copyWith(color: OrmaColors.grey, fontSize: 12),
            ),
          ),
      ],
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.run,
    required this.current,
    required this.fastest,
    required this.locale,
    required this.onTap,
  });

  final Run run;
  final bool current;
  final bool fastest;
  final String locale;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final fg = fastest ? OrmaColors.black : OrmaColors.white;
    final sub = fastest ? const Color(0xFF444444) : OrmaColors.grey;
    final tag = [if (current) l.thisRun, if (fastest) l.fastest].join(' · ');
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        color: fastest ? OrmaColors.white : null,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    Fmt.date(run.startedAt, locale).toUpperCase(),
                    style: OrmaText.label.copyWith(color: current && !fastest ? OrmaColors.white : sub),
                  ),
                  if (tag.isNotEmpty)
                    Text(tag, style: OrmaText.label.copyWith(color: sub, fontSize: 11)),
                ],
              ),
            ),
            Text(Fmt.duration(run.movingMs), style: OrmaText.numberSmall.copyWith(fontSize: 22, color: fg)),
            const SizedBox(width: 16),
            SizedBox(
              width: 64,
              child: Text(
                Fmt.pace(run.avgPaceSecPerKm),
                textAlign: TextAlign.right,
                style: OrmaText.numberSmall.copyWith(fontSize: 22, color: fg),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
