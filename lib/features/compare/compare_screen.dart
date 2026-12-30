import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/geo/speed_series.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../shared/route_geometry.dart';
import '../../shared/widgets/orma_map.dart';
import '../../shared/widgets/speed_chart.dart';
import 'compare_table.dart';

/// Stili delle tracce confrontate, nell'ordine di selezione (vedi [greyMarks]).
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
    final styles = [for (var i = 0; i < runs.length; i++) compareStyles[i % compareStyles.length]];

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
        CompareTable(runs: runs, marks: [for (var i = 0; i < runs.length; i++) greyMarks[i % greyMarks.length]]),
        CompareSection(l.speedChart),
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
