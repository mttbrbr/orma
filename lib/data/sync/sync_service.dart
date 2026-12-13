/// Sincronizzazione facoltativa con un server remoto.
///
/// Oggi c'è solo [NoopSyncService]. In futuro: `NocoDbSyncService`, che
/// legge URL e token da flutter_secure_storage e usa
/// [RunRepository.listUnsynced] / [RunRepository.markSynced] per inviare
/// solo le corse nuove o modificate (campi `updated_at`, `synced_at`,
/// `remote_id` già presenti nello schema).
abstract interface class SyncService {
  bool get isConfigured;

  /// Invia le corse non ancora sincronizzate. Restituisce quante ne ha inviate.
  Future<int> syncPending();
}

class NoopSyncService implements SyncService {
  const NoopSyncService();

  @override
  bool get isConfigured => false;

  @override
  Future<int> syncPending() async => 0;
}
