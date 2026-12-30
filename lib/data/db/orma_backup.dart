import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'orma_database.dart';

/// Il file scelto non è un backup di Orma (o è di una versione più nuova).
class BackupFormatException implements Exception {
  const BackupFormatException(this.message);
  final String message;
  @override
  String toString() => 'BackupFormatException: $message';
}

/// Esito di [OrmaBackup.updateFrom].
class BackupUpdate {
  const BackupUpdate({required this.added, required this.updated, required this.missing});

  /// Corse che qui non c'erano.
  final int added;

  /// Corse già presenti, ma modificate dopo (nota, sforzo, scarpe…).
  final int updated;

  /// Corse presenti qui e non nel backup: cancellate sul telefono, oppure
  /// il backup è più vecchio. Non vengono toccate: decide chi chiama.
  final List<String> missing;
}

/// Backup del database su file e ripristino.
///
/// Il ripristino **unisce**: aggiunge solo le corse che non ci sono già
/// (stesso id) e non cancella né modifica mai quelle presenti.
abstract final class OrmaBackup {
  static String fileName(DateTime now) {
    String two(int n) => n.toString().padLeft(2, '0');
    return 'orma-backup-${now.year}-${two(now.month)}-${two(now.day)}.db';
  }

  /// Scrive in [destPath] una copia coerente del database.
  static Future<void> writeTo(Database db, String destPath) async {
    final dest = File(destPath);
    if (dest.existsSync()) await dest.delete();
    try {
      await db.execute('VACUUM INTO ?', [destPath]);
    } on DatabaseException {
      // SQLite < 3.27 (Android molto vecchi): copia del file.
      await File(db.path).copy(destPath);
    }
  }

  /// Aggiunge a [db] le corse completate contenute nel backup [backupPath].
  /// Restituisce quante corse sono state aggiunte.
  static Future<int> mergeFrom(
    Database db,
    String backupPath, {
    DatabaseFactory? factory,
  }) =>
      _withBackup(db, backupPath, factory, (txn) async {
        // Solo le corse che mancano: quelle presenti (e i loro punti) non
        // vengono toccate.
        await txn.execute('''
          CREATE TEMP TABLE new_ids AS
          SELECT id FROM bak.runs
          WHERE in_progress = 0 AND id NOT IN (SELECT id FROM main.runs)''');
        final added = await _count(txn, 'temp.new_ids');
        await _copyRuns(txn);
        // Da rimandare a NocoDB: nel frattempo potrebbero essere state
        // eliminate anche da lì.
        await txn.execute(
          'UPDATE main.runs SET synced_at = NULL WHERE id IN (SELECT id FROM temp.new_ids)',
        );
        // Le scarpe del backup che mancano (servono alle corse importate).
        await _copyShoes(txn, 'IGNORE');
        return added;
      });

  /// Allinea [db] al backup [backupPath], per il PC che è una copia del
  /// telefono: aggiunge le corse nuove e sostituisce quelle che nel backup
  /// sono più recenti. Non cancella mai: le corse in più sono in
  /// [BackupUpdate.missing].
  static Future<BackupUpdate> updateFrom(
    Database db,
    String backupPath, {
    DatabaseFactory? factory,
  }) =>
      _withBackup(db, backupPath, factory, (txn) async {
        await txn.execute('''
          CREATE TEMP TABLE new_ids AS
          SELECT b.id FROM bak.runs b LEFT JOIN main.runs m ON m.id = b.id
          WHERE b.in_progress = 0 AND (m.id IS NULL OR b.updated_at > m.updated_at)''');
        final changed = await _count(txn, 'temp.new_ids');
        // Punti e migliori tempi seguono a cascata, poi si ricopia tutto.
        final updated = await txn.delete('runs', where: 'id IN (SELECT id FROM temp.new_ids)');
        await _copyRuns(txn);
        await _copyShoes(txn, 'REPLACE');
        final missing = await txn.rawQuery('''
          SELECT id FROM main.runs
          WHERE in_progress = 0 AND id NOT IN (SELECT id FROM bak.runs WHERE in_progress = 0)''');
        return BackupUpdate(
          added: changed - updated,
          updated: updated,
          missing: [for (final m in missing) m['id']! as String],
        );
      });

  /// Esegue [body] in una transazione con il backup collegato come `bak`.
  static Future<T> _withBackup<T>(
    Database db,
    String backupPath,
    DatabaseFactory? factory,
    Future<T> Function(Transaction txn) body,
  ) async {
    final f = factory ?? databaseFactory;

    // Si lavora su una copia: il file dell'utente non viene mai modificato.
    final work = p.join(
      Directory.systemTemp.path,
      'orma-restore-${DateTime.now().microsecondsSinceEpoch}.db',
    );
    await File(backupPath).copy(work);
    try {
      await _validate(f, work);
      // Porta il backup allo schema attuale con le stesse migrazioni dell'app.
      final migrated = await OrmaDatabase.open(factory: f, path: work);
      await migrated.close();

      await db.execute('ATTACH DATABASE ? AS bak', [work]);
      try {
        return await db.transaction((txn) async {
          await txn.execute('DROP TABLE IF EXISTS temp.new_ids');
          final result = await body(txn);
          await txn.execute('DROP TABLE temp.new_ids');
          return result;
        });
      } finally {
        await db.execute('DETACH DATABASE bak');
      }
    } finally {
      for (final suffix in ['', '-journal', '-wal', '-shm']) {
        final file = File('$work$suffix');
        if (file.existsSync()) await file.delete();
      }
    }
  }

  static Future<void> _validate(DatabaseFactory f, String path) async {
    final Database check;
    try {
      check = await f.openDatabase(path, options: OpenDatabaseOptions(readOnly: true));
    } catch (_) {
      throw const BackupFormatException('not a database');
    }
    try {
      final tables = await check.rawQuery(
        "SELECT name FROM sqlite_master WHERE type = 'table' AND name IN ('runs', 'points')",
      );
      if (tables.length != 2) throw const BackupFormatException('missing tables');
      final version = await check.getVersion();
      if (version < 1 || version > OrmaDatabase.version) {
        throw BackupFormatException('unsupported version $version');
      }
    } on DatabaseException {
      throw const BackupFormatException('not a database');
    } finally {
      await check.close();
    }
  }

  static Future<String> _columns(DatabaseExecutor db, String table) async {
    final info = await db.rawQuery('PRAGMA main.table_info($table)');
    return info.map((c) => c['name']! as String).join(', ');
  }

  /// Copia dal backup le corse elencate in `temp.new_ids`, con punti e
  /// migliori tempi.
  static Future<void> _copyRuns(DatabaseExecutor txn) async {
    for (final (table, key) in [('runs', 'id'), ('points', 'run_id'), ('efforts', 'run_id')]) {
      final cols = await _columns(txn, table);
      await txn.execute('''
        INSERT OR IGNORE INTO main.$table ($cols)
        SELECT $cols FROM bak.$table WHERE $key IN (SELECT id FROM temp.new_ids)''');
    }
  }

  static Future<void> _copyShoes(DatabaseExecutor txn, String onConflict) async {
    final cols = await _columns(txn, 'shoes');
    await txn.execute('INSERT OR $onConflict INTO main.shoes ($cols) SELECT $cols FROM bak.shoes');
  }

  static Future<int> _count(DatabaseExecutor db, String table) async =>
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM $table'))!;
}
