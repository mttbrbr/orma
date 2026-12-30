import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/orma_colors.dart';
import '../../core/theme/orma_text.dart';
import '../../data/models/run.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/sync/nocodb_controller.dart';
import '../export/export_actions.dart';
import '../history/history_screen.dart';
import '../history/history_summary.dart';
import '../records/records_screen.dart';
import '../settings/settings_screen.dart';
import '../sync/nocodb_screen.dart';
import 'compare_explorer.dart';
import 'desktop_backup.dart';
import 'run_explorer.dart';

/// Schermata principale su PC: elenco a sinistra, corsa (o confronto) a
/// destra. Senza corse invita ad aprire un backup; in una finestra stretta
/// torna allo storico del telefono.
class DesktopHome extends ConsumerStatefulWidget {
  const DesktopHome({this.backupPath, super.key});

  /// Backup da aprire all'avvio (argomento da riga di comando).
  final String? backupPath;

  /// Sotto questa larghezza le due colonne non ci stanno.
  static const minWidth = 900.0;

  @override
  ConsumerState<DesktopHome> createState() => _DesktopHomeState();
}

class _DesktopHomeState extends ConsumerState<DesktopHome> {
  /// Corse scelte: una si esplora, da due in su si confrontano.
  List<String> _chosen = const [];

  void _open(String id) => setState(() => _chosen = [id]);

