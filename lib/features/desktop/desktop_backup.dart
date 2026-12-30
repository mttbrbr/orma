import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/orma_backup.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/sync/nocodb_pull.dart';

/// Aggiorna le corse del PC da un backup salvato sul telefono.
abstract final class DesktopBackup {
  static Future<void> pick(BuildContext context, WidgetRef ref) async {
    final path = (await FilePicker.pickFile())?.path;
    if (path == null || !context.mounted) return;
    await open(context, ref, path);
  }

  static Future<void> open(BuildContext context, WidgetRef ref, String path) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final repo = ref.read(runRepositoryProvider);
    final BackupUpdate result;
    try {
      result = await repo.updateFrom(path);
    } catch (_) {
      _show(messenger, l.restoreInvalid);
      return;
    }
    _show(messenger, _summary(l, result));
    if (!context.mounted) return;
    ref.invalidate(runDetailProvider);
    if (result.missing.isEmpty) return;

    // Cancellate sul telefono o backup vecchio? Lo sa solo chi usa l'app.
    if (!await _askRemove(context, l.missingTitle, l.missingBody(result.missing.length))) return;
    for (final id in result.missing) {
      await repo.deleteRun(id);
    }
  }

  /// Esito di un download da NocoDB.
  static Future<void> showPull(BuildContext context, WidgetRef ref, PullReport r) async {
    final l = AppLocalizations.of(context);
    final text = [
      if (r.added > 0) l.updateAdded(r.added),
      if (r.updated > 0) l.updateUpdated(r.updated),
      if (r.incomplete > 0) l.nocoPcIncomplete(r.incomplete),
    ].join(' · ');
    // Se non c'è niente di nuovo non si disturba.
    if (text.isNotEmpty) _show(ScaffoldMessenger.of(context), text);
    ref.invalidate(runDetailProvider);
    if (r.missing.isEmpty) return;
    final repo = ref.read(runRepositoryProvider);
    final remove = await _askRemove(context, l.nocoGoneTitle, l.nocoGoneBody(r.missing.length));
    for (final id in r.missing) {
      // Chi la tiene non se lo sente richiedere a ogni avvio.
      remove ? await repo.deleteRun(id) : await repo.setRemoteId(id, null);
    }
  }

  static Future<bool> _askRemove(BuildContext context, String title, String body) async {
    final l = AppLocalizations.of(context);
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(body),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(l.missingRemove)),
          TextButton(
            autofocus: true,
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.missingKeep),
          ),
        ],
      ),
    );
    return remove ?? false;
  }

  static String _summary(AppLocalizations l, BackupUpdate r) => r.added + r.updated == 0
      ? l.updateNothing
      : [
          if (r.added > 0) l.updateAdded(r.added),
          if (r.updated > 0) l.updateUpdated(r.updated),
        ].join(' · ');

  static void _show(ScaffoldMessengerState m, String text) => m
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
