import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:meta/meta.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/providers.dart';
import 'nocodb_client.dart';
import 'nocodb_pull.dart';
import 'nocodb_sync.dart';

/// Dove scrivere su NocoDB (il token è a parte, protetto).
@immutable
class NocoDbConfig {
  const NocoDbConfig({
    this.url = '',
    this.baseId = '',
    this.baseTitle = '',
    this.table = defaultTable,
    this.auto = true,
  });

  static const defaultTable = 'Orma corse';

  final String url;
  final String baseId;
  final String baseTitle;
  final String table;

  /// Sincronizza da sola dopo ogni corsa o modifica.
  final bool auto;

  bool get configured => url.isNotEmpty && baseId.isNotEmpty;

  NocoDbConfig copyWith({bool? auto}) =>
      NocoDbConfig(url: url, baseId: baseId, baseTitle: baseTitle, table: table, auto: auto ?? this.auto);
}

/// Token API: nel portachiavi del sistema (Keystore/Keychain).
abstract class TokenStore {
  Future<String?> read();
  Future<void> write(String? token);
}

class SecureTokenStore implements TokenStore {
  static const _key = 'nocodb_token';
  final _storage = const FlutterSecureStorage();

  @override
  Future<String?> read() => _storage.read(key: _key);

  @override
  Future<void> write(String? token) =>
      token == null ? _storage.delete(key: _key) : _storage.write(key: _key, value: token);
}

final tokenStoreProvider = Provider<TokenStore>((_) => SecureTokenStore());

/// Crea il client: sostituibile nei test.
final nocoDbClientFactoryProvider = Provider<NocoDbClient Function(String url, String token)>(
  (_) => NocoDbClient.new,
);

@immutable
class NocoDbState {
  const NocoDbState({
    this.config = const NocoDbConfig(),
    this.syncing = false,
    this.lastSync,
    this.error,
    this.progress,
    this.pulled,
  });

  final NocoDbConfig config;
  final bool syncing;
  final DateTime? lastSync;

  /// Ultimo errore (null se l'ultima sincronizzazione è andata).
  final NocoDbErrorKind? error;

  /// Corse scaricate finora e da scaricare (solo PC, durante il download).
  final (int, int)? progress;

  /// Esito dell'ultimo download (solo PC).
  final PullReport? pulled;

  NocoDbState copyWith({
    NocoDbConfig? config,
    bool? syncing,
    DateTime? lastSync,
    NocoDbErrorKind? error,
    bool clearError = false,
    (int, int)? progress,
    PullReport? pulled,
  }) =>
      NocoDbState(
        config: config ?? this.config,
        syncing: syncing ?? this.syncing,
        lastSync: lastSync ?? this.lastSync,
        error: clearError ? null : (error ?? this.error),
        // Vale solo mentre si scarica.
        progress: progress,
        pulled: pulled ?? this.pulled,
      );
}

final nocoDbProvider = NotifierProvider<NocoDbController, NocoDbState>(NocoDbController.new);

class NocoDbController extends Notifier<NocoDbState> {
  static const _kUrl = 'nocodb_url';
  static const _kBase = 'nocodb_base_id';
  static const _kBaseTitle = 'nocodb_base_title';
  static const _kTable = 'nocodb_table';
  static const _kAuto = 'nocodb_auto';
  static const _kLast = 'nocodb_last_sync';

  /// Versione dei dati inviati: se l'app ne invia di nuovi (o si collega
  /// un altro NocoDB) si ricontrollano tutte le corse una volta.
  static const _kSchema = 'nocodb_schema';
  static const schemaVersion = 2;

  /// Attesa dopo un cambiamento, per raggruppare più modifiche.
  static const debounce = Duration(seconds: 8);

  Timer? _timer;
  Future<SyncReport?>? _running;

  /// Sul PC si scarica soltanto; sul telefono si invia soltanto.
  bool get _viewer => ref.read(viewerModeProvider);

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  NocoDbState build() {
    ref.onDispose(() => _timer?.cancel());
    final p = _prefs;
    final last = p.getInt(_kLast);
    final s = NocoDbState(
      config: NocoDbConfig(
        url: p.getString(_kUrl) ?? '',
        baseId: p.getString(_kBase) ?? '',
        baseTitle: p.getString(_kBaseTitle) ?? '',
        table: p.getString(_kTable) ?? NocoDbConfig.defaultTable,
        auto: p.getBool(_kAuto) ?? true,
      ),
      lastSync: last == null ? null : DateTime.fromMillisecondsSinceEpoch(last),
    );
    // Ogni cambio delle corse (nuova corsa, nota, scarpe…) → invio.
    final viewer = ref.watch(viewerModeProvider);
    if (!viewer) ref.listen(runListProvider, (_, _) => _schedule());
    // All'avvio: invia quel che è rimasto indietro, o scarica le novità
    // (state è pronto dopo build).
    scheduleMicrotask(() {
      if (!ref.mounted) return;
      if (!viewer) return _schedule();
      if (state.config.configured && state.config.auto) unawaited(syncNow());
    });
    return s;
  }

