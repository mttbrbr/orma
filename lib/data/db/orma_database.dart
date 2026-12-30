import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Apertura e migrazioni del database locale.
///
/// Per aggiungere una migrazione: incrementa [version] e aggiungi un
/// blocco `if (from < N)` in [_migrate]. Non modificare mai le migrazioni
/// già rilasciate.
abstract final class OrmaDatabase {
  static const version = 7;
  static const fileName = 'orma.db';

  static Future<Database> open({DatabaseFactory? factory, String? path}) async {
    final f = factory ?? databaseFactory;
    final dbPath = path ?? p.join(await f.getDatabasesPath(), fileName);
    if (path == null) await _snapshotBeforeUpgrade(f, dbPath);
    return f.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: version,
        onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
        onCreate: (db, v) => _migrate(db, 0, v),
        onUpgrade: _migrate,
      ),
    );
  }

  /// Prima di migrare lo schema salva una copia del database com'era
  /// (`orma-pre-vN.db`, accanto al database): se una migrazione andasse
  /// storta, le corse restano recuperabili.
  static Future<void> _snapshotBeforeUpgrade(DatabaseFactory f, String dbPath) async {
    if (!File(dbPath).existsSync()) return;
    try {
      final db = await f.openDatabase(dbPath, options: OpenDatabaseOptions(readOnly: true));
      final current = await db.getVersion();
      await db.close();
      if (current >= version) return;
      final copy = p.join(p.dirname(dbPath), 'orma-pre-v$current.db');
      await File(dbPath).copy(copy);
    } catch (_) {
      // La copia è una precauzione: non deve impedire l'avvio.
    }
  }

  static Future<void> _migrate(Database db, int from, int to) async {
    final batch = db.batch();
    if (from < 1) {
      batch
        ..execute('''
          CREATE TABLE runs (
            id          TEXT PRIMARY KEY,
            started_at  INTEGER NOT NULL,
            ended_at    INTEGER NOT NULL,
            moving_ms   INTEGER NOT NULL,
            elapsed_ms  INTEGER NOT NULL,
            distance_m  REAL    NOT NULL,
            max_speed   REAL    NOT NULL,
            splits      TEXT    NOT NULL,
            start_lat   REAL, start_lng REAL,
            end_lat     REAL, end_lng   REAL,
            min_lat     REAL, min_lng   REAL,
            max_lat     REAL, max_lng   REAL,
            in_progress INTEGER NOT NULL DEFAULT 0,
            updated_at  INTEGER NOT NULL,
            synced_at   INTEGER,
            remote_id   TEXT
          )''')
        ..execute('CREATE INDEX runs_started_at ON runs (started_at DESC)')
        ..execute('''
          CREATE TABLE points (
            run_id TEXT    NOT NULL REFERENCES runs (id) ON DELETE CASCADE,
            seq    INTEGER NOT NULL,
            t      INTEGER NOT NULL,
            lat    REAL    NOT NULL,
            lng    REAL    NOT NULL,
            alt    REAL,
            spd    REAL,
            acc    REAL    NOT NULL,
            seg    INTEGER NOT NULL,
            mt     INTEGER NOT NULL,
            d      REAL    NOT NULL,
            PRIMARY KEY (run_id, seq)
          )''');
    }
    if (from < 2) {
      // Migliori tempi per distanza dentro ogni corsa (record personali).
      // Calcolati in modo pigro: efforts_done = 0 finché non ci sono.
      batch
        ..execute('''
          CREATE TABLE efforts (
            run_id     TEXT    NOT NULL REFERENCES runs (id) ON DELETE CASCADE,
            distance_m INTEGER NOT NULL,
            ms         INTEGER NOT NULL,
            PRIMARY KEY (run_id, distance_m)
          )''')
        ..execute('CREATE INDEX efforts_distance ON efforts (distance_m, ms)')
        ..execute('ALTER TABLE runs ADD COLUMN efforts_done INTEGER NOT NULL DEFAULT 0');
    }
    if (from < 3) {
      // Battito dalla fascia cardio, punto per punto.
      batch.execute('ALTER TABLE points ADD COLUMN hr INTEGER');
    }
    if (from < 4) {
      // Ripetute di lavoro (JSON), per gli allenamenti a ripetute.
      batch.execute("ALTER TABLE runs ADD COLUMN laps TEXT NOT NULL DEFAULT '[]'");
    }
    if (from < 5) {
      // Diario: note, sforzo percepito (1–10) e scarpe.
      batch
        ..execute('ALTER TABLE runs ADD COLUMN note TEXT')
        ..execute('ALTER TABLE runs ADD COLUMN rpe INTEGER')
        ..execute('ALTER TABLE runs ADD COLUMN shoe_id TEXT')
        ..execute('''
          CREATE TABLE shoes (
            id         TEXT    PRIMARY KEY,
            name       TEXT    NOT NULL,
            limit_km   REAL    NOT NULL DEFAULT 700,
            start_km   REAL    NOT NULL DEFAULT 0,
            retired    INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL
          )''');
    }
    if (from < 6) {
      // Cadenza (passi al minuto), punto per punto.
      batch.execute('ALTER TABLE points ADD COLUMN cad INTEGER');
    }
    if (from < 7) {
      // Corse eliminate, da eliminare anche su NocoDB alla prossima sync.
      batch.execute('CREATE TABLE deletions (run_id TEXT PRIMARY KEY, deleted_at INTEGER NOT NULL)');
    }
    await batch.commit(noResult: true);
  }
}
