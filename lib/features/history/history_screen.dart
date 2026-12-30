import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/format/formatters.dart';
import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_motion.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../compare/compare_screen.dart';
import '../export/export_actions.dart';
import '../records/records_screen.dart';
import 'history_summary.dart';
import 'run_detail_screen.dart';

/// Storico delle corse. Pressione lunga per selezionare e confrontare.
class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({this.actions = const [], super.key});

  /// Pulsanti in più nella barra in alto (app per PC).
  final List<Widget> actions;

  static const maxCompare = 4;

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  final _selected = <String>[];

  bool get _selecting => _selected.isNotEmpty;

  void _toggle(Run run) {
    setState(() {
      if (_selected.remove(run.id)) return;
      if (_selected.length >= HistoryScreen.maxCompare) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).selectMax)));
        return;
      }
      _selected.add(run.id);
    });
  }

  void _open(Run run) {
    if (_selecting) {
      _toggle(run);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => RunDetailScreen(runId: run.id)),
    );
  }

  void _compare() {
    final ids = List.of(_selected);
    setState(_selected.clear);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => CompareScreen(runIds: ids)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final runs = ref.watch(runListProvider);

    return PopScope(
      canPop: !_selecting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) setState(_selected.clear);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(_selecting ? l.selectHint : l.history,
              style: _selecting ? OrmaText.label.copyWith(fontSize: 16) : null),
          leading: _selecting
              ? IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: l.cancel,
                  onPressed: () => setState(_selected.clear),
                )
              : null,
          actions: [
            if (!_selecting && (runs.value?.isNotEmpty ?? false))
              IconButton(
                tooltip: l.records,
                icon: const Icon(Icons.emoji_events_outlined),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const RecordsScreen()),
                ),
              ),
            if (!_selecting && !ref.watch(demoModeProvider) && (runs.value?.isNotEmpty ?? false))
              IconButton(
                tooltip: l.exportCsv,
                icon: const Icon(Icons.ios_share_rounded),
                onPressed: () => ExportActions.shareCsv(context, ref),
              ),
            if (!_selecting) ...widget.actions,
          ],
        ),
        body: switch (runs) {
          AsyncData(:final value) when value.isEmpty => Center(
              child: Text(
                l.historyEmpty,
                textAlign: TextAlign.center,
                style: OrmaText.body.copyWith(color: OrmaColors.grey),
              ),
            ),
          AsyncData(:final value) => ListView.separated(
              padding: const EdgeInsets.only(bottom: 96),
              itemCount: value.length + 1,
              separatorBuilder: (_, i) => Divider(
                indent: 20,
                endIndent: 20,
                color: i == 0 ? OrmaColors.white : null,
              ),
              itemBuilder: (context, i) {
                if (i == 0) return HistorySummary(runs: value);
                final run = value[i - 1];
                final order = _selected.indexOf(run.id);
                return RunTile(
                  run: run,
                  selected: order >= 0,
                  selectedOrder: order < 0 ? null : order + 1,
                  onTap: () => _open(run),
                  onLongPress: () => _toggle(run),
                );
              },
            ),
          AsyncError(:final error) => Center(child: Text('$error')),
          _ => const SizedBox.shrink(),
        },
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
        floatingActionButton: AnimatedSwitcher(
          duration: OrmaMotion.base,
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
              child: child,
            ),
          ),
          child: _selected.length >= 2
              ? _WideButton(
                  key: const ValueKey('compare'),
                  label: l.compareAction(_selected.length),
                  onTap: _compare,
                )
              : const SizedBox.shrink(),
        ),
      ),
    );
  }
}

/// Una corsa nell'elenco: data, distanza, tempo e ritmo.
class RunTile extends StatelessWidget {
  const RunTile({
    required this.run,
    required this.onTap,
    required this.onLongPress,
    this.selected = false,
    this.selectedOrder,
    super.key,
  });

  final Run run;

  /// Selezionata: fondo bianco.
  final bool selected;

  /// Posizione nel confronto, se c'è.
  final int? selectedOrder;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final fg = selected ? OrmaColors.black : OrmaColors.white;
    final sub = selected ? const Color(0xFF444444) : OrmaColors.grey;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: OrmaMotion.fast,
        color: selected ? OrmaColors.white : OrmaColors.black,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${Fmt.date(run.startedAt, locale)} · ${Fmt.timeOfDay(run.startedAt, locale)}'
                        .toUpperCase(),
                    style: OrmaText.label.copyWith(color: sub),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        Fmt.km(run.distanceM, locale),
                        style: OrmaText.number.copyWith(fontSize: 40, color: fg),
                      ),
                      const SizedBox(width: 4),
                      Text(l.distanceUnit, style: OrmaText.label.copyWith(color: sub)),
                    ],
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Fmt.duration(run.movingMs),
                  style: OrmaText.numberSmall.copyWith(fontSize: 22, color: fg),
                ),
                const SizedBox(height: 2),
                Text(
                  '${Fmt.pace(run.avgPaceSecPerKm)} /km',
                  style: OrmaText.numberSmall.copyWith(fontSize: 22, color: fg),
                ),
              ],
            ),
            AnimatedSize(
              duration: OrmaMotion.fast,
              child: selectedOrder != null
                  ? Container(
                      margin: const EdgeInsets.only(left: 16),
                      width: 30,
                      height: 30,
                      decoration: const BoxDecoration(
                        color: OrmaColors.black,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        '$selectedOrder',
                        style: OrmaText.numberSmall.copyWith(fontSize: 18, color: OrmaColors.white),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _WideButton extends StatelessWidget {
  const _WideButton({required this.label, required this.onTap, super.key});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
        decoration: BoxDecoration(
          color: OrmaColors.white,
          border: Border.all(color: OrmaColors.black, width: 2),
        ),
        child: Text(label, style: OrmaText.label.copyWith(color: OrmaColors.black, fontSize: 18)),
      ),
    );
  }
}