  void _schedule() {
    if (!state.config.configured || !state.config.auto) return;
    _timer?.cancel();
    _timer = Timer(debounce, () => unawaited(syncNow()));
  }

  /// Prova indirizzo e token: restituisce le basi disponibili.
  Future<List<NocoBase>> probe(String url, String token) =>
      ref.read(nocoDbClientFactoryProvider)(url, token).listBases();

  Future<void> save({
    required String url,
    required String token,
    required NocoBase base,
    required String table,
  }) async {
    await ref.read(tokenStoreProvider).write(token);
    final p = _prefs;
    await p.remove(_kSchema);
    await p.setString(_kUrl, url.trim());
    await p.setString(_kBase, base.id);
    await p.setString(_kBaseTitle, base.title);
    await p.setString(_kTable, table.trim().isEmpty ? NocoDbConfig.defaultTable : table.trim());
    state = state.copyWith(
      config: NocoDbConfig(
        url: url.trim(),
        baseId: base.id,
        baseTitle: base.title,
        table: table.trim().isEmpty ? NocoDbConfig.defaultTable : table.trim(),
        auto: state.config.auto,
      ),
      clearError: true,
    );
  }

  Future<void> setAuto(bool auto) async {
    await _prefs.setBool(_kAuto, auto);
    state = state.copyWith(config: state.config.copyWith(auto: auto));
    if (!_viewer) _schedule();
  }

  /// Scollega: le corse restano sul telefono e su NocoDB.
  Future<void> disconnect() async {
    _timer?.cancel();
    await ref.read(tokenStoreProvider).write(null);
    for (final k in [_kUrl, _kBase, _kBaseTitle, _kTable, _kLast, _kSchema]) {
      await _prefs.remove(k);
    }
    state = NocoDbState(config: NocoDbConfig(auto: state.config.auto));
  }

  /// Invia le corse non ancora sincronizzate, o sul PC le scarica. Una sola alla volta.
  Future<SyncReport?> syncNow() => _running ??= _sync().whenComplete(() => _running = null);

  Future<SyncReport?> _sync() async {
    final config = state.config;
    if (!config.configured) return null;
    _timer?.cancel();
    state = state.copyWith(syncing: true);
    try {
      final token = await ref.read(tokenStoreProvider).read();
      if (token == null || token.isEmpty) throw const NocoDbException(NocoDbErrorKind.unauthorized);
      final client = ref.read(nocoDbClientFactoryProvider)(config.url, token);
      if (_viewer) return await _pull(config, client);
      final sync = NocoDbSync(
        ref.read(runRepositoryProvider),
        client,
        baseId: config.baseId,
        tableTitle: config.table,
        maxHr: ref.read(settingsProvider).maxHr,
      );
      final all = (_prefs.getInt(_kSchema) ?? 0) < schemaVersion;
      final report = await sync.run(all: all);
      await _prefs.setInt(_kSchema, schemaVersion);
      final now = DateTime.now();
      await _prefs.setInt(_kLast, now.millisecondsSinceEpoch);
      if (ref.mounted) state = state.copyWith(syncing: false, lastSync: now, clearError: true);
      return report;
    } on NocoDbException catch (e) {
      if (ref.mounted) state = state.copyWith(syncing: false, error: e.kind);
      return null;
    } catch (_) {
      if (ref.mounted) state = state.copyWith(syncing: false, error: NocoDbErrorKind.server);
      return null;
    }
  }

  Future<SyncReport?> _pull(NocoDbConfig config, NocoDbClient client) async {
    final pull = NocoDbPull(
      ref.read(runRepositoryProvider),
      client,
      baseId: config.baseId,
      tableTitle: config.table,
    );
    final report = await pull.run(
      onProgress: (done, total) {
        if (ref.mounted) state = state.copyWith(progress: (done, total));
      },
    );
    final now = DateTime.now();
    await _prefs.setInt(_kLast, now.millisecondsSinceEpoch);
    if (ref.mounted) state = state.copyWith(syncing: false, lastSync: now, clearError: true, pulled: report);
    return null;
  }
}
