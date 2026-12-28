import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/db/orma_backup.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';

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
    final remove = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.missingTitle),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Text(l.missingBody(result.missing.length)),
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
    if (!(remove ?? false)) return;
    for (final id in result.missing) {
      await repo.deleteRun(id);
    }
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