  void _toggle(List<String> current, String id) {
    if (current.contains(id)) {
      if (current.length > 1) setState(() => _chosen = [...current]..remove(id));
      return;
    }
    if (current.length >= HistoryScreen.maxCompare) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).selectMax)));
      return;
    }
    setState(() => _chosen = [...current, id]);
  }

  /// Frecce su e giù: corsa precedente o successiva nell'elenco.
  void _step(List<Run> runs, String current, int by) {
    final i = runs.indexWhere((r) => r.id == current) + by;
    if (i < 0 || i >= runs.length) return;
    final id = runs[i].id;
    _open(id);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final tile = GlobalObjectKey(id).currentContext;
      if (tile == null) return;
      for (final policy in [
        ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
        ScrollPositionAlignmentPolicy.keepVisibleAtStart,
      ]) {
        unawaited(Scrollable.ensureVisible(tile, alignmentPolicy: policy));
      }
    });
  }

  @override
  void initState() {
    super.initState();
    final path = widget.backupPath;
    if (path == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(DesktopBackup.open(context, ref, path));
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final settings = IconButton(
      tooltip: l.settings,
      icon: const Icon(Icons.settings_outlined),
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
      ),
    );
    ref.listen(nocoDbProvider.select((s) => s.pulled), (_, r) {
      if (r != null) unawaited(DesktopBackup.showPull(context, ref, r));
    });
    final noco = ref.watch(nocoDbProvider);
    void refresh() => unawaited(ref.read(nocoDbProvider.notifier).syncNow());
    final sync = !noco.config.configured
        ? null
        : IconButton(
            tooltip: noco.syncing
                ? nocoProgressText(l, noco)
                : noco.error != null
                    ? nocoErrorText(l, noco.error!)
                    : l.nocoPcRefresh,
            icon: noco.syncing
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: OrmaColors.white),
                  )
                : Icon(noco.error != null ? Icons.sync_problem_rounded : Icons.sync_rounded),
            onPressed: noco.syncing ? null : refresh,
          );
    final runs = ref.watch(runListProvider).value;

    if (runs != null && runs.isEmpty) {
      return Scaffold(
        appBar: AppBar(actions: [?sync, settings]),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.desktopWelcome, textAlign: TextAlign.center, style: OrmaText.title),
                const SizedBox(height: 12),
                Text(
                  l.desktopWelcomeHint,
                  textAlign: TextAlign.center,
                  style: OrmaText.body.copyWith(color: OrmaColors.grey),
                ),
                const SizedBox(height: 24),
                if (noco.syncing || noco.error != null) ...[
                  Text(
                    noco.syncing ? nocoProgressText(l, noco) : nocoErrorText(l, noco.error!),
                    textAlign: TextAlign.center,
                    style: OrmaText.body,
                  ),
                  const SizedBox(height: 16),
                ],
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  alignment: WrapAlignment.center,
                  children: [
                    if (!noco.config.configured)
                      TextButton(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => const NocoDbScreen()),
                        ),
                        child: Text(l.nocoPcConnect),
                      ),
                    TextButton(
                      onPressed: () => DesktopBackup.pick(context, ref),
                      child: Text(l.openBackup),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
    }
    final demo = ref.watch(demoModeProvider);
    final backup = IconButton(
      tooltip: l.openBackup,
      icon: const Icon(Icons.folder_open_rounded),
      onPressed: () => DesktopBackup.pick(context, ref),
    );
    if (runs == null || MediaQuery.sizeOf(context).width < DesktopHome.minWidth) {
      return HistoryScreen(actions: demo ? const [] : [?sync, backup, settings]);
    }

    var chosen = [for (final id in _chosen) if (runs.any((r) => r.id == id)) id];
    if (chosen.isEmpty) chosen = [runs.first.id];

    return CallbackShortcuts(
      bindings: {
        if (noco.config.configured) const SingleActivator(LogicalKeyboardKey.f5): refresh,
        const SingleActivator(LogicalKeyboardKey.arrowUp): () => _step(runs, chosen.last, -1),
        const SingleActivator(LogicalKeyboardKey.arrowDown): () => _step(runs, chosen.last, 1),
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 320,
                child: _Sidebar(
                  runs: runs,
                  chosen: chosen,
                  onOpen: _open,
                  onToggle: (id) => _toggle(chosen, id),
                  actions: demo ? const [] : [?sync, backup, settings],
                ),
              ),
              const VerticalDivider(width: 1, color: OrmaColors.greyDark),
              Expanded(
                child: chosen.length > 1
                    ? CompareExplorer(runIds: chosen)
                    : RunExplorer(
                        runId: chosen.single,
                        onOpen: _open,
                        onCompare: (ids) => setState(() => _chosen = ids),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Sidebar extends ConsumerWidget {
  const _Sidebar({
    required this.runs,
    required this.chosen,
    required this.onOpen,
    required this.onToggle,
    required this.actions,
  });

  final List<Run> runs;
  final List<String> chosen;
  final ValueChanged<String> onOpen;
  final ValueChanged<String> onToggle;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    return Column(
      children: [
        SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 4),
            child: Row(
              children: [
                Expanded(child: Text('ORMA', style: OrmaText.title.copyWith(fontSize: 28))),
                IconButton(
                  tooltip: l.records,
                  icon: const Icon(Icons.emoji_events_outlined),
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => RecordsScreen(
                        onOpen: (id) {
                          Navigator.of(context).pop();
                          onOpen(id);
                        },
                      ),
                    ),
                  ),
                ),
                if (!ref.watch(demoModeProvider))
                  IconButton(
                    tooltip: l.exportCsv,
                    icon: const Icon(Icons.ios_share_rounded),
                    onPressed: () => ExportActions.shareCsv(context, ref),
                  ),
                ...actions,
              ],
            ),
          ),
        ),
        const Divider(),
        Expanded(
          child: ListView.separated(
            itemCount: runs.length + 1,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, i) {
              if (i == 0) return HistorySummary(runs: runs);
              final run = runs[i - 1];
              final order = chosen.indexOf(run.id);
              return MouseRegion(
                key: GlobalObjectKey(run.id),
                cursor: SystemMouseCursors.click,
                child: GestureDetector(
                  onSecondaryTap: () => onToggle(run.id),
                  child: RunTile(
                    run: run,
                    selected: order >= 0,
                    selectedOrder: order >= 0 && chosen.length > 1 ? order + 1 : null,
                    onTap: () => HardwareKeyboard.instance.isControlPressed ? onToggle(run.id) : onOpen(run.id),
                    onLongPress: () => onToggle(run.id),
                  ),
                ),
              );
            },
          ),
        ),
        if (runs.length > 1) ...[
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 9),
            child: Text(
              l.compareHint,
              style: OrmaText.label.copyWith(fontSize: 11, color: const Color(0xFF6A6A6A)),
            ),
          ),
        ],
      ],
    );
  }
}
