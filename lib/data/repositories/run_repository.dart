import '../db/orma_backup.dart';
import '../models/personal_record.dart';
import '../models/run.dart';
import '../models/shoe.dart';
import '../models/track_point.dart';

/// Archivio delle corse. L'interfaccia non dipende da SQLite, così in
/// futuro si può affiancare una sorgente remota (es. NocoDB).
abstract interface class RunRepository {
  /// Emette un evento a ogni modifica (per aggiornare le liste).
  Stream<void> get changes;

  /// Corse completate, dalla più recente, senza punti.
  Future<List<Run>> listRuns();

  /// Una corsa, con i punti se [withPoints].
  Future<Run?> getRun(String id, {bool withPoints = true});

  /// Inserisce o aggiorna il riepilogo di una corsa (senza toccare i punti).
  Future<void> upsertSummary(Run run);

  /// Accoda punti a una corsa, a partire dalla posizione [firstSeq].
  Future<void> appendPoints(String runId, int firstSeq, List<TrackPoint> points);

  /// Corsa rimasta "in registrazione" (l'app è stata chiusa durante la corsa).
  Future<Run?> findInProgress();

  Future<void> deleteRun(String id);

  /// Corse modificate dopo l'ultima sincronizzazione (per la futura sync).
  Future<List<Run>> listUnsynced();

  /// Segna una corsa come sincronizzata.
  Future<void> markSynced(String id, {required String remoteId, required DateTime at});

  /// Corse eliminate qui e forse ancora presenti su NocoDB.
  Future<List<String>> listDeleted();

  /// Eliminazione propagata: non serve più ricordarla.
  Future<void> forgetDeleted(String id);

  /// Scrive una corsa scaricata con tutti i suoi punti, sostituendo quella
  /// con lo stesso id (tutto o niente).
  Future<void> importRun(Run run);

  /// Ricorda (o dimentica, con null) la riga di NocoDB di una corsa.
  Future<void> setRemoteId(String id, String? remoteId);

  /// Altre corse fatte sullo stesso percorso di [runId], dalla più recente.
  Future<List<Run>> similarRuns(String runId);

  /// Record personali (migliori tempi per distanza e corsa più lunga).
  Future<PersonalRecords> personalRecords();

  /// Diario della corsa: nota, sforzo (1–10), scarpe. I valori null
  /// cancellano. Non tocca il riepilogo né i record.
  Future<void> updateRunMeta(String id, {String? note, int? rpe, String? shoeId});

  /// Scarpe con i km percorsi, prima quelle in uso.
  Future<List<ShoeUsage>> listShoes();

  Future<void> upsertShoe(Shoe shoe);

  /// Scrive un backup completo in [path].
  Future<void> backupTo(String path);

  /// Aggiunge le corse del backup [path] che mancano; restituisce quante.
  Future<int> restoreFrom(String path);

  /// Allinea l'archivio al backup [path] (solo sul PC, copia del telefono).
  Future<BackupUpdate> updateFrom(String path);
}
