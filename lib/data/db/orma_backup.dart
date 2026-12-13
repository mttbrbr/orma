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
  }) async {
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

      final before = await _count(db);
      await db.execute('ATTACH DATABASE ? AS bak', [work]);
      try {
        await db.transaction((txn) async {
          // Solo le corse che mancano: quelle presenti (e i loro punti) non
          // vengono toccate.
          await txn.execute('DROP TABLE IF EXISTS temp.new_ids');
          await txn.execute('''
            CREATE TEMP TABLE new_ids AS
            SELECT id FROM bak.runs
            WHERE in_progress = 0 AND id NOT IN (SELECT id FROM main.runs)''');
          for (final (table, key) in [('runs', 'id'), ('points', 'run_id'), ('efforts', 'run_id')]) {
            final cols = await _columns(txn, table);
            await txn.execute('''
              INSERT OR IGNORE INTO main.$table ($cols)
              SELECT $cols FROM bak.$table WHERE $key IN (SELECT id FROM temp.new_ids)''');
          }
          // Le scarpe del backup che mancano (servono alle corse importate).
          final shoeCols = await _columns(txn, 'shoes');
          await txn.execute(
            'INSERT OR IGNORE INTO main.shoes ($shoeCols) SELECT $shoeCols FROM bak.shoes',
          );
          await txn.execute('DROP TABLE temp.new_ids');
        });
      } finally {
        await db.execute('DETACH DATABASE bak');
      }
      return await _count(db) - before;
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

  static Future<int> _count(Database db) async =>
      Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM runs WHERE in_progress = 0'))!;
}
