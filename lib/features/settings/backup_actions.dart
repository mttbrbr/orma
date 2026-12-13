import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../data/db/orma_backup.dart';
import '../../data/providers.dart';
import '../../l10n/gen/app_localizations.dart';
import '../../services/import/run_importer.dart';

/// Backup su file scelto dall'utente e ripristino (unione) da file.
abstract final class BackupActions {
  static Future<void> save(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = OrmaBackup.fileName(DateTime.now());
    final tmp = await _tempFile(name);
    try {
      await ref.read(runRepositoryProvider).backupTo(tmp.path);
      final uri = await FilePicker.saveFile(
        fileName: name,
        bytes: await tmp.readAsBytes(),
        mimeType: 'application/vnd.sqlite3',
      );
      if (uri != null) _show(messenger, l.backupSaved);
    } catch (_) {
      _show(messenger, l.backupFailed);
    } finally {
      if (tmp.existsSync()) await tmp.delete();
    }
  }

  static Future<void> restore(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await FilePicker.pickFile();
    if (picked == null) return;
    final tmp = await _tempFile('restore.db');
    try {
      await tmp.writeAsBytes(await picked.readAsBytes(), flush: true);
      final added = await ref.read(runRepositoryProvider).restoreFrom(tmp.path);
      _show(messenger, l.restoreDone(added));
    } on BackupFormatException {
      _show(messenger, l.restoreInvalid);
    } catch (_) {
      _show(messenger, l.restoreInvalid);
    } finally {
      if (tmp.existsSync()) await tmp.delete();
    }
  }

  /// Importa corse da GPX, TCX o FIT (anche più file insieme).
  static Future<void> importRuns(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final files = await FilePicker.pickFiles();
    if (files.isEmpty) return;
    _show(messenger, l.importRunning);
    final contents = <Uint8List>[];
    var unreadable = 0;
    for (final f in files) {
      try {
        contents.add(await f.readAsBytes());
      } catch (_) {
        unreadable++;
      }
    }
    final r = await RunImporter.importAll(ref.read(runRepositoryProvider), contents);
    r.failed += unreadable;
    _show(messenger, [
      l.importDone(r.added),
      if (r.duplicates > 0) l.importDuplicates(r.duplicates),
      if (r.failed > 0) l.importFailed(r.failed),
    ].join(' · '));
  }

  static Future<File> _tempFile(String name) async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'backup'));
    await dir.create(recursive: true);
    return File(p.join(dir.path, name));
  }

  static void _show(ScaffoldMessengerState m, String text) => m
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
