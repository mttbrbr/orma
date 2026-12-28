import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/personal_record.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../history/run_detail_screen.dart';

/// Nome breve di una distanza dei record ("5 KM", "MEZZA").
String recordDistanceLabel(AppLocalizations l, int distanceM) => switch (distanceM) {
      21097 => l.halfMarathon,
      42195 => l.marathon,
      _ => '${distanceM ~/ 1000} ${l.distanceUnit.toUpperCase()}',
    };

/// Record personali: miglior tempo su ogni distanza e corsa più lunga.
class RecordsScreen extends ConsumerWidget {
  const RecordsScreen({this.onOpen, super.key});

  /// Apre una corsa in altro modo (PC); di norma si apre il dettaglio.
  final ValueChanged<String>? onOpen;

  void _open(BuildContext context, String runId) {
    if (onOpen case final open?) return open(runId);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => RunDetailScreen(runId: runId)),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final records = ref.watch(personalRecordsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.records)),
      body: switch (records) {
        AsyncData(:final value) when value.isEmpty => Center(
            child: Text(l.recordsEmpty, style: OrmaText.body.copyWith(color: OrmaColors.grey)),
          ),
        AsyncData(:final value) => ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              for (final r in value.efforts) ...[
                _Row(
                  label: recordDistanceLabel(l, r.distanceM),
                  value: Fmt.duration(r.ms),
                  detail: '${Fmt.pace(r.paceSecPerKm)} ${l.paceUnit}',
                  date: Fmt.date(r.startedAt, locale),
                  onTap: () => _open(context, r.runId),
                ),
                const Divider(indent: 20, endIndent: 20),
              ],
              if (value.longest case final run?)
                _Row(
                  label: l.longestRun,
                  value: Fmt.km(run.distanceM, locale),
                  unit: l.distanceUnit,
                  detail: Fmt.duration(run.movingMs),
                  date: Fmt.date(run.startedAt, locale),
                  onTap: () => _open(context, run.id),
                ),
            ],
          ),
        AsyncError(:final error) => Center(child: Text('$error')),
        _ => const SizedBox.shrink(),
      },
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    required this.detail,
    required this.date,
    required this.onTap,
    this.unit,
  });

  final String label;
  final String value;
  final String? unit;
  final String detail;
  final String date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(value, style: OrmaText.number.copyWith(fontSize: 40)),
                      if (unit != null) ...[
                        const SizedBox(width: 4),
                        Text(unit!, style: OrmaText.label.copyWith(color: OrmaColors.grey)),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(detail, style: OrmaText.numberSmall.copyWith(fontSize: 22)),
                const SizedBox(height: 4),
                Text(date.toUpperCase(), style: OrmaText.label.copyWith(color: OrmaColors.grey, fontSize: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Etichette "RECORD" nel dettaglio di una corsa che detiene dei record.
class RecordBadges extends ConsumerWidget {
  const RecordBadges({required this.runId, super.key});

  final String runId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final records = ref.watch(personalRecordsProvider).value ?? const PersonalRecords();
    final held = [
      for (final r in records.efforts)
        if (r.runId == runId) recordDistanceLabel(l, r.distanceM),
      if (records.longest?.id == runId) l.longestRun,
    ];
    if (held.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final h in held)
            Container(
              color: OrmaColors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: Text(
                '${l.recordBadge} · $h',
                style: OrmaText.label.copyWith(color: OrmaColors.black, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}
