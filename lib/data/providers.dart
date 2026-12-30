import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import 'models/personal_record.dart';
import 'models/run.dart';
import 'models/shoe.dart';
import 'repositories/run_repository.dart';
import 'repositories/sqlite_run_repository.dart';
import 'settings/settings.dart';
import 'settings/settings_repository.dart';
import 'sync/sync_service.dart';

/// Inizializzati in `main()` e iniettati con `overrideWithValue`.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider non inizializzato'),
);
final databaseProvider = Provider<Database>(
  (ref) => throw UnimplementedError('databaseProvider non inizializzato'),
);

/// Modalità consultazione (app per PC): si guardano le corse, ma non si
/// registrano, non si modificano e non si inviano a NocoDB.
final viewerModeProvider = Provider<bool>((ref) => false);

/// Demo nel browser: corse inventate, niente file, rete o impostazioni.
final demoModeProvider = Provider<bool>((ref) => false);

final runRepositoryProvider = Provider<RunRepository>((ref) {
  final repo = SqliteRunRepository(ref.watch(databaseProvider));
  ref.onDispose(repo.dispose);
  return repo;
});

final syncServiceProvider = Provider<SyncService>((ref) => const NoopSyncService());

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(sharedPreferencesProvider)),
);

final settingsProvider =
    NotifierProvider<SettingsController, Settings>(SettingsController.new);

class SettingsController extends Notifier<Settings> {
  @override
  Settings build() => ref.watch(settingsRepositoryProvider).load();

  Future<void> update(Settings Function(Settings) change) async {
    state = change(state);
    await ref.read(settingsRepositoryProvider).save(state);
  }
}

/// Elenco delle corse completate, aggiornato a ogni modifica.
final runListProvider = StreamProvider<List<Run>>((ref) async* {
  final repo = ref.watch(runRepositoryProvider);
  yield await repo.listRuns();
  await for (final _ in repo.changes) {
    yield await repo.listRuns();
  }
});

/// Una corsa completa di punti.
final runDetailProvider = FutureProvider.autoDispose.family<Run?, String>(
  (ref, id) => ref.watch(runRepositoryProvider).getRun(id),
);

/// Più corse complete di punti, nell'ordine richiesto (confronto giri).
final runsByIdsProvider = FutureProvider.autoDispose.family<List<Run>, String>((ref, ids) async {
  final repo = ref.watch(runRepositoryProvider);
  final runs = await Future.wait(ids.split(',').map(repo.getRun));
  return runs.nonNulls.toList();
});

/// Record personali, ricalcolati a ogni modifica delle corse.
final personalRecordsProvider = StreamProvider<PersonalRecords>((ref) async* {
  final repo = ref.watch(runRepositoryProvider);
  yield await repo.personalRecords();
  await for (final _ in repo.changes) {
    yield await repo.personalRecords();
  }
});

/// Altre corse sullo stesso percorso (dettaglio corsa).
final similarRunsProvider = FutureProvider.autoDispose.family<List<Run>, String>((ref, id) {
  final repo = ref.watch(runRepositoryProvider);
  // Si aggiorna se cambia l'elenco delle corse (es. una viene eliminata).
  ref.watch(runListProvider);
  return repo.similarRuns(id);
});

/// Scarpe con i km percorsi.
final shoesProvider = StreamProvider<List<ShoeUsage>>((ref) async* {
  final repo = ref.watch(runRepositoryProvider);
  yield await repo.listShoes();
  await for (final _ in repo.changes) {
    yield await repo.listShoes();
  }
});
